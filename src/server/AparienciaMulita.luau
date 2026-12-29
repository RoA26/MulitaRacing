--!strict
-- AparienciaMulita
-- Arma el aspecto de una mulita con piezas simples colgadas de su caja de
-- choque. Las piezas no pesan (Massless), no chocan y los rayos no las ven: la
-- física sigue siendo la de la caja, igual para todos los modelos.
-- Se puede volver a vestir una mulita (cambiar de modelo o de colores): se
-- borran las piezas viejas y se arman las nuevas. Al vestirla también se arma
-- su carreta (ArmarCarreta): la mulita es un carromula.
--
-- Esqueleto: la figura está dividida en TRAMOS (cuerpo, cada muslo, cada
-- caña, cuello, cabeza, quijada, cada oreja, cada párpado, cada pupila y dos
-- tramos de cola). Cada tramo cuelga de su articulación, un Motor6D. Las
-- piezas de un mismo tramo van soldadas a la primera pieza del tramo. Así,
-- cuando AnimacionMulita (en cada computadora) gira una articulación, se
-- mueve todo lo que cuelga de ella: girar la cadera mueve muslo, caña y casco.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCarreta = require(ReplicatedStorage.Compartido.ConfiguracionCarreta)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local EstilosCarreta = require(ReplicatedStorage.Compartido.EstilosCarreta)
local ArmarCarreta = require(script.Parent.ArmarCarreta)

local Piezas = ConfiguracionMulitas.Piezas

local AparienciaMulita = {}

-- Nombre de la carpeta con las piezas, dentro de la mulita.
local NOMBRE_CARPETA = "Aspecto"

type Colores = ConfiguracionMulitas.Colores

-- Un tramo del esqueleto: dónde está su articulación (en el espacio de la
-- mulita) y la pieza a la que se sueldan las demás del tramo.
type Tramo = {
	marco: CFrame,
	parte: BasePart?,
	padre: Tramo?,
	-- Nombre del Motor6D que se crea con la primera pieza.
	junta: string,
	-- Giro de reposo de la articulación (grados, X Y Z), para AnimacionMulita.
	reposo: Vector3,
}

local function rad(g: number): number
	return math.rad(g)
end

