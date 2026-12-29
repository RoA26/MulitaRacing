--!strict
-- Vive200Cliente
-- Lo que se ve de Vive200 (las reglas las lleva el servidor en ControlGalope
-- y las publica en la mulita: Vive200Hasta, Vive200Nivel, Vive200Pausa):
--   - En TODAS las mulas: la botellita verde en la mano al activarlo (se
--     destapa, salta el corcho y desaparece) y chispas verdes en la crin y
--     la cola mientras dura, más cuanto más alto el nivel. (La estela
--     arcoíris desde el nivel 3 la pone el servidor.)
--   - En TU pantalla, con cada galope perfecto: dispara el momento
--     (MomentoGalope: tensión y disparo; estirón cada tres seguidos), y
--     aquí se dibujan los colores apagados de la tensión y las líneas de
--     velocidad del estirón. Con el pique activo y sin Vive200, la versión
--     chica del pique.
--   - En TU pantalla, mientras dura: un aro que crece en cada perfecto y el
--     número del nivel (es lo único que queda con efectos reducidos).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local NombresPoderes = require(ReplicatedStorage.Compartido.NombresPoderes)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local MiMulita = require(script.Parent.MiMulita)
local MomentoGalope = require(script.Parent.MomentoGalope)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local V = ConfiguracionPoderes.Vive200
local M = V.Momento
local jugador = Players.LocalPlayer
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local AvisoEfecto = Remotos:WaitForChild("AvisoEfecto") :: RemoteEvent
local ResultadoGalope = Remotos:WaitForChild("ResultadoGalope") :: RemoteEvent

local miMulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	miMulita = nueva
end)

local function conVive200(m: BasePart): (boolean, number)
	local hasta = m:GetAttribute("Vive200Hasta")
	local activo = typeof(hasta) == "number" and Reloj.ahora() < hasta and m:GetAttribute("Vive200Pausa") == nil
	local nivel = m:GetAttribute("Vive200Nivel")
	return activo, if typeof(nivel) == "number" then nivel else 0
end

