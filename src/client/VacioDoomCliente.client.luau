--!strict
-- VacioDoomCliente
-- Lo que se ve del Vacío y del Doom que no mueve el servidor:
--   Vacío
--     - A quien tiene delante (aviso VacioAviso), si eres tú: el cartel
--       "¡VACÍO! ¡QUÍTATE DEL MEDIO!" en letras recortadas (el zumbido lo
--       pone SonidosCarrera).
--     - A quien golpea (VacioGolpe): su silueta morada un instante.
--   Doom
--     - El aviso (DoomAviso): "DOOM" arriba en letras recortadas verdes y
--       negras y el cielo un poco verde (sin el cielo con efectos reducidos).
--     - Un círculo verde bajo cada rival (atributos DoomFija, DoomCae y
--       DoomLateral que pone el servidor): lo sigue, y al fijarse avanza con
--       él por la pista pero queda en su carril, más brillante y latiendo.
--     - Los láseres (DoomLaser con el lugar): un haz verde con centro casi
--       blanco, partículas negras que suben en espiral y un aro quemado con
--       brasas. Se reutilizan (con 8 corredores son 7 a la vez).
-- El círculo y los carteles se quedan con efectos reducidos: informan.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local NombresPoderes = require(ReplicatedStorage.Compartido.NombresPoderes)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local RutaPista = require(ReplicatedStorage.Compartido.RutaPista)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local TituloRecortado = require(script.Parent.TituloRecortado)

local V = ConfiguracionPoderes.Vacio
local D = ConfiguracionPoderes.Doom
local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

local carpeta = Instance.new("Folder")
carpeta.Name = "EfectosVacioDoom"
carpeta.Parent = Workspace

local function pieza(nombre: string, color: Color3, forma: Enum.PartType): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Shape = forma
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local rayoPiso = RaycastParams.new()
rayoPiso.FilterType = Enum.RaycastFilterType.Exclude

-- La línea central de la pista que se corre (para el carril del círculo).
local rutaGuardada: { nombre: any, xs: { number }, zs: { number } } = { nombre = false, xs = {}, zs = {} }
local function rutaActual(): ({ number }, { number })
	local nombre = EstadoPartida:GetAttribute("Pista")
	if rutaGuardada.nombre ~= nombre then
		local xs, zs = {}, {}
		for _, pista in ConfiguracionPista.Pistas do
			if pista.Nombre == nombre then
				for _, punto in pista.Puntos do
					table.insert(xs, pista.Origen.X + punto.X)
					table.insert(zs, pista.Origen.Z + punto.Z)
				end
			end
		end
		rutaGuardada = { nombre = nombre, xs = xs, zs = zs }
	end
	return rutaGuardada.xs, rutaGuardada.zs
end

-- ── Carteles en la pantalla ──────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "VacioDoom"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local function mostrarTitulo(texto: string, alto: number, altura: number, duracion: number): TituloRecortado.Titulo
	local t = TituloRecortado.crear(texto, alto, pantalla)
	t.marco.AnchorPoint = Vector2.new(0.5, 0.5)
	t.marco.Position = UDim2.fromScale(0.5, altura)
	-- Si no entra a lo ancho (celular), se achica entero.
	local escala = Instance.new("UIScale")
	local ancho = pantalla.AbsoluteSize.X / math.max(EscalaInterfaz.valor(), 0.01)
	escala.Scale = math.min(1, ancho * 0.92 / math.max(t.ancho, 1))
	escala.Parent = t.marco
	if PreferenciasEfectos.reducidos() then
		t.mostrar()
	else
		t.esconder()
		t.caer(0.03)
	end
	task.delay(duracion, t.destruir)
	return t
end

-- "DOOM" en verde y negro (las letras recortadas vienen en blanco, rojo y
-- negro): las cajas claras pasan a verde con letra negra; las negras quedan
-- con letra verde; las sueltas, verdes.
local function pintarDoom(t: TituloRecortado.Titulo)
	for _, d in t.marco:GetDescendants() do
		if d:IsA("Frame") and d.Name == "Caja" then
			local c = d.BackgroundColor3
			local negra = c.R + c.G + c.B < 0.3
			if not negra then
				d.BackgroundColor3 = D.Color
			end
			for _, hijo in d:GetChildren() do
				if hijo:IsA("TextLabel") then
					hijo.TextColor3 = if negra then D.Color else Color3.new(0, 0, 0)
				end
			end
		elseif d:IsA("TextLabel") and d.Parent ~= nil and d.Parent.Name == "Letra" then
			d.TextColor3 = D.Color
		end
	end
