--!strict
-- CamaraMulita
-- Una cámara que sigue a la mulita de este jugador desde atrás y un poco arriba,
-- como en los juegos de carreras.
-- Va aparte del manejo para que cada script haga una sola cosa: si mañana
-- queremos otra cámara, no tocamos el manejo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local MiMulita = require(script.Parent.MiMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local SacudidaCamara = require(script.Parent.SacudidaCamara)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local jugador = Players.LocalPlayer

local Camara = ConfiguracionMulita.Camara

local mulita: BasePart? = nil
-- Cuando aparece una mulita nueva, la cámara salta directo a su lugar en vez de
-- "viajar" suavemente desde donde estaba (por ejemplo, desde donde te caíste).
local saltarAlLugar = true
-- La última dirección "plana" que tuvo la mulita (ver abajo).
local ultimaPlana = Vector3.new(0, 0, -1)
-- Dónde estaría la cámara sin paredes, ya suavizada. Se guarda aparte de la
-- cámara de verdad: si suavizáramos desde la cámara corregida por una pared,
-- al salir de la curva tardaría en volver a su lugar.
local camaraSuave: CFrame? = nil
-- Cuánto vaivén del súper turbo hay ahora: 0 = nada, 1 = entero. Sube y baja
-- de a poco (TransicionVaiven), para que la cámara nunca se tuerza de golpe.
local vaiven = 0

-- El rayo que busca paredes detrás de la mulita. Ignora a todas las mulitas
-- (la propia y las demás: una mulita que pasa no es una pared) y lo que no
-- choca (efectos, cajas de poder, checkpoints invisibles).
local parametrosPared = RaycastParams.new()
parametrosPared.FilterType = Enum.RaycastFilterType.Exclude
parametrosPared.RespectCanCollide = true
task.spawn(function()
	parametrosPared.FilterDescendantsInstances = { Workspace:WaitForChild(Mulitas.NombreCarpeta) }
end)

MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
	saltarAlLugar = true
end)

-- La mulita que sigue la cámara. Normalmente la tuya; pero si hay una
-- carrera y no corrés en ella (llegaste tarde o no había lugar), la que va
-- primera: así mirás la carrera mientras esperás la siguiente.
local siguiendo: BasePart? = nil
local function mulitaSeguida(): BasePart?
	local fase = EstadoPartida:GetAttribute("Fase")
	local hayCarrera = fase == Nombres.Fases.CuentaRegresiva or fase == Nombres.Fases.Carrera
	if hayCarrera and jugador:GetAttribute("Corriendo") ~= true then
		local primero = EstadoPartida:GetAttribute("Primero")
		local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
		local otra = if typeof(primero) == "string" and carpeta ~= nil then carpeta:FindFirstChild(primero) else nil
		if otra ~= nil and otra:IsA("BasePart") then
			return otra
		end
	end
	return mulita
end

