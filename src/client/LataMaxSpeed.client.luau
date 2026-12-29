--!strict
-- LataMaxSpeed
-- Lo que se ve del MaxSpeed, en cada pantalla (el turbo lo da el servidor
-- al apretar: esto es solo adorno y nunca lo atrasa).
--   - La lata (aviso "Poder" con MaxSpeed): aparece en la mano del
--     conductor, se destapa con un "¡tss!" de gotitas y la lata vacía sale
--     volando hacia atrás, girando, y rebota una vez en el piso.
--   - Mientras dura el turbo (atributo MaxSpeedHasta): dos líneas amarillas
--     que salen de las ruedas y un cono de viento blanco adelante.
-- La lata es un diseño propio: cilindro negro mate, banda amarilla en
-- diagonal, un rayo blanco, borde y tapa plateados y la anilla (8 piezas).
-- Con efectos reducidos: sin gotitas y con menos viento.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local M = ConfiguracionPoderes.MaxSpeed
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

-- Una pieza de adorno anclada: la lata se mueve a mano en cada cuadro.
local function pieza(nombre: string, forma: Enum.PartType, tamano: Vector3, color: Color3, material: Enum.Material, padre: Instance): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Shape = forma
	p.Size = tamano
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = padre
	return p
end

-- ── La lata ──────────────────────────────────────────────────────────────────
-- Cada pieza guarda su lugar respecto del centro de la lata ("relativa"):
-- para moverla entera, se pone cada una en centro * relativa.
type Lata = { modelo: Model, piezas: { { parte: BasePart, relativa: CFrame } }, anilla: BasePart, gotitas: ParticleEmitter }

-- Un cilindro de Roblox va acostado sobre X: girado 90° en Z queda parado.
local PARADO = CFrame.Angles(0, 0, math.rad(90))

local function crearLata(): Lata
	local modelo = Instance.new("Model")
	modelo.Name = "LataMaxSpeed"
	local alto, ancho = M.Alto, M.Ancho
	local lista: { { parte: BasePart, relativa: CFrame } } = {}
	local function agregar(p: BasePart, relativa: CFrame)
		table.insert(lista, { parte = p, relativa = relativa })
	end
	local cilindro = Enum.PartType.Cylinder
	local bloque = Enum.PartType.Block
	-- 1. Cuerpo negro mate.
	agregar(pieza("Cuerpo", cilindro, Vector3.new(alto * 0.9, ancho, ancho), M.ColorCuerpo, Enum.Material.SmoothPlastic, modelo), PARADO)
	-- 2. La banda amarilla, en diagonal: un disco un poco más ancho, inclinado.
	agregar(pieza("Banda", cilindro, Vector3.new(0.2, ancho + 0.03, ancho + 0.03), M.ColorBanda, Enum.Material.SmoothPlastic, modelo),
		CFrame.Angles(math.rad(M.GiroBanda), 0, 0) * PARADO)
	-- 3 y 4. El rayo blanco, de frente: dos tiras en zigzag.
	local frente = -(ancho / 2 + 0.01)
	agregar(pieza("Rayo1", bloque, Vector3.new(0.09, 0.3, 0.02), M.ColorRayo, Enum.Material.SmoothPlastic, modelo),
		CFrame.new(0.04, 0.12, frente) * CFrame.Angles(0, 0, math.rad(-25)))
	agregar(pieza("Rayo2", bloque, Vector3.new(0.09, 0.3, 0.02), M.ColorRayo, Enum.Material.SmoothPlastic, modelo),
		CFrame.new(-0.04, -0.14, frente) * CFrame.Angles(0, 0, math.rad(-25)))
	-- 5 y 6. Los bordes plateados, arriba y abajo.
	agregar(pieza("BordeArriba", cilindro, Vector3.new(0.07, ancho * 0.96, ancho * 0.96), M.ColorMetal, Enum.Material.Metal, modelo),
		CFrame.new(0, alto * 0.45, 0) * PARADO)
	agregar(pieza("BordeAbajo", cilindro, Vector3.new(0.07, ancho * 0.9, ancho * 0.9), M.ColorMetal, Enum.Material.Metal, modelo),
		CFrame.new(0, -alto * 0.45, 0) * PARADO)
	-- 7. La tapa, un poco hundida dentro del borde.
	agregar(pieza("Tapa", cilindro, Vector3.new(0.03, ancho * 0.8, ancho * 0.8), M.ColorMetal, Enum.Material.Metal, modelo),
		CFrame.new(0, alto * 0.47, 0) * PARADO)
	-- 8. La anilla: se levanta al destapar.
	local anilla = pieza("Anilla", bloque, Vector3.new(0.16, 0.03, 0.22), M.ColorMetal, Enum.Material.Metal, modelo)
	agregar(anilla, CFrame.new(0, alto * 0.5, 0.06))
	-- Las gotitas del "¡tss!" salen de la tapa.
	local gotitas = Instance.new("ParticleEmitter")
	gotitas.Rate = 0
	gotitas.Color = ColorSequence.new(M.ColorGotitas)
	gotitas.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.02) })
	gotitas.Lifetime = NumberRange.new(0.3, 0.5)
	gotitas.Speed = NumberRange.new(5, 8)
	gotitas.SpreadAngle = Vector2.new(35, 35)
	gotitas.Acceleration = Vector3.new(0, -25, 0)
	gotitas.EmissionDirection = Enum.NormalId.Right -- el "arriba" de la tapa acostada
	gotitas.Parent = lista[7].parte
	-- (Se pone en el mundo recién cuando ya está en su lugar: ver tomarLata.)
	return { modelo = modelo, piezas = lista, anilla = anilla, gotitas = gotitas }
