--!strict
-- EfectosEventos
-- Lo que se ve en TU pantalla de los eventos de la carrera:
--   - El meteorito: el servidor pone el círculo y la sombra (ControlMeteorito);
--     aquí la sombra se oscurece y crece, el círculo se va llenando (cuenta
--     cuánto falta) y la roca baja desde el cielo. Al caer, polvo y una
--     sacudida de cámara si estás cerca.
--   - El tramo final: un aviso grande "¡ÚLTIMA VUELTA!" (la música la acelera
--     SonidosCarrera).
-- Solo imagen: los golpes y el cráter los decide el servidor.
-- Sin destellos: nada brilla ni parpadea; todo entra y sale de a poco. Con
-- efectos reducidos o en calidad Baja no hay humo ni polvo (la roca, el
-- círculo y la sombra se ven siempre: avisan dónde cae).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionEventos = require(ReplicatedStorage.Compartido.ConfiguracionEventos)
local ConfiguracionImpacto = require(ReplicatedStorage.Compartido.ConfiguracionImpacto)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ReglasMeteorito = require(ReplicatedStorage.Compartido.ReglasMeteorito)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local SacudidaCamara = require(script.Parent.SacudidaCamara)

local M = ConfiguracionEventos.Meteorito
local T = ConfiguracionEventos.TramoFinal
local jugador = Players.LocalPlayer
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent
local TEXTURA_HUMO = "rbxasset://textures/particles/smoke_main.dds"

local function conParticulas(): boolean
	return not PreferenciasEfectos.reducidos() and CalidadGrafica.nivel().Particulas
end

-- Una pieza solo de adorno (no choca, no la ven los rayos).
local function adorno(nombre: string, forma: Enum.PartType, tamano: Vector3, color: Color3): Part
	local pieza = Instance.new("Part")
	pieza.Name = nombre
	pieza.Shape = forma
	pieza.Size = tamano
	pieza.Color = color
	pieza.Anchored = true
	pieza.CanCollide = false
	pieza.CanQuery = false
	pieza.CanTouch = false
	pieza.CastShadow = false
	return pieza
end

-- ── Meteorito ────────────────────────────────────────────────────────────────
type Caida = {
	aviso: Model,
	caeEn: number,
	centro: Vector3,
	roca: Part,
	relleno: Part,
	sombra: BasePart?,
	-- De qué lado viene (cae inclinada, para que se vea venir).
	lado: Vector3,
}
local caidas: { Caida } = {}

local function alAparecerAviso(aviso: Instance)
	if not aviso:IsA("Model") then
		return
	end
	local circulo = aviso:WaitForChild("Circulo", 5)
	local caeEn = aviso:GetAttribute("CaeEn")
	if circulo == nil or not circulo:IsA("BasePart") or typeof(caeEn) ~= "number" then
		return
	end
	local centro = circulo.Position
	-- La roca: una bola de piedra con humo (si hay partículas).
	local roca = adorno("Roca", Enum.PartType.Ball, Vector3.one * M.Tamano, M.ColorRoca)
	roca.Material = Enum.Material.Basalt
	if conParticulas() then
		local humo = Instance.new("ParticleEmitter")
		humo.Texture = TEXTURA_HUMO
		humo.LightEmission = 0
		humo.Color = ColorSequence.new(Color3.fromRGB(80, 70, 65))
		humo.Rate = 40
		humo.Lifetime = NumberRange.new(0.6, 1)
		humo.Speed = NumberRange.new(1, 3)
		humo.Size = NumberSequence.new(M.Tamano * 0.6, M.Tamano * 1.4)
		humo.Transparency = NumberSequence.new(0.4, 1)
		humo.Parent = roca
	end
	-- El círculo se va llenando desde el centro: cuando está lleno, cae.
	local relleno = adorno("Relleno", Enum.PartType.Cylinder, Vector3.new(0.18, 0.1, 0.1), M.ColorCirculo)
	relleno.Transparency = 0.35
	relleno.CFrame = circulo.CFrame + Vector3.new(0, 0.05, 0)
	local angulo = math.random() * 2 * math.pi
	table.insert(caidas, {
		aviso = aviso,
		caeEn = caeEn,
		centro = centro,
		roca = roca,
		relleno = relleno,
		sombra = aviso:FindFirstChild("Sombra") :: BasePart?,
		lado = Vector3.new(math.cos(angulo), 0, math.sin(angulo)) * 0.45,
	})
	local carpeta = Workspace.CurrentCamera
	roca.Parent = carpeta
	relleno.Parent = carpeta
end

local function actualizarCaidas()
	local ahora = Reloj.ahora()
	local i = 1
	while i <= #caidas do
		local c = caidas[i]
		local t = ahora - (c.caeEn - M.Aviso)
		if c.aviso.Parent == nil or t >= M.Aviso then
			-- Cayó (o se canceló): se borra lo de esta pantalla.
			c.roca:Destroy()
			c.relleno:Destroy()
			table.remove(caidas, i)
			continue
		end
		local avance = math.clamp(t / M.Aviso, 0, 1)
		local altura = ReglasMeteorito.altura(t, M.Aviso, M.AlturaCaida)
		c.roca.Position = c.centro + c.lado * altura + Vector3.new(0, altura + M.Tamano / 2, 0)
		local diametro = math.max(M.Radio * 2 * avance, 0.1)
		c.relleno.Size = Vector3.new(0.18, diametro, diametro)
		local sombra = c.sombra
		if sombra ~= nil then
			-- La sombra crece y se oscurece a medida que la roca baja.
			local tamano = M.Radio * 2 * (0.4 + 0.6 * avance)
			sombra.Size = Vector3.new(sombra.Size.X, tamano, tamano)
			sombra.Transparency = 0.85 - 0.5 * avance
		end
		i += 1
	end