local function adorno(nombre: string, forma: Enum.PartType, tamano: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Shape = forma
	p.Size = tamano
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

-- ── La botellita (7 piezas) ──────────────────────────────────────────────────
-- Vidrio verde con tapón de corcho y una etiqueta con una herradura
-- pintada. Se arma parada a lo largo de Y; los cilindros de Roblox van a lo
-- largo de X, por eso el giro de 90° en Z.
local DE_PIE = CFrame.Angles(0, 0, math.rad(90))
type Pieza = { parte: BasePart, relativa: CFrame }

local function crearBotellita(): ({ Pieza }, Model)
	local modelo = Instance.new("Model")
	modelo.Name = "Vive200Botellita"
	local A = V.Alto
	local piezas: { Pieza } = {}
	local function agregar(p: BasePart, relativa: CFrame)
		p.Parent = modelo
		table.insert(piezas, { parte = p, relativa = relativa })
	end
	local function vidrio(nombre: string, forma: Enum.PartType, tamano: Vector3, relativa: CFrame)
		local p = adorno(nombre, forma, tamano, V.ColorVidrio)
		p.Material = Enum.Material.Glass
		p.Transparency = 0.25
		agregar(p, relativa)
	end
	-- 1. El cuerpo y 2. el fondo, más grueso.
	vidrio("Cuerpo", Enum.PartType.Cylinder, Vector3.new(A * 0.55, A * 0.42, A * 0.42), CFrame.new(0, -A * 0.12, 0) * DE_PIE)
	vidrio("Fondo", Enum.PartType.Cylinder, Vector3.new(A * 0.08, A * 0.45, A * 0.45), CFrame.new(0, -A * 0.4, 0) * DE_PIE)
	-- 3. El hombro redondo, 4. el cuello y 5. el labio.
	vidrio("Hombro", Enum.PartType.Ball, Vector3.new(A * 0.42, A * 0.42, A * 0.42), CFrame.new(0, A * 0.15, 0))
	vidrio("Cuello", Enum.PartType.Cylinder, Vector3.new(A * 0.25, A * 0.16, A * 0.16), CFrame.new(0, A * 0.38, 0) * DE_PIE)
	vidrio("Labio", Enum.PartType.Cylinder, Vector3.new(A * 0.05, A * 0.2, A * 0.2), CFrame.new(0, A * 0.5, 0) * DE_PIE)
	-- 6. El corcho.
	local corcho = adorno("Corcho", Enum.PartType.Cylinder, Vector3.new(A * 0.16, A * 0.15, A * 0.15), V.ColorCorcho)
	corcho.Material = Enum.Material.Wood
	agregar(corcho, CFrame.new(0, A * 0.58, 0) * DE_PIE)
	-- 7. La etiqueta con la herradura pintada (una "U" en una SurfaceGui).
	local etiqueta = adorno("Etiqueta", Enum.PartType.Block, Vector3.new(A * 0.3, A * 0.25, 0.02), V.ColorHerradura)
	etiqueta.Material = Enum.Material.SmoothPlastic
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.CanvasSize = Vector2.new(60, 50)
	gui.LightInfluence = 0.5
	local u = Instance.new("TextLabel")
	u.Size = UDim2.fromScale(1, 1)
	u.BackgroundTransparency = 1
	u.Font = Enum.Font.GothamBlack
	u.Text = "U"
	u.TextScaled = true
	u.TextColor3 = Color3.fromRGB(40, 120, 60)
	u.Parent = gui
	gui.Parent = etiqueta
	agregar(etiqueta, CFrame.new(0, -A * 0.12, A * 0.215))
	return piezas, modelo
end

local function lugarEnMano(mulita: BasePart): CFrame
	local conductor = mulita:FindFirstChild("Conductor")
	local mano = conductor and (conductor:FindFirstChild("RightHand", true) or conductor:FindFirstChild("Right Arm", true))
	if mano ~= nil and mano:IsA("BasePart") then
		return mano.CFrame * CFrame.new(0, -0.1, -0.35)
	end
	return mulita.CFrame * CFrame.new(1, 1.5, 3)
end

local function tomarBotellita(mulita: BasePart)
	local piezas, modelo = crearBotellita()
	-- Primero en su lugar y después en el mundo (si no, un cuadro en el
	-- centro del mapa).
	local function mover(centro: CFrame)
		for _, p in piezas do
			p.parte.CFrame = centro * p.relativa
		end
	end
	mover(lugarEnMano(mulita))
	modelo.Parent = Workspace
	local corcho = piezas[6]
	local inicio = os.clock()
	local conexion: RBXScriptConnection
	conexion = RunService.RenderStepped:Connect(function()
		local t = os.clock() - inicio
		if mulita.Parent == nil or t > V.EnMano then
			conexion:Disconnect()
			modelo:Destroy()
			return
		end
		-- A los 0,2 s salta el corcho: sube girando y se aleja.
		if t > 0.2 then
			local vuelo = t - 0.2
			corcho.relativa = CFrame.new(0.6 * vuelo, V.Alto * 0.58 + 6 * vuelo - 9 * vuelo * vuelo, 0) * CFrame.Angles(vuelo * 12, 0, 0) * DE_PIE
		end
		-- Al final se desvanece.
		if t > V.EnMano - 0.3 then
			local f = (t - (V.EnMano - 0.3)) / 0.3
			for _, p in piezas do
				p.parte.Transparency = math.max(p.parte.Transparency, f)
			end
		end
		mover(lugarEnMano(mulita))
	end)
end

-- ── Chispas verdes en la crin y la cola ──────────────────────────────────────
local chispas: { [BasePart]: { ParticleEmitter } } = {}

local function emisorEn(parte: BasePart): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "ChispasVive200"
	e.Color = ColorSequence.new(V.ColorChispas)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.3, 0)
	e.Lifetime = NumberRange.new(0.3, 0.6)
	e.Speed = NumberRange.new(1, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.Parent = parte
	return e
end

local function actualizarChispas(mulita: BasePart, activo: boolean, nivel: number)
	local lista = chispas[mulita]
	if not activo then
		if lista ~= nil then
			for _, e in lista do
				e:Destroy()
			end
			chispas[mulita] = nil
		end
		return
	end
	if lista == nil then
		lista = {}
		local aspecto = mulita:FindFirstChild("Aspecto")
		if aspecto ~= nil then
			for _, parte in aspecto:GetDescendants() do
				if parte:IsA("BasePart") and (parte.Name == "Crin" or parte.Name == "Cola") then
					table.insert(lista, emisorEn(parte))
				end
			end
		end
		chispas[mulita] = lista
	end
	local porSegundo = V.ChispasBase + V.ChispasPorNivel * nivel
	if PreferenciasEfectos.reducidos() then
		porSegundo = math.min(porSegundo, 6)
	end
	for _, e in lista :: { ParticleEmitter } do
		e.Rate = porSegundo
		e.Size = NumberSequence.new(0.25 + 0.05 * nivel, 0)
	end
end

-- ── Tu pantalla: colores, líneas, aro y nivel ────────────────────────────────
local colores = Instance.new("ColorCorrectionEffect")
colores.Name = "Vive200Colores"
colores.Enabled = false
colores.Parent = Lighting

local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Vive200"
pantalla.ResetOnSpawn = false
pantalla.IgnoreGuiInset = true
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Galope
pantalla.Parent = jugador:WaitForChild("PlayerGui")

-- Las líneas de velocidad: salen del centro hacia los bordes.
type Linea = { marco: Frame, angulo: number, desfase: number }
local lineas: { Linea } = {}
local azar = Random.new()
for i = 1, M.Lineas do
	local marco = Instance.new("Frame")
	marco.AnchorPoint = Vector2.new(0.5, 0.5)
	marco.BackgroundColor3 = Color3.new(1, 1, 1)
	marco.BorderSizePixel = 0
	marco.Visible = false
	marco.Parent = pantalla
	table.insert(lineas, { marco = marco, angulo = (i / M.Lineas) * 2 * math.pi + azar:NextNumber(-0.1, 0.1), desfase = azar:NextNumber() })
end

-- El número del nivel y el aro que crece, a la derecha del círculo del
-- galope (encima lo tapaba).
local nivelTexto = Instance.new("TextLabel")
nivelTexto.Name = "Nivel"
nivelTexto.AnchorPoint = Vector2.new(0.5, 0.5)
nivelTexto.Position = UDim2.new(0.5, 130, 0.78, 0)
nivelTexto.Size = UDim2.fromOffset(120, 44)
nivelTexto.BackgroundTransparency = 1
nivelTexto.Font = Enum.Font.GothamBlack
nivelTexto.TextScaled = true
nivelTexto.TextColor3 = V.ColorChispas
nivelTexto.TextStrokeTransparency = 0
nivelTexto.Visible = false
nivelTexto.Parent = pantalla

local aro = Instance.new("Frame")
aro.AnchorPoint = Vector2.new(0.5, 0.5)
aro.Position = nivelTexto.Position
aro.BackgroundTransparency = 1
aro.Visible = false
local bordeAro = Instance.new("UIStroke")
bordeAro.Thickness = 4
bordeAro.Color = V.ColorChispas
bordeAro.Parent = aro
local redondo = Instance.new("UICorner")
redondo.CornerRadius = UDim.new(0.5, 0)
redondo.Parent = aro
aro.Parent = pantalla

local function soltarAro()
	aro.Visible = true
	aro.Size = UDim2.fromOffset(40, 40)
	bordeAro.Transparency = 0
	local crecer = TweenService:Create(aro, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(150, 150) })
	TweenService:Create(bordeAro, TweenInfo.new(0.45), { Transparency = 1 }):Play()
	crecer.Completed:Once(function()
		aro.Visible = false
	end)
	crecer:Play()
