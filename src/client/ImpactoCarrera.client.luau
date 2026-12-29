--!strict
-- ImpactoCarrera
-- Le da vida a TODAS las mulitas en tu pantalla:
--   - se inclinan hacia adentro en las curvas;
--   - mueven patas, cuello, cara, orejas y cola según su velocidad, y
--     reaccionan a saltos, turbo, golpes, sustos y al ganar (AnimacionMulita);
--   - en el aire levantan o bajan la nariz, y al aterrizar se hunden y
--     levantan polvo;
--   - al usar rebuzno, peñón, batazo, Johnatan o tapa se encabritan (golpear);
--   - al recibir un golpe dan una vuelta en el aire, se tambalean y sueltan
--     polvo y estrellitas;
--   - la carreta del carromula se mece y sus ruedas giran (VaivenCarreta).
-- Si le pasa algo fuerte a TU mulita (golpe, choque contra un muro,
-- aterrizaje), la cámara tiembla un poco (SacudidaCamara).
-- Con "efectos reducidos": movimientos más chicos, sin temblor ni partículas.
--
-- Cómo se mueve sin tocar la física: el aspecto de la mulita cuelga de una
-- articulación ("Animacion", un Motor6D, ver AparienciaMulita). Aquí se
-- cambia su Transform (dónde queda el cuerpo respecto de la caja) en cada
-- cuadro. Ese cambio queda en esta computadora: no viaja al servidor ni a los
-- demás, y la caja que choca no se mueve.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionAnimacionMulita = require(ReplicatedStorage.Compartido.ConfiguracionAnimacionMulita)
local ConfiguracionImpacto = require(ReplicatedStorage.Compartido.ConfiguracionImpacto)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local AnimacionMulita = require(script.Parent.AnimacionMulita)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local SacudidaCamara = require(script.Parent.SacudidaCamara)
local VaivenCarreta = require(script.Parent.VaivenCarreta)
local VistaCamara = require(script.Parent.VistaCamara)
local CalidadGrafica = require(script.Parent.CalidadGrafica)

local C = ConfiguracionImpacto
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local carpetaMulitas = Workspace:WaitForChild(Mulitas.NombreCarpeta)
local miNombre = Mulitas.nombreDe(Players.LocalPlayer)

-- Las inclinaciones giran alrededor de los cascos (abajo de la caja), no del
-- centro: así la mulita se inclina "parada" en el suelo, como un animal.
local alturaCascos = ConfiguracionMulitas.Piezas.Pata.Casco.Y

-- Lo que se recuerda de cada mulita de un cuadro al siguiente.
type Estado = {
	inclinacion: number,
	enAire: boolean,
	aireDesde: number,
	aterrizoEn: number,
	encabritoEn: number,
	golpeEn: number,
	sustoEn: number,
	fiestaEn: number,
	rapidezAnterior: number,
	rumboAnterior: number?,
	polvo: ParticleEmitter?,
	estrellas: ParticleEmitter?,
}
-- Tabla "débil" en las claves: cuando una mulita se borra, su estado también.
local estados: { [BasePart]: Estado } = setmetatable({}, { __mode = "k" }) :: any

local rayo = RaycastParams.new()
rayo.FilterType = Enum.RaycastFilterType.Exclude
rayo.FilterDescendantsInstances = { carpetaMulitas }

local function estadoDe(mulita: BasePart): Estado
	local estado = estados[mulita]
	if estado == nil then
		estado = {
			inclinacion = 0,
			enAire = false,
			aireDesde = 0,
			aterrizoEn = -math.huge,
			encabritoEn = -math.huge,
			golpeEn = -math.huge,
			sustoEn = -math.huge,
			fiestaEn = -math.huge,
			rapidezAnterior = 0,
			rumboAnterior = nil,
			polvo = nil,
			estrellas = nil,
		}
		estados[mulita] = estado
	end
	return estado
end