end

-- ── El cielo verde ───────────────────────────────────────────────────────────
local cielo = Instance.new("ColorCorrectionEffect")
cielo.Name = "DoomCielo"
cielo.Enabled = false
cielo.Parent = Lighting

local function pintarCielo(hasta: number)
	if PreferenciasEfectos.reducidos() then
		return
	end
	cielo.TintColor = Color3.new(1, 1, 1)
	cielo.Enabled = true
	local falta = math.max(hasta - Reloj.ahora(), 0.2)
	TweenService:Create(cielo, TweenInfo.new(0.3), { TintColor = D.TinteCielo }):Play()
	task.delay(falta + 0.3, function()
		local volver = TweenService:Create(cielo, TweenInfo.new(0.5), { TintColor = Color3.new(1, 1, 1) })
		volver:Play()
		volver.Completed:Once(function()
			cielo.Enabled = false
		end)
	end)
end

-- ── Los círculos del Doom ────────────────────────────────────────────────────
-- Cada círculo es una placa invisible con un círculo dibujado encima
-- (SurfaceGui): relleno translúcido y borde grueso. Con una pieza de Neon,
-- de noche (Óvalo) el resplandor teñía toda la pantalla de verde.
type Circulo = { placa: Part, relleno: Frame, borde: UIStroke }
local circulos: { [BasePart]: Circulo? } = {}

local function crearCirculo(): Circulo
	local placa = pieza("CirculoDoom", D.Color, Enum.PartType.Block)
	placa.Size = Vector3.new(D.Radio * 2, 0.1, D.Radio * 2)
	placa.Transparency = 1
	placa.Parent = carpeta
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.CanvasSize = Vector2.new(200, 200)
	gui.Parent = placa
	local relleno = Instance.new("Frame")
	relleno.Size = UDim2.fromScale(1, 1)
	relleno.BackgroundColor3 = D.Color
	relleno.BorderSizePixel = 0
	relleno.Parent = gui
	local redondo = Instance.new("UICorner")
	redondo.CornerRadius = UDim.new(0.5, 0)
	redondo.Parent = relleno
	local borde = Instance.new("UIStroke")
	borde.Color = D.Color
	borde.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borde.Parent = relleno
	return { placa = placa, relleno = relleno, borde = borde }
end

local function quitarCirculo(mulita: BasePart)
	local c = circulos[mulita]
	if c ~= nil then
		c.placa:Destroy()
		circulos[mulita] = nil
	end
end

local function actualizarCirculos()
	local ahora = Reloj.ahora()
	local carpetaMulitas = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	if carpetaMulitas ~= nil then
		rayoPiso.FilterDescendantsInstances = { carpetaMulitas, carpeta }
		for _, mulita in carpetaMulitas:GetChildren() do
			if not mulita:IsA("BasePart") then
				continue
			end
			local cae = mulita:GetAttribute("DoomCae")
			if typeof(cae) ~= "number" or ahora >= cae + 0.3 then
				quitarCirculo(mulita)
				continue
			end
			local existente = circulos[mulita]
			local c: Circulo
			if existente ~= nil then
				c = existente
			else
				c = crearCirculo()
				circulos[mulita] = c
			end
			local p = mulita.Position
			local x, z = p.X, p.Z
			local lateral = mulita:GetAttribute("DoomLateral")
			local fijo = typeof(lateral) == "number"
			if fijo then
				-- Fijo: avanza con la mula por la pista, en su carril.
				local xs, zs = rutaActual()
				if #xs >= 2 then
					local s = RutaPista.proyectar(xs, zs, p.X, p.Z)
					x, z = RutaPista.punto(xs, zs, s, lateral :: number)
				end
			end
			local piso = Workspace:Raycast(Vector3.new(x, p.Y + 2, z), Vector3.new(0, -24, 0), rayoPiso)
			local y = if piso ~= nil then piso.Position.Y + 0.1 else p.Y - mulita.Size.Y / 2
			-- Más brillante y latiendo cuando se fija (forma además del
			-- color: el que no distingue el verde lo ve latir).
			local latido = if fijo then 1 + math.sin(ahora * math.pi * 8) * 0.06 else 1
			c.placa.Size = Vector3.new(D.Radio * 2 * latido, 0.1, D.Radio * 2 * latido)
			c.relleno.BackgroundTransparency = if fijo then 0.45 else 0.75
			c.borde.Thickness = if fijo then 14 else 6
			c.placa.CFrame = CFrame.new(x, y, z)
		end
	end
	for mulita in circulos do
		if mulita.Parent == nil then
			quitarCirculo(mulita)
		end
	end