end

local carpetaMeteorito = Workspace:WaitForChild("Meteorito", 30)
if carpetaMeteorito ~= nil then
	carpetaMeteorito.ChildAdded:Connect(function(hijo: Instance)
		if hijo.Name == "Aviso" then
			alAparecerAviso(hijo)
		end
	end)
end

-- Al caer: polvo y, si estás cerca, la cámara tiembla (más cuanto más cerca).
local function alCaer(centro: Vector3)
	if conParticulas() then
		local punto = adorno("PolvoMeteorito", Enum.PartType.Block, Vector3.one, Color3.new())
		punto.Transparency = 1
		punto.Position = centro + Vector3.new(0, 1, 0)
		local polvo = Instance.new("ParticleEmitter")
		polvo.Texture = TEXTURA_HUMO
		polvo.LightEmission = 0
		polvo.Rate = 0
		polvo.Color = ColorSequence.new(M.ColorCrater)
		polvo.Lifetime = NumberRange.new(1, 1.8)
		polvo.Speed = NumberRange.new(15, 30)
		polvo.SpreadAngle = Vector2.new(80, 80)
		polvo.EmissionDirection = Enum.NormalId.Top
		polvo.Acceleration = Vector3.new(0, -10, 0)
		polvo.Drag = 1.5
		polvo.Size = NumberSequence.new(3, 7)
		polvo.Transparency = NumberSequence.new(0.3, 1)
		polvo.Parent = punto
		punto.Parent = Workspace.CurrentCamera
		polvo:Emit(40)
		task.delay(2.5, function()
			punto:Destroy()
		end)
	end
	local camara = Workspace.CurrentCamera
	if camara ~= nil then
		local distancia = (camara.CFrame.Position - centro).Magnitude
		local cerca = math.clamp(1 - distancia / ConfiguracionImpacto.DistanciaSacudidaMeteorito, 0, 1)
		if cerca > 0 then
			SacudidaCamara.sacudir(ConfiguracionImpacto.SacudidaMeteorito * cerca)
		end
	end
end

AvisoEfecto.OnClientEvent:Connect(function(tipo: any, pieza: any, centro: any)
	if tipo ~= "Meteorito" then
		return
	end
	if typeof(centro) == "Vector3" then
		alCaer(centro)
	elseif typeof(pieza) == "Instance" and pieza:IsA("BasePart") then
		alCaer(pieza.Position)
	end
end)

-- ── Tramo final ──────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "AvisoTramoFinal"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Carrera
pantalla.IgnoreGuiInset = true
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local cartel = ElementosInterfaz.crearTexto("Cartel", "", 64, pantalla)
cartel.AnchorPoint = Vector2.new(0.5, 0.5)
-- Arriba del centro: no tapa la mulita ni la pista de adelante.
cartel.Position = UDim2.fromScale(0.5, 0.28)
cartel.Size = UDim2.fromOffset(700, 90)
cartel.TextColor3 = T.ColorTexto
cartel.Visible = false
local escala = Instance.new("UIScale")
escala.Parent = cartel

local turnoCartel = 0
local function mostrarCartel()
	turnoCartel += 1
	local miTurno = turnoCartel
	local vueltas = ConfiguracionCarrera.vueltasDe(ReplicatedStorage:WaitForChild("EstadoPartida"):GetAttribute("Pista"))
	cartel.Text = if vueltas > 1 then T.TextoUltimaVuelta else T.TextoRectaFinal
	cartel.TextTransparency = 0
	cartel.TextStrokeTransparency = 0
	cartel.Visible = true
	-- Entra creciendo con un rebote chico (con efectos reducidos, sin rebote).
	local reducidos = PreferenciasEfectos.reducidos()
	escala.Scale = if reducidos then 1 else 0.6
	if not reducidos then
		TweenService:Create(escala, TweenInfo.new(T.Entrada, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	task.delay(T.DuracionAviso - T.Salida, function()
		if miTurno ~= turnoCartel then
			return
		end
		local info = TweenInfo.new(T.Salida)
		TweenService:Create(cartel, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(T.Salida, function()
			if miTurno == turnoCartel then
				cartel.Visible = false
			end
		end)
	end)
end

local enTramoFinal = false
RunService.RenderStepped:Connect(function()
	actualizarCaidas()
	local final = jugador:GetAttribute("TramoFinal") == true
		and jugador:GetAttribute("Corriendo") == true
		and typeof(jugador:GetAttribute("TiempoFinal")) ~= "number"
	if final and not enTramoFinal then
		mostrarCartel()
	end
	enTramoFinal = final
end)