-- ── Partículas ───────────────────────────────────────────────────────────────
-- Dos emisores por mulita, apagados (Rate 0): solo sueltan partículas cuando se
-- les pide con :Emit(cantidad). Viven en esta computadora.
local function crearEmisor(mulita: BasePart, nombre: string, color: Color3, tamano: number): ParticleEmitter
	local punto = Instance.new("Attachment")
	punto.Name = "Impacto" .. nombre
	punto.Position = Vector3.new(0, alturaCascos, 0)
	punto.Parent = mulita
	local emisor = Instance.new("ParticleEmitter")
	emisor.Name = nombre
	emisor.Rate = 0
	emisor.Color = ColorSequence.new(color)
	emisor.LightEmission = 0 -- no brilla: sin destellos
	emisor.Lifetime = NumberRange.new(0.5, 0.9)
	emisor.Speed = NumberRange.new(4, 9)
	emisor.SpreadAngle = Vector2.new(70, 70)
	emisor.Acceleration = Vector3.new(0, -6, 0)
	emisor.Size = NumberSequence.new(tamano, tamano * 1.8)
	-- Se desvanece de a poco (de casi opaco a transparente), nunca parpadea.
	emisor.Transparency = NumberSequence.new(0.2, 1)
	emisor.Parent = punto
	return emisor
end

local function soltar(mulita: BasePart, estado: Estado, polvo: number, estrellas: number)
	-- Sin partículas con efectos reducidos, en calidad Baja, o si el golpe
	-- pasa fuera de cámara (nadie lo ve).
	if PreferenciasEfectos.reducidos() or not CalidadGrafica.nivel().Particulas then
		return
	end
	if not VistaCamara.seVe(mulita.Position, CalidadGrafica.nivel().DistanciaAnimar) then
		return
	end
	if estado.polvo == nil then
		estado.polvo = crearEmisor(mulita, "Polvo", C.ColorPolvo, 0.8)
		estado.estrellas = crearEmisor(mulita, "Estrellas", C.ColorEstrellas, 0.35)
	end
	local p, e = estado.polvo, estado.estrellas
	if p ~= nil and polvo > 0 then
		p:Emit(polvo)
	end
	if e ~= nil and estrellas > 0 then
		e:Emit(estrellas)
	end
end

-- ── Avisos del servidor ──────────────────────────────────────────────────────
-- Avisos de que algo va hacia una mulita (el peñón, el bate, el rayo de
-- Johnatan, el Vacío, el láser de Doom): esa mulita se asusta.
local AVISOS_SUSTO: { [string]: boolean } = {
	PenonAviso = true,
	BatazoAviso = true,
	JohnatanTrueno = true,
	VacioAviso = true,
	DoomAviso = true,
}
AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulita: any, poder: any)
	-- Los objetos que se rompen no son mulitas: de eso se ocupa PedazosRompibles.
	if tipo == "Rompible" or typeof(mulita) ~= "Instance" or not mulita:IsA("BasePart") then
		return
	end
	local estado = estadoDe(mulita)
	local ahora = os.clock()
	if AVISOS_SUSTO[tipo] then
		-- El trueno de Johnatan suena tres veces: se asusta con el primero.
		if ahora - estado.sustoEn > ConfiguracionAnimacionMulita.Duracion.Susto then
			estado.sustoEn = ahora
		end
	elseif tipo == "Golpe" then
		estado.golpeEn = ahora
		soltar(mulita, estado, C.PolvoGolpe, C.EstrellasGolpe)
		if mulita.Name == miNombre then
			SacudidaCamara.sacudir(C.SacudidaGolpe)
		end
	elseif tipo == "Poder" and typeof(poder) == "string" and C.PoderesQueGolpean[poder] then
		estado.encabritoEn = ahora
	end
end)

-- Cuando llega la primera, se para en dos patas (en todas las pantallas).
EstadoPartida:GetAttributeChangedSignal("GanadorEn"):Connect(function()
	if typeof(EstadoPartida:GetAttribute("GanadorEn")) ~= "number" then
		return
	end
	local primero = EstadoPartida:GetAttribute("Primero")
	local mulita = if typeof(primero) == "string" then carpetaMulitas:FindFirstChild(primero) else nil
	if mulita ~= nil and mulita:IsA("BasePart") then
		estadoDe(mulita).fiestaEn = os.clock()
	end
end)

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
-- ¿Va con turbo? (los cuatro efectos que la empujan de más)
local function conTurbo(mulita: BasePart): boolean
	return Mulitas.efectoActivo(mulita, "TurboHasta")
		or Mulitas.efectoActivo(mulita, "SuperTurboHasta")
		or Mulitas.efectoActivo(mulita, "MaxSpeedHasta")
		or Mulitas.efectoActivo(mulita, "Vive200Hasta")
end

-- Los datos para AnimacionMulita (se reusa la misma tabla en cada llamada).
local datosAnimacion: AnimacionMulita.Datos = {
	rapidez = 0,
	enAire = false,
	turbo = false,
	ahora = 0,
	golpeEn = -math.huge,
	sustoEn = -math.huge,
	fiestaEn = -math.huge,
	aterrizoEn = -math.huge,
	detalle = "completo",
	reducidos = false,
}