end

-- ── Los láseres ──────────────────────────────────────────────────────────────
type Laser = { haz: Part, centro: Part, quemado: Part, borde: Part, chispas: ParticleEmitter, luz: PointLight, libre: boolean }
local lasers: { Laser } = {}

local function crearLaser(): Laser
	-- Los cilindros de Roblox son largos en X: se paran con un giro de 90°.
	local haz = pieza("HazDoom", D.Color, Enum.PartType.Cylinder)
	haz.Transparency = 1
	haz.Parent = carpeta
	local centro = pieza("CentroDoom", D.ColorCentro, Enum.PartType.Cylinder)
	centro.Transparency = 1
	centro.Parent = carpeta
	local quemado = pieza("QuemadoDoom", Color3.fromRGB(25, 22, 20), Enum.PartType.Cylinder)
	quemado.Material = Enum.Material.Slate
	quemado.Size = Vector3.new(0.12, 5, 5)
	quemado.Transparency = 1
	quemado.Parent = carpeta
	local borde = pieza("BordeDoom", D.Color, Enum.PartType.Cylinder)
	borde.Size = Vector3.new(0.08, 6.4, 6.4)
	borde.Transparency = 1
	borde.Parent = carpeta
	-- Partículas negras que suben y giran: están pegadas al haz
	-- (LockedToPart) y el haz gira, así dibujan una espiral.
	local chispas = Instance.new("ParticleEmitter")
	chispas.Shape = Enum.ParticleEmitterShape.Cylinder
	chispas.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	chispas.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	chispas.EmissionDirection = Enum.NormalId.Right
	chispas.LockedToPart = true
	-- Negras con un borde verde oscuro al final de su vida: sobre el haz se
	-- ven negras, y de noche el verde las separa del cielo.
	chispas.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(5, 5, 5)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(10, 30, 10)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 140, 20)),
	})
	chispas.LightEmission = 0
	chispas.Size = NumberSequence.new(0.7, 0.2)
	chispas.Speed = NumberRange.new(10, 16)
	chispas.SpreadAngle = Vector2.new(15, 15)
	chispas.Lifetime = NumberRange.new(0.5, 0.9)
	chispas.Rotation = NumberRange.new(0, 360)
	chispas.Enabled = false
	chispas.Parent = haz
	local luz = Instance.new("PointLight")
	luz.Color = D.Color
	luz.Range = D.RangoLuz
	luz.Brightness = 0
	luz.Shadows = false
	luz.Parent = quemado
	return { haz = haz, centro = centro, quemado = quemado, borde = borde, chispas = chispas, luz = luz, libre = true }
end

local function laserLibre(): Laser
	for _, l in lasers do
		if l.libre then
			return l
		end
	end
	local l = crearLaser()
	table.insert(lasers, l)
	return l
end

local vertical = CFrame.Angles(0, 0, math.rad(90))