end

local function moverLata(lata: Lata, centro: CFrame)
	for _, p in lata.piezas do
		p.parte.CFrame = centro * p.relativa
	end
end

-- Dónde va la lata en la mano: la mano derecha del conductor (R15) o, si no
-- tiene, al lado de su cabeza o del asiento.
local function lugarEnMano(mulita: BasePart): CFrame
	local conductor = mulita:FindFirstChild("Conductor")
	local mano = conductor and (conductor:FindFirstChild("RightHand", true) or conductor:FindFirstChild("Right Arm", true))
	if mano ~= nil and mano:IsA("BasePart") then
		return mano.CFrame * CFrame.new(0, -0.2, -0.3)
	end
	local cabeza = conductor and conductor:FindFirstChild("Head", true)
	if cabeza ~= nil and cabeza:IsA("BasePart") then
		return cabeza.CFrame * CFrame.new(0.9, -0.6, -0.4)
	end
	return mulita.CFrame * CFrame.new(1, 1.5, 3)
end

local rayo = RaycastParams.new()
rayo.FilterType = Enum.RaycastFilterType.Exclude

-- La altura del piso debajo de un punto (o 6 studs más abajo, si no hay).
local function piso(desde: Vector3): number
	local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	rayo.FilterDescendantsInstances = if carpeta ~= nil then { carpeta } else {}
	local golpe = Workspace:Raycast(desde, Vector3.new(0, -40, 0), rayo)
	return if golpe ~= nil then golpe.Position.Y + M.Alto / 2 else desde.Y - 6
end

local function tomarLata(mulita: BasePart)
	local lata = crearLata()
	-- Primero en la mano y después en el mundo: si no, un cuadro se ve en el
	-- centro del mapa.
	moverLata(lata, lugarEnMano(mulita))
	lata.modelo.Parent = Workspace
	local inicio = os.clock()
	local suelto: CFrame? = nil
	local atras = Vector3.zero
	local suelo = 0
	local conexion: RBXScriptConnection? = nil
	local destapada = false
	conexion = RunService.RenderStepped:Connect(function()
		local t = os.clock() - inicio
		if mulita.Parent == nil then
			lata.modelo:Destroy()
			if conexion then
				conexion:Disconnect()
			end
			return
		end
		if t < M.Destapar then
			-- En la mano; a la mitad se levanta la anilla y salen las gotitas.
			moverLata(lata, lugarEnMano(mulita))
			if not destapada and t >= M.Destapar / 2 then
				destapada = true
				lata.piezas[8].relativa = CFrame.new(0, M.Alto * 0.55, 0.12) * CFrame.Angles(math.rad(-70), 0, 0)
				if not PreferenciasEfectos.reducidos() then
					lata.gotitas:Emit(M.Gotitas)
				end
			end
			return
		end
		-- Se suelta: desde donde estaba, hacia atrás de la mulita.
		local desde = suelto
		if desde == nil then
			local cf = lugarEnMano(mulita)
			suelto = cf
			desde = cf
			local mira = mulita.CFrame.LookVector
			atras = -Vector3.new(mira.X, 0, mira.Z).Unit
			suelo = piso(cf.Position)
		end
		local origen = (desde :: CFrame).Position
		local vuelo = t - M.Destapar
		if vuelo < M.DuracionVuelo then
			-- Una parábola que termina en el piso, girando.
			local f = vuelo / M.DuracionVuelo
			local altura = origen.Y + (suelo - origen.Y) * f + 4 * M.VueloArriba * f * (1 - f)
			local lugar = origen + atras * M.VueloAtras * f
			local giro = CFrame.Angles(f * M.VueltasVuelo * 2 * math.pi, 0, f * math.pi)
			moverLata(lata, CFrame.new(lugar.X, altura, lugar.Z) * giro)
			return
		end
		local rebote = vuelo - M.DuracionVuelo
		if rebote < M.DuracionRebote then
			-- Un saltito más, un poco más atrás, y queda acostada.
			local f = rebote / M.DuracionRebote
			local lugar = origen + atras * (M.VueloAtras + 1.5 * f)
			moverLata(lata, CFrame.new(lugar.X, suelo + 4 * M.AlturaRebote * f * (1 - f), lugar.Z) * CFrame.Angles(0, 0, math.pi / 2 + f * math.pi))
			return
		end
		lata.modelo:Destroy()
		if conexion then
			conexion:Disconnect()
		end
	end)
