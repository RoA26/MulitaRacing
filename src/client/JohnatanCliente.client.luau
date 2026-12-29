--!strict
-- JohnatanCliente
-- Lo que se ve de Johnatan (el mazo lo mueve el servidor; aquí va lo demás):
--   - En TODAS las mulas marcadas (atributo JohnatanHasta, la hora del
--     rayo): un círculo amarillo en el piso que las sigue y el número de la
--     cuenta (3, 2, 1) flotando sobre ellas.
--   - En TU pantalla, si te marcaron a ti: el número grande en letras
--     recortadas y el cartel J.TextoMarcado ("¡JOHNATAN TE ENCONTRÓ!…").
--   - El rayo (aviso JohnatanRayo con el lugar): tramos en zigzag, blanco
--     por dentro y amarillo por fuera, que bajan en 0,08 s y se apagan en
--     0,3 s, con una luz solo alrededor y una mancha oscura en el piso.
-- Los truenos los pone SonidosCarrera; el cartel del resultado, el servidor.
-- Con efectos reducidos: el rayo sin luz y las letras sin caída.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local NombresPoderes = require(ReplicatedStorage.Compartido.NombresPoderes)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local TituloRecortado = require(script.Parent.TituloRecortado)

local J = ConfiguracionPoderes.Johnatan
local jugador = Players.LocalPlayer
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

-- Carpeta local (solo esta pantalla) para los círculos, el rayo y la mancha.
local carpeta = Instance.new("Folder")
carpeta.Name = "EfectosJohnatan"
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

-- Los rayos que buscan el piso no ven las mulas ni los efectos.
local rayoPiso = RaycastParams.new()
rayoPiso.FilterType = Enum.RaycastFilterType.Exclude

-- ── La pantalla (solo para el marcado) ───────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Johnatan"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local numeroGrande: TituloRecortado.Titulo? = nil
local cartel: TituloRecortado.Titulo? = nil
local ultimoNumero = 0

local function centrar(t: TituloRecortado.Titulo, altura: number)
	t.marco.AnchorPoint = Vector2.new(0.5, 0.5)
	t.marco.Position = UDim2.fromScale(0.5, altura)
	-- Si no entra a lo ancho (celular), se achica entero.
	local escala = Instance.new("UIScale")
	local ancho = pantalla.AbsoluteSize.X / math.max(EscalaInterfaz.valor(), 0.01)
	escala.Scale = math.min(1, ancho * 0.92 / math.max(t.ancho, 1))
	escala.Parent = t.marco
end

local function mostrarTitulo(texto: string, alto: number, altura: number): TituloRecortado.Titulo
	local t = TituloRecortado.crear(texto, alto, pantalla)
	centrar(t, altura)
	if PreferenciasEfectos.reducidos() then
		t.mostrar()
	else
		t.esconder()
		t.caer(0.03)
	end
	return t
end

local function limpiarPantalla()
	local n, c = numeroGrande, cartel
	if n ~= nil then
		n.destruir()
	end
	if c ~= nil then
		c.destruir()
	end
	numeroGrande, cartel = nil, nil
	ultimoNumero = 0
end

-- ── El círculo y el número sobre cada mula marcada ───────────────────────────
type Marca = { circulo: Part, cartelito: BillboardGui, texto: TextLabel }
local marcas: { [BasePart]: Marca } = {}

local function crearMarca(mulita: BasePart): Marca
	local circulo = pieza("CirculoJohnatan", J.ColorCirculo, Enum.PartType.Cylinder)
	circulo.Size = Vector3.new(0.15, J.RadioCirculo * 2, J.RadioCirculo * 2)
	circulo.Transparency = 0.45
	circulo.Parent = carpeta
	local cartelito = Instance.new("BillboardGui")
	cartelito.Size = UDim2.fromOffset(60, 60)
	cartelito.StudsOffset = Vector3.new(0, 4.5, 0)
	cartelito.AlwaysOnTop = true
	cartelito.Adornee = mulita
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.GothamBlack
	texto.TextScaled = true
	texto.TextColor3 = J.ColorCirculo
	texto.TextStrokeTransparency = 0
	texto.Parent = cartelito
	cartelito.Parent = carpeta
	return { circulo = circulo, cartelito = cartelito, texto = texto }
end

local function quitarMarca(mulita: BasePart)
	local m = marcas[mulita]
	if m ~= nil then
		m.circulo:Destroy()
		m.cartelito:Destroy()
		marcas[mulita] = nil
	end
end

