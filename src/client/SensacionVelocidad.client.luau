--!strict
-- SensacionVelocidad
-- Que se sienta lo rápido que vas, en TU pantalla:
--   - líneas de viento finas que pasan junto a la cámara (más cuanto más
--     rápido; en el súper turbo, muchas más y de colores que corren despacio);
--   - polvo que levantan los cascos de tu mulita cuando toca el suelo.
-- El campo de visión lo abre CamaraMulita y los cascos suenan más fuerte en
-- SonidosCarrera, con las mismas cuentas (ReglasSensacion).
-- Respeta las opciones: con efectos reducidos o en calidad Baja no hay
-- partículas; en Media, la mitad. Nada brilla ni parpadea.
-- Todo vive en esta computadora: no cambia nada del juego.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ConfiguracionSensacion = require(ReplicatedStorage.Compartido.ConfiguracionSensacion)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local ReglasSensacion = require(ReplicatedStorage.Compartido.ReglasSensacion)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local MiMulita = require(script.Parent.MiMulita)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local S = ConfiguracionSensacion
-- Textura de humo que viene con Roblox: una mancha suave. Estirada, parece
-- una línea de viento; sin estirar, polvo.
local TEXTURA = "rbxasset://textures/particles/smoke_main.dds"

-- ── Líneas de viento ─────────────────────────────────────────────────────────
-- Nacen en una caja invisible delante de la cámara y vuelan hacia ella. Como
-- quedan quietas en el mundo mientras la cámara avanza, pasan zumbando.
local caja = Instance.new("Part")
caja.Name = "LineasViento"
caja.Size = Vector3.new(S.AnchoLineas, S.AltoLineas, 1)
caja.Transparency = 1
caja.Anchored = true
caja.CanCollide = false
caja.CanQuery = false
caja.CanTouch = false
caja.CastShadow = false

local lineas = Instance.new("ParticleEmitter")
lineas.Name = "Lineas"
lineas.Texture = TEXTURA
lineas.Rate = 0
lineas.LightEmission = 0 -- no brilla: sin destellos
lineas.Lifetime = NumberRange.new(S.VidaLineas, S.VidaLineas * 1.4)
-- Hacia la cámara (la cara de atrás de la caja mira a la cámara).
lineas.EmissionDirection = Enum.NormalId.Back
lineas.Speed = NumberRange.new(40, 60)
lineas.SpreadAngle = Vector2.new(4, 4)
-- Alineadas con su movimiento y estiradas a lo largo (Squash negativo =
-- más altas que anchas, y "alto" es la dirección en que se mueven).
lineas.Orientation = Enum.ParticleOrientation.VelocityParallel
lineas.Size = NumberSequence.new(S.GrosorLineas * S.LargoLineas)
lineas.Squash = NumberSequence.new(-2.5)
-- Entran y salen suave (nunca aparecen de golpe).
lineas.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, S.TransparenciaLineas),
	NumberSequenceKeypoint.new(1, 1),
})
lineas.Color = ColorSequence.new(S.ColorLineas)
lineas.Parent = caja

-- ── Polvo de los cascos ──────────────────────────────────────────────────────
local polvo: ParticleEmitter? = nil
local mulita: BasePart? = nil

MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
	local punto = Instance.new("Attachment")
	punto.Name = "PolvoCascos"
	-- Abajo y un poco atrás: donde pisan las patas de atrás.
	punto.Position = Vector3.new(0, -nueva.Size.Y / 2 + 0.2, nueva.Size.Z / 4)
	punto.Parent = nueva
	local emisor = Instance.new("ParticleEmitter")
	emisor.Name = "Polvo"
	emisor.Texture = TEXTURA
	emisor.Rate = 0
	emisor.LightEmission = 0
	emisor.Color = ColorSequence.new(S.ColorPolvo)
	emisor.Lifetime = NumberRange.new(0.5, 0.9)
	emisor.Speed = NumberRange.new(2, 5)
	emisor.SpreadAngle = Vector2.new(40, 40)
	emisor.EmissionDirection = Enum.NormalId.Top
	emisor.Acceleration = Vector3.new(0, 2, 0)
	emisor.Drag = 2
	emisor.Size = NumberSequence.new(0.8, 2.2)
	emisor.Transparency = NumberSequence.new(0.45, 1)
	emisor.Parent = punto
	polvo = emisor
end)

-- ¿Toca el suelo? Un rayo corto hacia abajo que no ve a las mulitas.
local rayo = RaycastParams.new()
rayo.FilterType = Enum.RaycastFilterType.Exclude
task.spawn(function()
	rayo.FilterDescendantsInstances = { Workspace:WaitForChild(Mulitas.NombreCarpeta) }
end)

RunService.RenderStepped:Connect(function()
	local camara = Workspace.CurrentCamera
	if camara == nil then
		return
	end
	if caja.Parent ~= camara then
		caja.Parent = camara
	end
	caja.CFrame = camara.CFrame * CFrame.new(0, 0, -S.DistanciaLineas)

	local m = mulita
	local intensidad, superTurbo, enSuelo = 0, false, false
	if m ~= nil and m.Parent ~= nil and not m.Anchored then
		local v = m.AssemblyLinearVelocity
		intensidad = ReglasSensacion.intensidad(Vector3.new(v.X, 0, v.Z).Magnitude, ConfiguracionMulita.Manejo.VelocidadMaxima, S)
		superTurbo = Mulitas.efectoActivo(m, "SuperTurboHasta")
		enSuelo = Workspace:Raycast(m.Position, Vector3.new(0, -(m.Size.Y / 2 + 1.5), 0), rayo) ~= nil
	end
	local calidad = CalidadGrafica.nombre()
	local reducidos = PreferenciasEfectos.reducidos()
	lineas.Rate = ReglasSensacion.cantidad(S.Lineas, S.LineasSuperTurbo, intensidad, superTurbo, calidad, reducidos, S)
	if superTurbo then
		-- Cada línea nace del color del momento: forman un arcoíris que corre
		-- despacio (una vuelta cada PeriodoColor segundos).
		lineas.Color = ColorSequence.new(Color3.fromHSV((Reloj.ahora() / S.PeriodoColor) % 1, S.SaturacionSuperTurbo, 1))
	else
		lineas.Color = ColorSequence.new(S.ColorLineas)
	end
	local p = polvo
	if p ~= nil then
		p.Rate = if enSuelo then ReglasSensacion.cantidad(S.Polvo, S.PolvoSuperTurbo, intensidad, superTurbo, calidad, reducidos, S) else 0
	end
end)