local function caerLaser(punto: Vector3)
	local l = laserLibre()
	l.libre = false
	local baja = CalidadGrafica.nombre() == "Baja"
	local arriba = D.AlturaHaz
	local inicio = os.clock()
	local giro = 0
	l.chispas.Rate = if baja then 20 else 40
	l.chispas.Enabled = true
	l.luz.Enabled = not baja
	l.luz.Brightness = 3
	l.quemado.CFrame = CFrame.new(punto + Vector3.new(0, 0.08, 0)) * vertical
	l.borde.CFrame = CFrame.new(punto + Vector3.new(0, 0.04, 0)) * vertical
	l.quemado.Transparency = 1
	l.borde.Transparency = 1
	local conexion: RBXScriptConnection
	conexion = RunService.RenderStepped:Connect(function(dt: number)
		local t = os.clock() - inicio
		giro += dt * 6
		local ancho: number
		local largo: number
		if t < D.BajaHaz then
			-- Baja desde arriba.
			ancho = D.AnchoHaz
			largo = arriba * (t / D.BajaHaz)
		elseif t < D.BajaHaz + D.QuedaHaz then
			ancho = D.AnchoHaz
			largo = arriba
			l.quemado.Transparency = 0
			l.borde.Transparency = 0.2
		elseif t < D.BajaHaz + D.QuedaHaz + D.CierraHaz then
			-- Se cierra: se adelgaza hasta desaparecer.
			ancho = D.AnchoHaz * (1 - (t - D.BajaHaz - D.QuedaHaz) / D.CierraHaz)
			largo = arriba
		else
			-- Solo queda el aro quemado con brasas.
			l.haz.Transparency = 1
			l.centro.Transparency = 1
			local f = (t - D.BajaHaz - D.QuedaHaz - D.CierraHaz) / D.DuracionQuemado
			l.chispas.Rate = if baja then 4 else 8
			l.luz.Brightness = math.max(0, 1 - f * 3)
			l.borde.Transparency = 0.2 + 0.8 * math.min(f * 2, 1)
			l.quemado.Transparency = math.max(0, f * 2 - 1)
			if f >= 1 then
				conexion:Disconnect()
				l.chispas.Enabled = false
				l.quemado.Transparency = 1
				l.borde.Transparency = 1
				l.luz.Brightness = 0
				l.libre = true
			end
			return
		end
		local centroHaz = punto + Vector3.new(0, arriba - largo / 2, 0)
		local orientacion = CFrame.new(centroHaz) * vertical * CFrame.Angles(giro, 0, 0)
		l.haz.Size = Vector3.new(math.max(largo, 0.1), ancho, ancho)
		l.haz.CFrame = orientacion
		l.haz.Transparency = 0.25
		l.centro.Size = Vector3.new(math.max(largo, 0.1), ancho * 0.4, ancho * 0.4)
		l.centro.CFrame = orientacion
		l.centro.Transparency = 0
	end)
end

-- ── Avisos ───────────────────────────────────────────────────────────────────
AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulita: any, dato: any)
	if tipo == "VacioAviso" then
		if typeof(mulita) == "Instance" and mulita.Name == Mulitas.nombreDe(jugador) then
			mostrarTitulo(NombresPoderes.rellenar(V.TextoAviso, "Vacio"), 70, 0.3, 1.6)
		end
	elseif tipo == "VacioGolpe" then
		if typeof(mulita) == "Instance" and mulita:IsA("BasePart") then
			-- La silueta morada, un instante (la que se ve aunque esté detrás).
			local silueta = Instance.new("Highlight")
			silueta.FillColor = V.ColorPiel
			silueta.OutlineColor = V.ColorPiel
			silueta.FillTransparency = 0.3
			silueta.OutlineTransparency = 0
			silueta.Adornee = mulita
			silueta.Parent = carpeta
			TweenService:Create(silueta, TweenInfo.new(V.DuracionSilueta), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
			task.delay(V.DuracionSilueta + 0.05, function()
				silueta:Destroy()
			end)
		end
	elseif tipo == "DoomAviso" then
		local hasta = if typeof(dato) == "number" then dato else Reloj.ahora() + D.Aviso
		local t = mostrarTitulo(NombresPoderes.mayusculas(D.Nombre), D.AltoTitulo, D.AlturaTitulo, math.max(hasta - Reloj.ahora(), 0.5) + 0.4)
		pintarDoom(t)
		pintarCielo(hasta)
	elseif tipo == "DoomLaser" and typeof(dato) == "Vector3" then
		caerLaser(dato)
	end
end)

RunService.RenderStepped:Connect(actualizarCirculos)