local function actualizar()
	local ahora = Reloj.ahora()
	local carpetaMulitas = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	local mia = Mulitas.nombreDe(jugador)
	local yoMarcado = false
	if carpetaMulitas ~= nil then
		rayoPiso.FilterDescendantsInstances = { carpetaMulitas, carpeta }
		for _, mulita in carpetaMulitas:GetChildren() do
			if not mulita:IsA("BasePart") then
				continue
			end
			local hasta = mulita:GetAttribute("JohnatanHasta")
			if typeof(hasta) ~= "number" or ahora >= hasta + J.MargenTurbo + 0.2 then
				quitarMarca(mulita)
				continue
			end
			local m = marcas[mulita] or crearMarca(mulita)
			marcas[mulita] = m
			-- El círculo, en el piso debajo de la mula.
			local p = mulita.Position
			local piso = Workspace:Raycast(p, Vector3.new(0, -20, 0), rayoPiso)
			local y = if piso ~= nil then piso.Position.Y + 0.1 else p.Y - mulita.Size.Y / 2
			m.circulo.CFrame = CFrame.new(p.X, y, p.Z) * CFrame.Angles(0, 0, math.rad(90))
			local numero = math.clamp(math.ceil(hasta - ahora), 1, J.Cuenta)
			m.texto.Text = tostring(numero)
			-- El tuyo va grande en la pantalla; el chico lo ven los demás.
			m.cartelito.Enabled = mulita.Name ~= mia
			if mulita.Name == mia and ahora < hasta then
				yoMarcado = true
				if numero ~= ultimoNumero then
					ultimoNumero = numero
					local viejo = numeroGrande
					if viejo ~= nil then
						viejo.destruir()
					end
					numeroGrande = mostrarTitulo(tostring(numero), J.AltoNumero, J.AlturaNumero)
				end
				if cartel == nil then
					cartel = mostrarTitulo(NombresPoderes.rellenar(J.TextoMarcado, "Johnatan"), J.AltoTextoMarcado, J.AlturaTextoMarcado)
				end
			end
		end
	end
	for mulita in marcas do
		if mulita.Parent == nil then
			quitarMarca(mulita)
		end
	end
	if not yoMarcado and (numeroGrande ~= nil or cartel ~= nil) then
		limpiarPantalla()
	end
end

-- ── El rayo ──────────────────────────────────────────────────────────────────
local azar = Random.new()

local function rayo(suelo: Vector3)
	-- Los puntos del zigzag, de arriba hacia el piso: cada uno corrido a un
	-- lado al azar (los extremos, no: arranca arriba y pega justo ahí).
	local tramos = azar:NextInteger(J.TramosMinimo, J.TramosMaximo)
	local puntos: { Vector3 } = {}
	for i = 0, tramos do
		local f = i / tramos
		local desvio = if i == 0 or i == tramos
			then Vector3.zero
			else Vector3.new(azar:NextNumber(-1, 1), 0, azar:NextNumber(-1, 1)) * J.DesvioRayo
		table.insert(puntos, suelo + Vector3.new(0, J.AlturaRayo * (1 - f), 0) + desvio)
	end
	local partes: { Part } = {}
	-- Cada tramo: uno amarillo grueso (afuera) y uno blanco finito (adentro).
	-- Aparecen de arriba hacia abajo en BajadaRayo segundos.
	for i = 1, tramos do
		local a, b = puntos[i], puntos[i + 1]
		local largo = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		local afuera = pieza("RayoAfuera", J.ColorRayoAfuera, Enum.PartType.Block)
		afuera.Size = Vector3.new(0.9, 0.9, largo + 0.4)
		afuera.CFrame = cf
		afuera.Transparency = 0.35
		local adentro = pieza("RayoAdentro", J.ColorRayoAdentro, Enum.PartType.Block)
		adentro.Size = Vector3.new(0.35, 0.35, largo + 0.4)
		adentro.CFrame = cf
		table.insert(partes, afuera)
		table.insert(partes, adentro)
		task.delay(J.BajadaRayo * (i - 1) / tramos, function()
			afuera.Parent = carpeta
			adentro.Parent = carpeta
		end)
	end
	-- La luz, solo alrededor (una PointLight con poco alcance: nada de
	-- destello de pantalla completa).
	local foco = pieza("LuzRayo", J.ColorRayoAfuera, Enum.PartType.Ball)
	foco.Size = Vector3.new(0.1, 0.1, 0.1)
	foco.Transparency = 1
	foco.Position = suelo + Vector3.new(0, 3, 0)
	local luz = Instance.new("PointLight")
	luz.Range = J.RangoLuz
	luz.Brightness = J.BrilloLuz
	luz.Color = J.ColorRayoAfuera
	luz.Enabled = not PreferenciasEfectos.reducidos()
	luz.Parent = foco
	foco.Parent = carpeta
	-- La mancha oscura en el piso.
	local mancha = pieza("ManchaRayo", Color3.fromRGB(20, 18, 15), Enum.PartType.Cylinder)
	mancha.Material = Enum.Material.SmoothPlastic
	mancha.Size = Vector3.new(0.08, J.TamanoMancha, J.TamanoMancha)
	mancha.CFrame = CFrame.new(suelo + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
	mancha.Transparency = 0.25
	mancha.Parent = carpeta
	-- Se apaga: el rayo y la luz en ApagadoRayo; la mancha en DuracionMancha.
	task.delay(J.BajadaRayo, function()
		local info = TweenInfo.new(J.ApagadoRayo, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, p in partes do
			TweenService:Create(p, info, { Transparency = 1 }):Play()
		end
		TweenService:Create(luz, info, { Brightness = 0 }):Play()
		task.delay(J.ApagadoRayo + 0.05, function()
			for _, p in partes do
				p:Destroy()
			end
			foco:Destroy()
		end)
	end)
	TweenService:Create(mancha, TweenInfo.new(J.DuracionMancha, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	task.delay(J.DuracionMancha + 0.05, function()
		mancha:Destroy()
	end)
end

AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulita: any, dato: any)
	if tipo == "JohnatanRayo" and typeof(dato) == "Vector3" then
		rayo(dato)
		if typeof(mulita) == "Instance" and mulita:IsA("BasePart") then
			quitarMarca(mulita)
			if mulita.Name == Mulitas.nombreDe(jugador) then
				limpiarPantalla()
			end
		end
	end
end)

RunService.RenderStepped:Connect(actualizar)
