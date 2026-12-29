--!strict
-- AnimacionMulita
-- Mueve el esqueleto de una mulita en TU pantalla (lo llama ImpactoCarrera en
-- cada cuadro): patas al paso, al trote o al galope según su velocidad real,
-- cuerpo que sube y cabecea, cuello que compensa para que la mirada quede
-- quieta, orejas y cola con resorte, cara (párpados, ceja, boca, pupilas) y
-- reacciones: quieta, salto, turbo, golpe, susto y ganar. El conductor
-- acompaña un poco tarde y su sombrero salta.
-- Las fórmulas son las de mula.js (RITMOS y posar); las cuentas puras están
-- en ReglasRitmoMulita y los números en ConfiguracionAnimacionMulita.
--
-- Cómo mueve sin tocar la física: cada articulación es un Motor6D (ver
-- AparienciaMulita). Aquí se cambia su Transform, el giro extra que Roblox
-- recomienda para animar por código. No viaja por la red: cada computadora
-- pone el suyo, y la caja que choca no se mueve.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionAnimacionMulita = require(ReplicatedStorage.Compartido.ConfiguracionAnimacionMulita)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local ReglasRitmoMulita = require(ReplicatedStorage.Compartido.ReglasRitmoMulita)

local A = ConfiguracionAnimacionMulita
local R = ReglasRitmoMulita
local Pata = ConfiguracionMulitas.Piezas.Pata
-- Las mismas medidas, con el tipo que pide ReglasRitmoMulita.
local medidasPata: ReglasRitmoMulita.MedidasPata = Pata :: any

local AnimacionMulita = {}

-- Lo que ImpactoCarrera ya sabe de la mulita en este cuadro.
export type Datos = {
	rapidez: number,
	enAire: boolean,
	turbo: boolean,
	ahora: number,
	-- Cuándo empezó cada reacción (os.clock; -math.huge = nunca).
	golpeEn: number,
	sustoEn: number,
	fiestaEn: number,
	aterrizoEn: number,
	-- "completo" de cerca (y la tuya); "medio" de media distancia: patas un
	-- cuadro sí y otro no, sin cara ni orejas.
	detalle: "completo" | "medio",
	-- Efectos reducidos: patas y parpadeo sí; rebotes y exageraciones no.
	reducidos: boolean,
}

type Junta = {
	motor: Motor6D,
	-- El giro de reposo al revés: Transform = reposo⁻¹ × giro buscado, así se
	-- piden ángulos completos como en mula.js.
	reposoInv: CFrame,
}

type Esqueleto = {
	aspecto: Instance,
	caderas: { Junta },
	rodillas: { Junta },
	cuello: Junta?,
	cabeza: Junta?,
	quijada: Junta?,
	orejas: { Junta },
	parpados: { Junta },
	pupilas: { Junta },
	cola: Junta?,
	cola2: Junta?,
	-- Del modelo (para las orejas).
	aperturaOrejas: number,
	atrasOrejas: number,
}

type Conductor = {
	-- El asiento (Motor6D "Sentado"): rebote e inclinación con su Transform.
	sentado: Motor6D?,
	-- El sombrero: el de la IA es un Motor6D ("Sombrero"); el de un avatar es
	-- la soldadura de su accesorio (una Weld de Roblox), que se mueve con C0.
	sombrero: Motor6D?,
	sombreroAvatar: Weld?,
	sombreroBase: CFrame,
	-- En los accesorios de un avatar la soldadura va al revés (de la pieza del
	-- sombrero a la cabeza): ahí el movimiento se invierte.
	sombreroInvertido: boolean,
	buscadoEn: number,
}