end

AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulita: any, poder: any)
	if tipo == "Poder" and poder == "MaxSpeed" and typeof(mulita) == "Instance" and mulita:IsA("BasePart") then
		tomarLata(mulita)
	end
end)

-- ── Mientras dura el turbo: líneas y viento ──────────────────────────────────
type Turbo = { cosas: { Instance } }
local turbos: { [BasePart]: Turbo } = {}

local function crearTurbo(mulita: BasePart): Turbo
	local cosas: { Instance } = {}
	-- Las líneas: un Trail por rueda, entre dos puntos pegados al eje (que
	-- no gira), cerca del piso.
	local eje = mulita:FindFirstChild("Eje", true)
	if eje ~= nil and eje:IsA("BasePart") then
		for _, nombre in { "RuedaIzquierda", "RuedaDerecha" } do
			local rueda = mulita:FindFirstChild(nombre, true)
			if rueda ~= nil and rueda:IsA("BasePart") then
				local centro = eje.CFrame:PointToObjectSpace(rueda.Position)
				local radio = rueda.Size.Y / 2
				local a0 = Instance.new("Attachment")
				a0.Position = centro + Vector3.new(0, -radio + 0.1, 0)
				a0.Parent = eje
				local a1 = Instance.new("Attachment")
				a1.Position = centro + Vector3.new(0, -radio + 0.45, 0)
				a1.Parent = eje
				local linea = Instance.new("Trail")
				linea.Attachment0 = a0
				linea.Attachment1 = a1
				linea.Color = ColorSequence.new(M.ColorLineas)
				linea.LightEmission = 0.8
				linea.Lifetime = M.DuracionLinea
				linea.Transparency = NumberSequence.new(0, 1)
				linea.FaceCamera = true
				linea.Parent = eje
				table.insert(cosas, a0)
				table.insert(cosas, a1)
				table.insert(cosas, linea)
			end
		end
	end
	-- El cono de viento: una pieza invisible delante de la mula que tira
	-- rayitas blancas hacia atrás, abriéndose (pegadas a la pieza).
	local frente = Instance.new("Part")
	frente.Name = "VientoMaxSpeed"
	frente.Size = Vector3.new(1.5, 1.5, 0.2)
	frente.Transparency = 1
	frente.CanCollide = false
	frente.CanQuery = false
	frente.CanTouch = false
	frente.Massless = true
	frente.CFrame = mulita.CFrame * CFrame.new(0, 1, -5)
	local union = Instance.new("WeldConstraint")
	union.Part0 = mulita
	union.Part1 = frente
	union.Parent = frente
	local viento = Instance.new("ParticleEmitter")
	viento.Color = ColorSequence.new(Color3.new(1, 1, 1))
	viento.Transparency = NumberSequence.new(0.35, 1)
	viento.LightEmission = 0.4
	viento.Size = NumberSequence.new(0.18)
	viento.Squash = NumberSequence.new(-2)
	viento.Orientation = Enum.ParticleOrientation.VelocityParallel
	viento.Lifetime = NumberRange.new(0.2, 0.3)
	viento.Speed = NumberRange.new(28, 36)
	viento.SpreadAngle = Vector2.new(22, 22)
	viento.EmissionDirection = Enum.NormalId.Back
	viento.LockedToPart = true
	viento.Rate = if PreferenciasEfectos.reducidos() then M.VientoPorSegundo / 4 else M.VientoPorSegundo
	viento.Parent = frente
	frente.Parent = mulita
	table.insert(cosas, frente)
	return { cosas = cosas }
end

local function quitarTurbo(mulita: BasePart)
	local t = turbos[mulita]
	if t ~= nil then
		for _, cosa in t.cosas do
			cosa:Destroy()
		end
		turbos[mulita] = nil
	end
end

RunService.RenderStepped:Connect(function()
	local ahora = Reloj.ahora()
	for mulita in turbos do
		if mulita.Parent == nil then
			quitarTurbo(mulita)
		end
	end
	local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	if carpeta == nil then
		return
	end
	for _, mulita in carpeta:GetChildren() do
		if not mulita:IsA("BasePart") then
			continue
		end
		local hasta = mulita:GetAttribute("MaxSpeedHasta")
		local activo = typeof(hasta) == "number" and ahora < hasta
		if activo and turbos[mulita] == nil then
			turbos[mulita] = crearTurbo(mulita)
		elseif not activo and turbos[mulita] ~= nil then
			quitarTurbo(mulita)
		end
	end
end)