end

-- Perfectos seguidos con Vive200 (el estirón va en el 3.º, 6.º…: con el
-- nivel solo no alcanza, porque en el tope se queda en el mismo número).
local racha = 0

ResultadoGalope.OnClientEvent:Connect(function(resultado: string)
	local m = miMulita
	if m == nil then
		return
	end
	local activo = conVive200(m)
	if resultado ~= Nombres.Galope.Perfecto then
		if resultado ~= Nombres.Galope.Rechazado then
			racha = 0
		end
		return
	end
	if activo then
		racha += 1
		soltarAro()
		MomentoGalope.disparar(if racha % 3 == 0 then "Estiron" else "Normal")
	elseif Mulitas.efectoActivo(m, "PiqueHasta") then
		MomentoGalope.disparar("Pique")
	end
end)

AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulita: any, poder: any)
	if tipo == "Poder" and poder == "Vive200" and typeof(mulita) == "Instance" and mulita:IsA("BasePart") then
		tomarBotellita(mulita)
		if mulita == miMulita then
			racha = 0
		end
	end
end)

RunService.RenderStepped:Connect(function()
	-- Las chispas, en todas las mulas.
	local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	if carpeta ~= nil then
		for _, mulita in carpeta:GetChildren() do
			if mulita:IsA("BasePart") then
				local activo, nivel = conVive200(mulita)
				actualizarChispas(mulita, activo, nivel)
			end
		end
	end
	for mulita in chispas do
		if mulita.Parent == nil then
			chispas[mulita] = nil
		end
	end

	-- Tu nivel.
	local m = miMulita
	local activo, nivel = false, 0
	if m ~= nil then
		activo, nivel = conVive200(m)
	end
	nivelTexto.Visible = activo
	nivelTexto.Text = if nivel > 0 then "×" .. nivel else NombresPoderes.mayusculas(V.Nombre)

	-- Los colores de la tensión y las líneas del estirón.
	local v = MomentoGalope.valores()
	colores.Enabled = v.color > 0.001
	colores.Saturation = -v.color
	local ahora = os.clock()
	for _, linea in lineas do
		local marco = linea.marco
		if v.lineas <= 0.01 then
			marco.Visible = false
			continue
		end
		-- Cada línea corre del centro al borde, una y otra vez.
		local avance = (ahora * 3 + linea.desfase) % 1
		local radio = 0.15 + avance * 0.6
		local largo = 60 + avance * 140
		marco.Visible = true
		marco.Size = UDim2.fromOffset(largo, 4)
		marco.Rotation = math.deg(linea.angulo)
		-- En proporción de la pantalla (la escala de la interfaz no la toca).
		marco.Position = UDim2.fromScale(0.5 + math.cos(linea.angulo) * radio / 2, 0.5 + math.sin(linea.angulo) * radio / 2)
		marco.BackgroundTransparency = 1 - v.lineas * 0.85 * (1 - avance * 0.6)
	end
end)
