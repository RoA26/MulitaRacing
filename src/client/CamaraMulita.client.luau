--!strict
-- CamaraMulita
-- Una cámara que sigue a la mulita de este jugador desde atrás y un poco arriba,
-- como en los juegos de carreras.
-- Va aparte del manejo para que cada script haga una sola cosa: si mañana
-- queremos otra cámara, no tocamos el manejo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local MiMulita = require(script.Parent.MiMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)

local Camara = ConfiguracionMulita.Camara

local mulita: BasePart? = nil
-- Cuando aparece una mulita nueva, la cámara salta directo a su lugar en vez de
-- "viajar" suavemente desde donde estaba (por ejemplo, desde donde te caíste).
local saltarAlLugar = true

MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
	saltarAlLugar = true
end)

local function actualizarCamara(dt: number)
	local m = mulita
	if m == nil or m.Parent == nil then
		return
	end

	local camara = Workspace.CurrentCamera
	-- Scriptable = "la cámara la manejo yo": Roblox deja de moverla por su cuenta.
	camara.CameraType = Enum.CameraType.Scriptable

	-- Dirección hacia donde mira la mulita, aplanada (sin subir ni bajar), para que
	-- la cámara no cabecee en cada rampa.
	local mirada = m.CFrame.LookVector
	local plana = Vector3.new(mirada.X, 0, mirada.Z)
	if plana.Magnitude < Camara.LargoMinimoMirada then
		plana = Vector3.new(0, 0, -1)
	else
		plana = plana.Unit
	end

	-- Lugar ideal de la cámara: detrás y arriba. Mira a un punto sobre la mulita.
	local posicion = m.Position - plana * Camara.Distancia + Vector3.new(0, Camara.Altura, 0)
	local puntoMirado = m.Position + Vector3.new(0, Camara.AlturaMirada, 0)
	-- CFrame.lookAt arma una posición que mira hacia otro punto.
	local objetivo = CFrame.lookAt(posicion, puntoMirado)

	-- Campo de visión: más abierto durante el turbo, y más todavía en el súper
	-- turbo (salvo con efectos reducidos).
	local enTurbo = Mulitas.turboActivo(m)
	local superHasta = m:GetAttribute("SuperTurboHasta")
	local enSuper = typeof(superHasta) == "number"
		and Reloj.ahora() < superHasta
		and not PreferenciasEfectos.reducidos()
	local campoObjetivo = if enSuper
		then Camara.CampoVisionSuperTurbo
		elseif enTurbo then Camara.CampoVisionTurbo
		else Camara.CampoVisionNormal

	-- Si la mulita se teletransportó (quedó muy lejos de la cámara), saltamos.
	local muyLejos = (camara.CFrame.Position - posicion).Magnitude > Camara.DistanciaSalto
	if saltarAlLugar or muyLejos then
		saltarAlLugar = false
		camara.CFrame = objetivo
		camara.FieldOfView = campoObjetivo
		return
	end

	-- Nos acercamos al lugar ideal de a poco: así la cámara se atrasa un pelín en
	-- las curvas y se nota el giro (y el derrape), en vez de estar clavada.
	local mezcla = 1 - math.exp(-Camara.Suavizado * dt)
	camara.CFrame = camara.CFrame:Lerp(objetivo, mezcla)
	camara.FieldOfView += (campoObjetivo - camara.FieldOfView) * mezcla
end

-- BindToRenderStep corre la función en cada cuadro con una prioridad: ponemos
-- la nuestra justo DESPUÉS de la cámara de Roblox, para que la nuestra mande.
RunService:BindToRenderStep("CamaraMulita", Enum.RenderPriority.Camera.Value + 1, actualizarCamara)