local function actualizarCamara(dt: number)
	local m = mulitaSeguida()
	if m == nil or m.Parent == nil then
		return
	end
	-- Si cambia la mulita seguida (otra pasó a ir primera, o empezó a correr
	-- la tuya), la cámara salta en vez de cruzar la pista volando.
	if m ~= siguiendo then
		siguiendo = m
		saltarAlLugar = true
	end

	local camara = Workspace.CurrentCamera
	-- Scriptable = "la cámara la manejo yo": Roblox deja de moverla por su cuenta.
	camara.CameraType = Enum.CameraType.Scriptable

	-- Dirección hacia donde mira la mulita, aplanada (sin subir ni bajar), para que
	-- la cámara no cabecee en cada rampa.
	local mirada = m.CFrame.LookVector
	local plana = Vector3.new(mirada.X, 0, mirada.Z)
	if plana.Magnitude < Camara.LargoMinimoMirada then
		-- Apunta casi recto arriba o abajo (por ejemplo, tras un golpe): seguimos
		-- con la última dirección buena en vez de girar la cámara de golpe.
		plana = ultimaPlana
	else
		plana = plana.Unit
		ultimaPlana = plana
	end

	-- Lugar ideal de la cámara: detrás y arriba. Mira a un punto sobre la mulita.
	-- En la cuenta regresiva, más cerca: en la parrilla el carromula de
	-- atrás está a una fila (16 studs) y taparía la vista. Al largar, la
	-- cámara se aleja suave hasta su distancia normal.
	local cuenta = EstadoPartida:GetAttribute("Fase") == Nombres.Fases.CuentaRegresiva
	local distancia = if cuenta then Camara.DistanciaCuenta else Camara.Distancia
	local posicion = m.Position - plana * distancia + Vector3.new(0, Camara.Altura, 0)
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

	-- El vaivén del súper turbo: una onda lenta (seno) que inclina la cámara
	-- de un lado al otro y abre y cierra un poco el campo de visión.
	local pasoVaiven = dt / Camara.TransicionVaiven
	vaiven = if enSuper then math.min(vaiven + pasoVaiven, 1) else math.max(vaiven - pasoVaiven, 0)
	local onda = math.sin(Reloj.ahora() * 2 * math.pi / Camara.PeriodoVaiven)
	local inclinacion = math.rad(Camara.InclinacionSuperTurbo) * onda * vaiven
	-- La respiración va con la onda corrida un cuarto de vuelta (coseno): así
	-- se abre cuando la cámara pasa por el medio, como un columpio.
	campoObjetivo += Camara.RespiracionSuperTurbo * math.cos(Reloj.ahora() * 2 * math.pi / Camara.PeriodoVaiven) * vaiven

	-- Si la mulita se teletransportó (quedó muy lejos de la cámara), saltamos.
	local anterior = camaraSuave
	local muyLejos = anterior == nil or (anterior.Position - posicion).Magnitude > Camara.DistanciaSalto
	local suave: CFrame
	if saltarAlLugar or muyLejos or anterior == nil then
		saltarAlLugar = false
		suave = objetivo
		camara.FieldOfView = campoObjetivo
	else
		-- Nos acercamos al lugar ideal de a poco: así la cámara se atrasa un
		-- pelín en las curvas y se nota el giro (y el derrape), en vez de estar
		-- clavada.
		local mezcla = 1 - math.exp(-Camara.Suavizado * dt)
		suave = anterior:Lerp(objetivo, mezcla)
		local mezclaCampo = 1 - math.exp(-Camara.SuavizadoCampoVision * dt)
		camara.FieldOfView += (campoObjetivo - camara.FieldOfView) * mezclaCampo
	end
	camaraSuave = suave

	-- ¿Hay una pared entre la mulita y la cámara? Entonces la cámara se pone
	-- delante de la pared, para no ver desde adentro del muro. Se revisa al
	-- final, sobre la posición ya suavizada, así nunca atraviesa un muro.
	local haciaCamara = suave.Position - puntoMirado
	local pared = Workspace:Raycast(puntoMirado, haciaCamara, parametrosPared)
	-- Temblor de un golpe o un choque (0 si no hay, o con efectos reducidos).
	local temblor = SacudidaCamara.desplazamiento()
	if pared ~= nil then
		local libre = math.max((pared.Position - puntoMirado).Magnitude - Camara.MargenPared, 0)
		camara.CFrame = (suave + (haciaCamara.Unit * libre - haciaCamara) + temblor) * CFrame.Angles(0, 0, inclinacion)
	else
		camara.CFrame = (suave + temblor) * CFrame.Angles(0, 0, inclinacion)
	end
end

-- BindToRenderStep corre la función en cada cuadro con una prioridad: ponemos
-- la nuestra justo DESPUÉS de la cámara de Roblox, para que la nuestra mande.
RunService:BindToRenderStep("CamaraMulita", Enum.RenderPriority.Camera.Value + 1, actualizarCamara)