-- Giro en grados, en el mismo orden que mula.js (X, luego Y, luego Z).
local function giro(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

local function en(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

local function soloAspecto(p: BasePart, tamano: Vector3)
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	-- Las piezas chicas no hacen sombra: de lejos no se nota y ahorra trabajo
	-- a la placa de video (con 8 mulitas son cientos de piezas).
	p.CastShadow = tamano.Magnitude > 1.5
end

-- Vista una mulita. Devuelve la carpeta y el cuerpo animado.
function AparienciaMulita.vestir(mulita: BasePart, nombreModelo: string, colores: Colores?, partes: { [string]: string }?)
	local modelo = ConfiguracionMulitas.Modelos[nombreModelo]
	if modelo == nil then
		modelo = ConfiguracionMulitas.Modelos[ConfiguracionMulitas.PorDefecto]
		nombreModelo = ConfiguracionMulitas.PorDefecto
	end
	local c = colores or modelo.Colores
	local S = modelo.Silueta

	local vieja = mulita:FindFirstChild(NOMBRE_CARPETA)
	if vieja ~= nil then
		vieja:Destroy()
	end
	local carpeta = Instance.new("Folder")
	carpeta.Name = NOMBRE_CARPETA

	-- La caja de choque se vuelve invisible: se ven las piezas.
	mulita.Transparency = 1

	-- "Cuerpo": una pieza invisible unida a la caja con una articulación
	-- (Motor6D) llamada "Animacion". Cada computadora cambia su Transform solo
	-- en su pantalla para inclinar a la mulita, hacerla subir en el galope o
	-- dar la vuelta de un golpe (ver ImpactoCarrera). La física no cambia: el
	-- cuerpo no pesa ni choca, y quien choca es la caja.
	-- (Antes era una Weld movida con C0: medido en Studio, mover el C0 en cada
	-- cuadro cuesta mucho más que el Transform de un Motor6D.)
	local cuerpo = Instance.new("Part")
	cuerpo.Name = "Cuerpo"
	cuerpo.Size = Vector3.new(0.2, 0.2, 0.2)
	cuerpo.Transparency = 1
	soloAspecto(cuerpo, cuerpo.Size)
	cuerpo.CastShadow = false
	cuerpo.CFrame = mulita.CFrame
	local animacion = Instance.new("Motor6D")
	animacion.Name = "Animacion"
	animacion.Part0 = mulita
	animacion.Part1 = cuerpo
	animacion.Parent = cuerpo
	cuerpo.Parent = carpeta

	local base = mulita.CFrame

	-- El tramo raíz es el cuerpo.
	local raiz: Tramo = { marco = CFrame.identity, parte = cuerpo, padre = nil, junta = "", reposo = Vector3.zero }

	local function tramo(padre: Tramo, junta: string, marco: CFrame, reposo: Vector3?): Tramo
		return { marco = marco, parte = nil, padre = padre, junta = junta, reposo = reposo or Vector3.zero }
	end

	-- Pega "p" a su tramo: si es la primera pieza del tramo, con el Motor6D de
	-- la articulación; si no, soldada a la primera.
	local function colgar(t: Tramo, p: BasePart)
		local primera = t.parte
		if primera ~= nil then
			local union = Instance.new("WeldConstraint")
			union.Part0 = primera
			union.Part1 = p
			union.Parent = p
			return
		end
		t.parte = p
		local padre = t.padre
		local parte0 = if padre ~= nil then padre.parte else nil
		assert(parte0 ~= nil, "el tramo padre no tiene pieza")
		-- C0 y C1: dónde está la articulación vista desde cada pieza. Roblox
		-- calcula: pieza1 = pieza0 * C0 * Transform * C1⁻¹. Con Transform en
		-- reposo (sin giro) todo queda donde lo armamos.
		local articulacion = base * t.marco
		local motor = Instance.new("Motor6D")
		motor.Name = t.junta
		motor.Part0 = parte0
		motor.Part1 = p
		motor.C0 = parte0.CFrame:ToObjectSpace(articulacion)
		motor.C1 = p.CFrame:ToObjectSpace(articulacion)
		-- El giro de reposo viaja como atributo: AnimacionMulita lo descuenta
		-- para poder pedir ángulos completos, como en mula.js.
		motor:SetAttribute("Reposo", t.reposo)
		motor.Parent = p
	end

	-- Una pieza del tramo "t", en "relativa" (respecto de su articulación).
	local function pieza(t: Tramo, nombre: string, tamano: Vector3, relativa: CFrame, color: Color3, forma: Enum.PartType?): BasePart
		local p = Instance.new("Part")
		p.Name = nombre
		p.Size = tamano
		p.Shape = forma or Enum.PartType.Block
		p.Color = color
		soloAspecto(p, tamano)
		p.CFrame = base * t.marco * relativa
		p.Parent = carpeta
		colgar(t, p)
		return p
	end

	-- Una "punta" de mula.js (base ancha abajo, punta arriba, alto en Y). En
	-- Roblox son cuñas (WedgePart): la pendiente de una cuña sube hacia +Z.
	--   "frente": triángulo que se ve de frente (orejas): dos cuñas, una por
	--             mitad, acostadas de costado.
	--   "lado":   triángulo que se ve de costado (crin, cola): una sola cuña,
	--             que con piezas chicas alcanza.
	local function punta(t: Tramo, nombre: string, tamano: Vector3, relativa: CFrame, color: Color3, plano: "frente" | "lado")
		local ancho, alto, fondo = tamano.X, tamano.Y, tamano.Z
		local mitades: { number } = if plano == "frente" then { -1, 1 } else { 0 }
		for _, lado in mitades do
			local w = Instance.new("WedgePart")
			w.Name = nombre
			w.Color = color
			local cf: CFrame
			if plano == "frente" then
				-- Cada mitad: lo alto de la cuña hacia el centro. Girada sobre Y,
				-- su +Z queda mirando al centro.
				w.Size = Vector3.new(fondo, alto, ancho / 2)
				cf = relativa * en(ancho / 4 * lado, 0, 0) * giro(0, -90 * lado, 0)
			else
				w.Size = Vector3.new(ancho, alto, fondo)
				cf = relativa
			end
			soloAspecto(w, w.Size)
			w.CFrame = base * t.marco * cf
			w.Parent = carpeta
			colgar(t, w)
		end
	end

	local function bola(d: number): Vector3
		return Vector3.new(d, d, d)
	end

	-- ── Cuerpo ─────────────────────────────────────────────────────────────
	-- Un cilindro de Roblox está acostado sobre X: girado 90° queda a lo largo.
	local aLoLargo = giro(0, 90, 0)
	local B = Piezas.Barril
	pieza(raiz, "Barril", Vector3.new(B.Largo, B.Diametro, B.Diametro), CFrame.new(B.Posicion) * aLoLargo, c.Cuerpo, Enum.PartType.Cylinder)
	pieza(raiz, "Pecho", bola(Piezas.Pecho.Diametro), CFrame.new(Piezas.Pecho.Posicion), c.Cuerpo, Enum.PartType.Ball)
	pieza(raiz, "Anca", bola(Piezas.Anca.Diametro), CFrame.new(Piezas.Anca.Posicion), c.Cuerpo, Enum.PartType.Ball)
	for _, m in modelo.Manchas do
		pieza(raiz, "Mancha", bola(m.Diametro), CFrame.new(m.Posicion), c.Manchas, Enum.PartType.Ball)
	end

	-- Manta del color del modelo: arriba del lomo y cayendo por los costados.
	local Manta = Piezas.Manta
	pieza(raiz, "Manta", Vector3.new(Manta.AnchoArriba, Manta.Grosor, Manta.Largo), en(0, Manta.Y, Manta.Z), modelo.ColorManta)
	for _, lado in { -1, 1 } do
		local x = (Manta.AnchoArriba / 2 - Manta.Grosor / 2) * lado
		pieza(raiz, "Manta", Vector3.new(Manta.Grosor, Manta.AltoCostado, Manta.Largo),
			en(x, Manta.Y - Manta.AltoCostado / 2, Manta.Z), modelo.ColorManta)
	end
	pieza(raiz, "Mono", bola(Piezas.Mono.Diametro), CFrame.new(Piezas.Mono.Posicion), modelo.ColorManta, Enum.PartType.Ball)

	-- ── Cuello y crin ──────────────────────────────────────────────────────
	local Cu = Piezas.Cuello
	local largoCuello = S.Cuello
	local cuello = tramo(raiz, "Cuello", CFrame.new(Cu.Base) * giro(Cu.Inclinacion, 0, 0), Vector3.new(Cu.Inclinacion, 0, 0))
	pieza(cuello, "Cuello", Vector3.new(Cu.Tamano.X, Cu.Tamano.Y * largoCuello, Cu.Tamano.Z), en(0, Cu.CentroY * largoCuello, 0), c.Cuerpo)
	local Me = Cu.Mechon
	local mechones = S.Crin.Mechones
	-- Los mechones se reparten a lo largo del cuello, sea cual sea la cantidad.
	local paso = Me.Paso * 3 / math.max(mechones - 1, 1) * largoCuello
	for i = 0, mechones - 1 do
		local tam = Vector3.new(Me.Tamano.X, Me.Tamano.Y * S.Crin.Alto, Me.Tamano.Z)
		punta(cuello, "Crin", tam, en(0, Me.Y * largoCuello + i * paso, Me.Z) * giro(Me.Giro, 0, 0), c.Crin, "lado")
	end

	-- ── Cabeza ─────────────────────────────────────────────────────────────
	local Ca = Piezas.Cabeza
	local k = S.Cabeza
	local function ek(v: Vector3): CFrame
		return CFrame.new(v * k)
	end
	local arriba = Ca.Arriba
	local cabeza = tramo(cuello, "Cabeza",
		cuello.marco * en(arriba.X, arriba.Y * largoCuello, arriba.Z) * giro(Ca.Inclinacion, 0, 0),
		Vector3.new(Ca.Inclinacion, 0, 0))
	-- La primera pieza se llama "Cabeza": ahí se atan las riendas y la
	-- aclara la primera persona.
	local craneo = pieza(cabeza, "Cabeza", Ca.Craneo.Tamano * k, ek(Ca.Craneo.Posicion), c.Cuerpo)
	-- Riendas: dos puntos a los lados de la boca (ArmarCarreta.sentar ata ahí
	-- las cuerdas). Van en la cabeza y no en la quijada: así la cuerda no
	-- tiembla cuando la mulita abre la boca.
	for _, lado in { -1, 1 } do
		local punto = Instance.new("Attachment")
		punto.Name = if lado < 0 then "RiendaIzquierda" else "RiendaDerecha"
		local r = Ca.Riendas
		punto.Position = (Vector3.new(r.X * lado, r.Y, r.Z) - Ca.Craneo.Posicion) * k
		punto.Parent = craneo
	end
	pieza(cabeza, "Hocico", Ca.Hocico.Tamano * k, ek(Ca.Hocico.Posicion), c.Hocico)
	punta(cabeza, "Mechon", Ca.Mechon.Tamano * k, ek(Ca.Mechon.Posicion) * giro(Ca.Mechon.Giro, 0, 0), c.Crin, "lado")
	if modelo.Lucero then
		pieza(cabeza, "Lucero", Ca.Lucero.Tamano * k, ek(Ca.Lucero.Posicion), c.Manchas)
	end

	local Q = Ca.Quijada
	local quijada = tramo(cabeza, "Quijada", cabeza.marco * ek(Q.Junta))
	pieza(quijada, "Quijada", Q.Tamano * k, ek(Q.Posicion), c.Hocico)
	pieza(quijada, "Dientes", Ca.Dientes.Tamano * k, ek(Ca.Dientes.Posicion), Piezas.ColorDientes)

	local O = Ca.Ojo
	local Or = Ca.Oreja
	local escalaOreja = S.Orejas.Escala
	-- El disco del ojo: un cilindro (acostado sobre X) mira al costado.
	for _, lado in { -1, 1 } do
		local F = Ca.Fosa
		pieza(cabeza, "Fosa", bola(F.Diametro * k), ek(Vector3.new(F.Posicion.X * lado, F.Posicion.Y, F.Posicion.Z)), Piezas.ColorPupila, Enum.PartType.Ball)

		local ojo = Vector3.new(O.Posicion.X * lado, O.Posicion.Y, O.Posicion.Z) * k
		pieza(cabeza, "Ojo", Vector3.new(O.Grosor, O.Diametro, O.Diametro) * k, CFrame.new(ojo), Piezas.ColorOjo, Enum.PartType.Cylinder)
		local nombreLado = if lado < 0 then "I" else "D"
		-- Pupila: su propio tramo, para que pueda girar mareada.
		local Pu = O.Pupila
		local pupila = tramo(cabeza, "Pupila" .. nombreLado,
			cabeza.marco * CFrame.new(ojo + Vector3.new(Pu.Afuera * lado, 0, Pu.Adelante) * k))
		pieza(pupila, "Pupila", Vector3.new(Pu.Grosor, Pu.Diametro, Pu.Diametro) * k, CFrame.identity, Piezas.ColorPupila, Enum.PartType.Cylinder)
		-- Párpado: un bloque del color del cuerpo arriba del ojo; baja para
		-- parpadear y se inclina para fruncir el ceño.
		local Pa = O.Parpado
		local parpado = tramo(cabeza, "Parpado" .. nombreLado, cabeza.marco * CFrame.new(ojo + Vector3.new(0, 0.02, 0) * k))
		pieza(parpado, "Parpado", Pa.Tamano * k, en(0.02 * lado * k, Pa.Arriba * k, 0), c.Cuerpo)

		-- Oreja: bloque de base y cuña de punta; se abre hacia afuera y va un
		-- poco hacia atrás.
		local reposo = Vector3.new(Or.Atras + S.Orejas.Atras, 0, -S.Orejas.Apertura * lado)
		local oreja = tramo(cabeza, "Oreja" .. nombreLado,
			cabeza.marco * ek(Vector3.new(Or.Posicion.X * lado, Or.Posicion.Y, Or.Posicion.Z)) * giro(reposo.X, reposo.Y, reposo.Z),
			reposo)
		local largoBase = Or.Base * escalaOreja * k
		local largoPunta = Or.Punta * escalaOreja * k
		pieza(oreja, "Oreja", Vector3.new(Or.Ancho * k, largoBase, Or.Grosor * k), en(0, largoBase / 2, 0), c.Cuerpo)
		punta(oreja, "Oreja", Vector3.new(Or.Ancho * k, largoPunta, Or.Grosor * k), en(0, largoBase + largoPunta / 2 - 0.02, 0), c.Cuerpo, "frente")
	end

	-- ── Patas ──────────────────────────────────────────────────────────────
	-- En el orden de mula.js: atrás izquierda, atrás derecha, adelante
	-- izquierda, adelante derecha. Cadera1..4 y Rodilla1..4.
	local Pata = Piezas.Pata
	local grosor = S.GrosorPatas
	local function grueso(v: Vector3): Vector3
		return Vector3.new(v.X * grosor, v.Y, v.Z * grosor)
	end
	local numero = 0
	for _, z in { Pata.ZAtras, Pata.ZAdelante } do
		for _, x in { -Pata.X, Pata.X } do
			numero += 1
			local cadera = tramo(raiz, "Cadera" .. numero, en(x, Pata.CaderaY, z))
			pieza(cadera, "Muslo", grueso(Pata.Muslo.Tamano), en(0, Pata.Muslo.Y, 0), c.Cuerpo)
			local rodilla = tramo(cadera, "Rodilla" .. numero, cadera.marco * en(0, Pata.RodillaY, 0))
			pieza(rodilla, "Cana", grueso(Pata.Cana.Tamano), en(0, Pata.Cana.Y, 0), c.Patas)
			pieza(rodilla, "Casco", grueso(Pata.Casco.Tamano), en(0, Pata.Casco.DesdeRodilla, 0), Piezas.ColorCasco)
		end
	end

	-- ── Cola ───────────────────────────────────────────────────────────────
	-- Apunta hacia atrás (+Z): girar en positivo baja la punta.
	local Co = Piezas.Cola
	local largoCola = S.Cola.Largo
	local cola = tramo(raiz, "Cola", CFrame.new(Co.Base) * giro(Co.Inclinacion, 0, 0), Vector3.new(Co.Inclinacion, 0, 0))
	pieza(cola, "Cola", Vector3.new(Co.Grosor, Co.Grosor, largoCola), en(0, 0, largoCola / 2), c.Crin)
	local cola2 = tramo(cola, "Cola2", cola.marco * en(0, 0, largoCola - 0.05))
	-- El mechón: una cuña acostada que se abre hacia la punta de la cola.
	local mechon = Co.Mechon * S.Cola.Punta
	punta(cola2, "PuntaCola", mechon, en(0, 0, mechon.Y / 2) * giro(-90, 0, 0), c.Crin, "lado")

	carpeta.Parent = mulita
	ArmarCarreta.armar(mulita, cuerpo, EstilosCarreta.resolver(ConfiguracionCarreta, partes))
	-- Para la pantalla (qué mulita tienes elegida).
	mulita:SetAttribute("Modelo", nombreModelo)
end

return AparienciaMulita