type Estado = {
	esqueleto: Esqueleto?,
	conductor: Conductor,
	fase: number,
	reloj: number,
	ritmo: ReglasRitmoMulita.Mezcla,
	oreja: number,
	vOreja: number,
	cola: number,
	vCola: number,
	aire: number,
	turbo: number,
	saltar: boolean,
	-- Lo último que se calculó del cuerpo (para los cuadros que se saltan).
	cuerpo: CFrame,
	cabeceo: number,
	-- Ángulos de este cuadro (cadera y rodilla de cada pata), para apoyar el
	-- cuerpo en el piso.
	caderas: { number },
	rodillas: { number },
}

-- Tabla "débil": cuando una mulita se borra, su estado también.
local estados: { [BasePart]: Estado } = setmetatable({}, { __mode = "k" }) :: any

local function rad(g: number): number
	return math.rad(g)
end

local function limitar(x: number, a: number, b: number): number
	return math.min(b, math.max(a, x))
end

local function mezclar(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local pico = R.pico

-- ── Buscar las articulaciones ────────────────────────────────────────────────

-- Las articulaciones por nombre. Se buscan SOLO entre los Motor6D: algunas
-- piezas se llaman igual que su articulación (la pieza "Cuello" cuelga del
-- Motor6D "Cuello").
local function juntasPorNombre(aspecto: Instance): { [string]: Junta }
	local juntas: { [string]: Junta } = {}
	for _, cosa in aspecto:GetDescendants() do
		if cosa:IsA("Motor6D") then
			local reposo = cosa:GetAttribute("Reposo")
			local r = if typeof(reposo) == "Vector3" then reposo else Vector3.zero
			juntas[cosa.Name] = { motor = cosa, reposoInv = CFrame.Angles(rad(r.X), rad(r.Y), rad(r.Z)):Inverse() }
		end
	end
	return juntas
end

local function armarEsqueleto(mulita: BasePart, aspecto: Instance): Esqueleto
	local j = juntasPorNombre(aspecto)
	local e: Esqueleto = {
		aspecto = aspecto,
		caderas = {},
		rodillas = {},
		cuello = j.Cuello,
		cabeza = j.Cabeza,
		quijada = j.Quijada,
		orejas = {},
		parpados = {},
		pupilas = {},
		cola = j.Cola,
		cola2 = j.Cola2,
		aperturaOrejas = 20,
		atrasOrejas = 0,
	}
	for i = 1, 4 do
		local c = j["Cadera" .. i]
		local r = j["Rodilla" .. i]
		if c ~= nil and r ~= nil then
			table.insert(e.caderas, c)
			table.insert(e.rodillas, r)
		end
	end
	for _, lado in { "I", "D" } do
		local o = j["Oreja" .. lado]
		local p = j["Parpado" .. lado]
		local u = j["Pupila" .. lado]
		if o ~= nil then
			table.insert(e.orejas, o)
		end
		if p ~= nil then
			table.insert(e.parpados, p)
		end
		if u ~= nil then
			table.insert(e.pupilas, u)
		end
	end
	local modelo = ConfiguracionMulitas.Modelos[mulita:GetAttribute("Modelo") :: any]
	if modelo ~= nil then
		e.aperturaOrejas = modelo.Silueta.Orejas.Apertura
		e.atrasOrejas = modelo.Silueta.Orejas.Atras
	end
	return e
end

-- El esqueleto de la mulita (se vuelve a buscar si se volvió a vestir).
local function esqueletoDe(mulita: BasePart, estado: Estado): Esqueleto?
	local e = estado.esqueleto
	if e ~= nil and e.aspecto.Parent == mulita then
		return e
	end
	local aspecto = mulita:FindFirstChild("Aspecto")
	if aspecto == nil then
		estado.esqueleto = nil
		return nil
	end
	local nuevo = armarEsqueleto(mulita, aspecto)
	if #nuevo.caderas < 4 or nuevo.cola2 == nil or #nuevo.pupilas < 2 then
		-- Todavía no llegaron todas las piezas (se están replicando).
		return nil
	end
	estado.esqueleto = nuevo
	return nuevo
end

-- El sombrero de un avatar: la soldadura del primer accesorio de tipo
-- sombrero.
local function sombreroDeAvatar(conductor: Instance): (Weld?, boolean)
	for _, cosa in conductor:GetChildren() do
		if cosa:IsA("Accessory") and cosa.AccessoryType == Enum.AccessoryType.Hat then
			local mango = cosa:FindFirstChild("Handle")
			local union = mango and mango:FindFirstChild("AccessoryWeld")
			if union ~= nil and union:IsA("Weld") then
				return union, union.Part0 == mango
			end
		end
	end
	return nil, false
end

local function revisarConductor(mulita: BasePart, c: Conductor, ahora: number)
	local s = c.sentado
	if s ~= nil and s.Parent ~= nil and s:IsDescendantOf(mulita) then
		return
	end
	-- Se busca de vez en cuando: el avatar del jugador tarda en cargar.
	if ahora - c.buscadoEn < 1 then
		return
	end
	c.buscadoEn = ahora
	c.sentado = nil
	c.sombrero = nil
	c.sombreroAvatar = nil
	local conductor = mulita:FindFirstChild("Conductor")
	local principal = if conductor ~= nil and conductor:IsA("Model") then conductor.PrimaryPart else nil
	local sentado = principal and principal:FindFirstChild("Sentado")
	if conductor == nil or sentado == nil or not sentado:IsA("Motor6D") then
		return
	end
	c.sentado = sentado
	local propio = conductor:FindFirstChild("Sombrero", true)
	if propio ~= nil and propio:IsA("Motor6D") then
		c.sombrero = propio
	else
		local union, invertido = sombreroDeAvatar(conductor)
		c.sombreroAvatar = union
		c.sombreroInvertido = invertido
		if union ~= nil then
			c.sombreroBase = union.C0
		end
	end
end

local function estadoDe(mulita: BasePart): Estado
	local estado = estados[mulita]
	if estado == nil then
		estado = {
			esqueleto = nil,
			conductor = {
				sentado = nil,
				sombrero = nil,
				sombreroAvatar = nil,
				sombreroBase = CFrame.identity,
				sombreroInvertido = false,
				buscadoEn = -math.huge,
			},
			-- Cada mulita empieza en otra parte del ciclo: así no corren todas
			-- con las patas iguales.
			fase = math.random(),
			reloj = math.random() * 10,
			ritmo = R.ritmo(0, A),
			oreja = A.Orejas.Reposo,
			vOreja = 0,
			cola = A.Cola.Reposo,
			vCola = 0,
			aire = 0,
			turbo = 0,
			saltar = false,
			cuerpo = CFrame.identity,
			cabeceo = 0,
			caderas = { 0, 0, 0, 0 },
			rodillas = { 0, 0, 0, 0 },
		}
		estados[mulita] = estado
	end
	return estado
end

-- ── Animar ───────────────────────────────────────────────────────────────────

local function poner(j: Junta?, giro: CFrame)
	if j ~= nil then
		j.motor.Transform = j.reposoInv * giro
	end
end

-- La reacción que está pasando (la más fuerte gana) y cuánto lleva.
local function reaccion(d: Datos): (string?, number, number)
	local D = A.Duracion
	local t = d.ahora - d.golpeEn
	if t >= 0 and t < D.Golpe then
		return "golpe", t, D.Golpe
	end
	t = d.ahora - d.sustoEn
	if t >= 0 and t < D.Susto then
		return "susto", t, D.Susto
	end
	t = d.ahora - d.fiestaEn
	if t >= 0 and t < D.Fiesta then
		return "fiesta", t, D.Fiesta
	end
	return nil, 0, 1
end

-- Anima la mulita y devuelve cuánto se mueve el cuerpo entero (para sumarlo
-- a la articulación "Animacion") y su cabeceo en grados (para la carreta).
function AnimacionMulita.animar(mulita: BasePart, d: Datos, dt: number): (CFrame, number)
	local estado = estadoDe(mulita)
	local e = esqueletoDe(mulita, estado)
	if e == nil then
		return CFrame.identity, 0
	end

	-- De media distancia, un cuadro sí y otro no: en el que no, queda como
	-- estaba (el tiempo se junta para el cuadro siguiente).
	if d.detalle == "medio" then
		estado.saltar = not estado.saltar
		if estado.saltar then
			return estado.cuerpo, estado.cabeceo
		end
		dt *= 2
	end

	local v = d.rapidez
	local accion, t, duracion = reaccion(d)
	if d.reducidos and accion == "fiesta" then
		-- Pararse en dos patas es una exageración: con efectos reducidos, no.
		accion = nil
	end
	estado.reloj += dt
	local q = estado.reloj
	local quieta = v < A.VelocidadQuieta

	-- Suaves: el salto (aire) y el turbo llegan y se van de a poco.
	estado.aire += ((if d.enAire then 1 else 0) - estado.aire) * (1 - math.exp(-A.Aire.Suavizado * dt))
	estado.turbo += ((if d.turbo then 1 else 0) - estado.turbo) * (1 - math.exp(-A.SuavizadoTurbo * dt))
	local aire, turbo = estado.aire, estado.turbo

	local mov = limitar(v / A.VelocidadMovimiento, 0, 1)
	local plena = limitar(v / A.VelocidadPlena, 0, 1)
	local r = R.ritmo(v, A, estado.ritmo)
	estado.fase = (estado.fase + R.ciclosPorSegundo(v, A) * dt) % 1
	local fase = estado.fase
	local w = 2 * math.pi * fase

	-- ── Patas ──
	local agacha = A.Aire.Agacha * pico(d.ahora - d.aterrizoEn, 0, A.Duracion.Aterrizaje)
	local F = A.Fiesta
	local caderas, rodillas = estado.caderas, estado.rodillas
	for i = 1, 4 do
		local delantera = i >= 3
		local g, dobla = R.pata(fase, r.fases[i], r)
		g *= mov
		dobla *= mov
		if aire > 0.01 then
			g = mezclar(g, if delantera then A.Aire.CaderaDelante else A.Aire.CaderaAtras, aire)
			dobla = mezclar(dobla, if delantera then A.Aire.RodillaDelante else A.Aire.RodillaAtras, aire)
		end
		if accion == "fiesta" and delantera then
			local k = pico(t, 0.1, 1.5)
			g = mezclar(g, F.Patas + F.VaivenPatas * math.sin(t * 14 + i * math.pi), k)
			dobla = mezclar(dobla, 75, k)
		elseif accion == "susto" then
			local k = pico(t, 0, 1)
			g = mezclar(g, if delantera then 26 else -24, k)
			dobla *= 1 - k
		end
		if quieta and i == 4 and accion == nil then
			-- Rasca el piso con la pata de adelante, de vez en cuando.
			local Q = A.Quieta
			local k = pico(q % Q.RascaCada, Q.RascaDesde, Q.RascaHasta)
			g = 30 * k * math.abs(math.sin(q * 7))
			dobla = 60 * k
		end
		dobla += agacha
		caderas[i] = g
		-- Las de adelante doblan la rodilla hacia atrás; las de atrás, menos y
		-- hacia adelante (como el garrón).
		rodillas[i] = if delantera then -dobla else dobla * 0.62
		poner(e.caderas[i], CFrame.Angles(rad(g), 0, 0))
		poner(e.rodillas[i], CFrame.Angles(rad(rodillas[i]), 0, 0))
	end

	-- ── Cuerpo ──
	-- Cabecea con el ritmo y se apoya en el casco más bajo: así ningún casco
	-- flota ni se hunde en el piso. Solo en el momento de vuelo del galope se
	-- despega a propósito. (En el aire de un salto no se apoya en nada.)
	local _, cb = R.cuerpo(fase, r)
	cb *= mov
	local brinco = if accion == "susto" then 0.9 * pico(t, 0, 0.4) else 0
	local vuelo = R.vuelo(fase, r) * mov
	if d.reducidos then
		-- Sin cabeceo, vuelo ni brincos.
		cb, vuelo, brinco = 0, 0, 0
	end
	local piso = Pata.Casco.Y - Pata.Casco.Tamano.Y / 2
	local masBajo = math.huge
	for i = 1, 4 do
		local z = if i >= 3 then Pata.ZAdelante else Pata.ZAtras
		masBajo = math.min(masBajo, R.alturaCasco(caderas[i], rodillas[i], z, cb, medidasPata))
	end
	local apoyado = (piso - masBajo) * (1 - aire)
	local resp = if quieta then A.Quieta.Respira * math.sin(q * A.Quieta.RitmoRespira) else 0
	local fi = if accion == "fiesta" then F.Pararse * pico(t, F.Desde, F.Hasta) else 0
	local alto = apoyado + vuelo + resp + brinco
	-- Al pararse gira apoyada en los cascos de atrás (no atraviesa el piso).
	local apoyo = Vector3.new(0, piso, Pata.ZAtras)
	local pararse = CFrame.new(apoyo) * CFrame.Angles(rad(fi), 0, 0) * CFrame.new(-apoyo)
	local cuerpo = CFrame.new(0, alto, 0) * pararse * CFrame.Angles(rad(cb), 0, 0)
	estado.cuerpo = cuerpo
	estado.cabeceo = cb

	-- ── Cuello y cabeza (compensan el cabeceo: la mirada casi no se mueve) ──
	local Cu, Ca = A.Cuello, A.Cabeza
	local susto = if accion == "susto" then pico(t, 0, 1) else 0
	local cuello = -30 + Cu.Turbo * turbo + Cu.Velocidad * mov * plena - cb * Cu.Compensa
		+ r.cuello * mov * math.sin(w + 2.2) * 0.5 + Cu.Susto * susto + fi * Cu.Fiesta
	poner(e.cuello, CFrame.Angles(rad(cuello), 0, 0))
	local fiestaCabeza = if accion == "fiesta" then Ca.Fiesta * math.sin(t * 16) * pico(t, 0.1, 2.2) else 0
	local cabeza = -6 - cb * Ca.Compensa + Ca.Turbo * turbo + fiestaCabeza + (if quieta then Ca.Quieta * math.sin(q * 1.1) else 0)
	local sacude = if accion == "golpe" then Ca.Golpe * math.sin(t * 11) * (1 - t / duracion) else 0
	poner(e.cabeza, CFrame.Angles(rad(cabeza), 0, rad(sacude)))

	-- Cara, orejas y cola: solo de cerca.
	if d.detalle == "completo" then
		-- ── Orejas y cola con resorte ──
		local O, Co, Re = A.Orejas, A.Cola, A.Resorte
		local quieren = if accion == "susto" then O.Susto else O.Reposo + O.Velocidad * plena + cb * O.Cabeceo + (if accion == "fiesta" then O.Fiesta else 0)
		estado.oreja, estado.vOreja = R.resorte(estado.oreja, estado.vOreja, quieren, Re.RigidezOrejas, Re.Amortiguacion, dt, Re.Pasos)
		local quiereCola = mezclar(Co.Reposo, Co.Rapida, plena) + (if accion == "susto" then Co.Susto else 0) + cb * 2
		estado.cola, estado.vCola = R.resorte(estado.cola, estado.vCola, quiereCola, Re.RigidezCola, Re.Amortiguacion, dt, Re.Pasos)
		-- La cola nunca sube tanto como para llegar al conductor.
		local cola = math.max(estado.cola, Co.Minimo)

		for n, oreja in e.orejas do
			local s = if n == 1 then -1 else 1
			local tic = if quieta and s > 0 then O.Tic * pico(q % O.TicCada, O.TicDesde, O.TicHasta) else 0
			local apertura = e.aperturaOrejas + (if accion == "susto" then O.AperturaSusto else 0)
			local tiembla = if accion == "golpe" then 10 * math.sin(t * 13) else 0
			poner(oreja, CFrame.Angles(rad(estado.oreja + e.atrasOrejas + tic), 0, rad(-s * apertura + s * tiembla)))
		end

		local vaiven = Co.Vaiven * math.sin(w - 1) * mov + (if quieta then Co.VaivenQuieta * math.sin(q * 1.7) else 0)
			+ (if accion == "fiesta" then Co.VaivenFiesta * math.sin(t * 15) else 0)
		poner(e.cola, CFrame.Angles(rad(cola), rad(vaiven), 0))
		poner(e.cola2, CFrame.Angles(rad(-10 + 12 * math.sin(w - 1.8) * mov), rad(Co.VaivenPunta * math.sin(w - 2) * mov), 0))

		-- ── Cara ──
		local C = A.Cara
		local par, ceja, boca = 0, 0, C.BocaReposo
		if v > C.Rapida then
			par, ceja, boca = C.ParpadoRapida, C.CejaRapida, C.BocaRapida
		end
		if turbo > 0.3 then
			par, ceja, boca = C.ParpadoTurbo, C.CejaTurbo, C.BocaTurbo
		end
		if accion == nil and q % C.ParpadeoCada < C.ParpadeoDura then
			par = 1
		end
		if accion == "susto" or aire > 0.5 then
			par, ceja, boca = -0.3, -8, 22
		elseif accion == "fiesta" then
			par, ceja, boca = 0.5, -14, 16 + 12 * math.sin(t * 16)
		elseif accion == "golpe" then
			par, ceja, boca = 0, 0, 16
		end
		poner(e.quijada, CFrame.Angles(rad(-boca), 0, 0))
		local bajaParpado = -C.BajaParpado * par + (if par < 0 then C.SubeAsustada else 0)
		for _, parpado in e.parpados do
			poner(parpado, CFrame.new(0, bajaParpado, 0) * CFrame.Angles(rad(-ceja), 0, 0))
		end
		-- Mareada: las pupilas dan vueltas.
		local mareo = if accion == "golpe" then t * C.VueltasMareo else nil
		for _, pupila in e.pupilas do
			if mareo ~= nil then
				poner(pupila, CFrame.new(0, C.RadioMareo * math.sin(mareo), C.RadioMareo * math.cos(mareo)))
			else
				poner(pupila, CFrame.identity)
			end
		end
	end

	-- ── Conductor: rebota un poco tarde, se inclina y el sombrero salta ──
	-- (Solo de cerca: de lejos no se distingue.)
	if d.detalle ~= "completo" then
		return cuerpo, cb
	end
	local c = estado.conductor
	revisarConductor(mulita, c, d.ahora)
	local sentado = c.sentado
	if sentado ~= nil then
		local K = A.Conductor
		local rebote = if d.reducidos then 0 else K.Rebote * math.abs(math.sin(w + K.Retraso)) * mov + K.SubeEnAire * aire
		local inclina = K.InclinacionVelocidad * plena + K.InclinacionTurbo * turbo + cb * K.Cabeceo + K.InclinacionAire * aire
		sentado.Transform = CFrame.new(0, rebote, 0) * CFrame.Angles(rad(inclina), 0, 0)
		local salto = if d.reducidos then 0 else K.SaltoSombrero * math.max(0, math.sin(w + K.RetrasoSombrero)) * mov + K.SombreroEnAire * aire
		local mueve = CFrame.new(0, salto, 0) * CFrame.Angles(rad(6 * aire), 0, 0)
		local sombrero = c.sombrero
		local avatar = c.sombreroAvatar
		if sombrero ~= nil and sombrero.Parent ~= nil then
			sombrero.Transform = mueve
		elseif avatar ~= nil and avatar.Parent ~= nil then
			avatar.C0 = c.sombreroBase * (if c.sombreroInvertido then mueve:Inverse() else mueve)
		end
	end

	return cuerpo, cb
end

return AnimacionMulita