local function datosPara(mulita: BasePart, estado: Estado, rapidez: number, ahora: number, mia: boolean): AnimacionMulita.Datos
	local d = datosAnimacion
	d.rapidez = rapidez
	d.enAire = estado.enAire
	d.turbo = conTurbo(mulita)
	d.ahora = ahora
	d.golpeEn = estado.golpeEn
	d.sustoEn = estado.sustoEn
	d.fiestaEn = estado.fiestaEn
	d.aterrizoEn = estado.aterrizoEn
	d.reducidos = PreferenciasEfectos.reducidos()
	-- De media distancia en adelante, la versión barata (la tuya, siempre
	-- completa).
	local camara = Workspace.CurrentCamera
	local distancia = if camara ~= nil then (camara.CFrame.Position - mulita.Position).Magnitude else 0
	local media = CalidadGrafica.nivel().DistanciaAnimar * ConfiguracionAnimacionMulita.ProporcionMedia
	d.detalle = if mia or distancia < media then "completo" else "medio"
	return d
end
-- Cuánto queda de un efecto que empezó en "desde" y dura "duracion": 1 al
-- empezar, 0 al terminar.
local function queda(ahora: number, desde: number, duracion: number): number
	return math.clamp(1 - (ahora - desde) / duracion, 0, 1)
end

local function animar(mulita: BasePart, dt: number, ahora: number)
	local cuerpo = mulita:FindFirstChild("Aspecto")
	local pieza = cuerpo and cuerpo:FindFirstChild("Cuerpo")
	local soldadura = pieza and pieza:FindFirstChild("Animacion")
	if soldadura == nil or not soldadura:IsA("Motor6D") then
		return
	end
	local estado = estadoDe(mulita)
	local escala = if PreferenciasEfectos.reducidos() then C.ProporcionReducida else 1

	local mia = mulita.Name == miNombre
	if mulita.Anchored then
		-- Congelada (cuenta regresiva, teletransporte): derecha y sin moverse
		-- de lugar, pero viva: respira, parpadea y mueve las orejas.
		estado.inclinacion = 0
		estado.rumboAnterior = nil
		estado.enAire = false
		local cuerpo = CFrame.identity
		if mia or VistaCamara.seVe(mulita.Position, CalidadGrafica.nivel().DistanciaAnimar) then
			cuerpo = AnimacionMulita.animar(mulita, datosPara(mulita, estado, 0, ahora, mia), dt)
		end
		soldadura.Transform = cuerpo
		VaivenCarreta.animar(mulita, { giro = 0, inclinacion = 0, tambaleo = 0, cabeceo = 0, enAire = false, escala = escala }, dt)
		return
	end

	-- Las de otros que están lejos o fuera de cámara no se animan (quedan
	-- como estaban): no se nota y ahorra trabajo. La tuya, siempre.
	if not mia and not VistaCamara.seVe(mulita.Position, CalidadGrafica.nivel().DistanciaAnimar) then
		-- Al volver a verse, que no calcule un giro enorme con el rumbo viejo.
		estado.rumboAnterior = nil
		return
	end

	local velocidad = mulita.AssemblyLinearVelocity
	local rapidez = Vector3.new(velocidad.X, 0, velocidad.Z).Magnitude

	-- ¿En el aire? Un rayo corto hacia abajo.
	local suelo = Workspace:Raycast(mulita.Position, Vector3.new(0, -C.LargoRayoSuelo, 0), rayo)
	if suelo == nil and not estado.enAire then
		estado.enAire = true
		estado.aireDesde = ahora
	elseif suelo ~= nil and estado.enAire then
		estado.enAire = false
		if ahora - estado.aireDesde >= C.TiempoMinimoAire then
			estado.aterrizoEn = ahora
			soltar(mulita, estado, C.PolvoAterrizaje, 0)
			if mia then
				SacudidaCamara.sacudir(C.SacudidaAterrizaje)
			end
		end
	end

	-- Choque contra un muro (solo la tuya, para la cámara).
	if mia and estado.rapidezAnterior - rapidez > C.PerdidaChoque and not estado.enAire then
		soltar(mulita, estado, C.PolvoChoque, 0)
		SacudidaCamara.sacudir(C.SacudidaChoque)
	end
	estado.rapidezAnterior = rapidez

	-- 1. Inclinación en las curvas: hacia adentro, según qué tan rápido gira.
	-- El giro se calcula por cuánto cambió hacia dónde mira desde el cuadro
	-- anterior (radianes por segundo). No sirve AssemblyAngularVelocity: el
	-- orientador gira la caja de golpe a su rumbo y la física marca 0.
	local mirada = mulita.CFrame.LookVector
	local rumbo = math.atan2(-mirada.X, -mirada.Z)
	local giro = 0
	local anterior = estado.rumboAnterior
	if anterior ~= nil and dt > 0 then
		giro = ((rumbo - anterior + math.pi) % (2 * math.pi) - math.pi) / dt
	end
	estado.rumboAnterior = rumbo
	local buscada = math.clamp(giro * C.FactorInclinacion, -C.InclinacionMaxima, C.InclinacionMaxima)
	if estado.enAire then
		buscada = 0
	end
	estado.inclinacion += (buscada - estado.inclinacion) * (1 - math.exp(-C.SuavizadoInclinacion * dt))

	-- Tambaleo al recibir un golpe: se suma a la inclinación y se va apagando.
	local tambaleo = 0
	local restoGolpe = queda(ahora, estado.golpeEn, C.DuracionTambaleo)
	if restoGolpe > 0 then
		local t = ahora - estado.golpeEn
		tambaleo = C.Tambaleo * restoGolpe * math.sin(t * C.OscilacionesTambaleo * 2 * math.pi)
	end

	-- 2. Cabeceo: en el aire según si sube o baja; al encabritarse, nariz arriba.
	local cabeceo = 0
	if estado.enAire then
		cabeceo = math.clamp(velocidad.Y * C.FactorCabeceo, -C.CabeceoMaximo, C.CabeceoMaximo)
	end
	local restoPatada = queda(ahora, estado.encabritoEn, C.DuracionEncabritado)
	if restoPatada > 0 then
		-- Sube y baja en forma de lomo (seno de medio ciclo).
		cabeceo += C.Encabritado * math.sin((1 - restoPatada) * math.pi)
	end

	-- 3. Altura: hundida al aterrizar. (El rebote al correr lo pone el ritmo
	-- de las patas, en AnimacionMulita.)
	local altura = 0
	local restoAterrizaje = queda(ahora, estado.aterrizoEn, C.DuracionAterrizaje)
	altura -= C.Hundimiento * math.sin(restoAterrizaje * math.pi)

	-- Armamos el giro alrededor de los cascos: bajar hasta los cascos, girar y
	-- volver a subir.
	local giroTotal = CFrame.Angles(
		math.rad(cabeceo * escala),
		0,
		math.rad((estado.inclinacion + tambaleo) * escala)
	)
	local alrededorCascos = CFrame.new(0, alturaCascos, 0) * giroTotal * CFrame.new(0, -alturaCascos, 0)
	-- La vuelta de un golpe: alrededor del centro (no de los cascos, que
	-- pasarían por el suelo), un poco más arriba, y frena al final (sale
	-- rápido y llega suave). Con efectos reducidos, no.
	local vuelta = CFrame.identity
	local restoVuelta = queda(ahora, estado.golpeEn, C.DuracionVoltereta)
	if restoVuelta > 0 and not PreferenciasEfectos.reducidos() then
		local avance = 1 - restoVuelta
		local suave = 1 - (1 - avance) * (1 - avance)
		altura += C.AlturaVoltereta * math.sin(avance * math.pi)
		vuelta = CFrame.Angles(0, 0, math.rad(C.Voltereta * suave))
	end
	-- 4. Las patas, la cara y lo que el ritmo le hace al cuerpo.
	local cuerpo = AnimacionMulita.animar(mulita, datosPara(mulita, estado, rapidez, ahora, mia), dt)
	soldadura.Transform = CFrame.new(0, altura * escala, 0) * alrededorCascos * vuelta * cuerpo

	VaivenCarreta.animar(mulita, {
		giro = giro,
		inclinacion = estado.inclinacion,
		tambaleo = tambaleo,
		cabeceo = cabeceo,
		enAire = estado.enAire,
		escala = escala,
	}, dt)
end

RunService.RenderStepped:Connect(function(dt: number)
	local ahora = os.clock()
	for _, mulita in carpetaMulitas:GetChildren() do
		if mulita:IsA("BasePart") then
			animar(mulita, dt, ahora)
		end
	end
end)
