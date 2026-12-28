--!strict
-- ControlRebufo
-- Decide quién va en el rebufo de un rival (ver ConfiguracionEventos.Rebufo)
-- y lo escribe en la mulita: atributo RebufoHasta (hasta qué hora dura).
--   - ManejoArcade lo lee y deja ir un poco más rápido (también a las IA,
--     que usan el mismo manejo).
--   - Autorizaciones lo suma a lo permitido: la validación de velocidad no
--     castiga el impulso.
--   - La pantalla muestra "¡Rebufo!".
-- Lo decide el servidor con las posiciones que ve; el cliente no puede
-- pedirlo. Las cuentas están en ReglasRebufo (con pruebas).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionEventos = require(ReplicatedStorage.Compartido.ConfiguracionEventos)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Pilotos = require(script.Parent.Pilotos)
local ReglasRebufo = require(script.Parent.ReglasRebufo)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local R = ConfiguracionEventos.Rebufo
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")

local ControlRebufo = {}

local estados: { [Piloto]: ReglasRebufo.Estado? } = {}
local acumulado = 0

-- ¿Se puede ir en rebufo? En carrera, sin cámara lenta de un duelo, y con la
-- mulita suelta (no anclada ni recién golpeada).
local function enJuego(mulita: BasePart?, ahora: number): boolean
	if mulita == nil or mulita.Anchored or mulita:GetAttribute("EnDuelo") == true then
		return false
	end
	local sinControl = mulita:GetAttribute("SinControlHasta")
	return not (typeof(sinControl) == "number" and ahora < sinControl)
end

local function revisar(dt: number)
	local ahora = Reloj.ahora()
	local lento = EstadoPartida:GetAttribute("LentoHasta")
	local carrera = EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera
		and not (typeof(lento) == "number" and ahora < lento)
	-- Las mulitas en juego, con su posición y velocidad de este momento.
	local lista: { { piloto: Piloto, mulita: BasePart, p: Vector3, v: Vector3 } } = {}
	if carrera then
		for _, piloto in Pilotos.lista() do
			local mulita = ServicioMulitas.obtener(piloto)
			if mulita ~= nil and enJuego(mulita, ahora) then
				table.insert(lista, { piloto = piloto, mulita = mulita, p = mulita.Position, v = mulita.AssemblyLinearVelocity })
			end
		end
	end
	for _, a in lista do
		local detras = false
		for _, b in lista do
			-- (Con 8 corredores son 56 cuentas cada décima: nada.)
			if a ~= b and ReglasRebufo.detras(a.p.X, a.p.Z, a.v.X, a.v.Z, b.p.X, b.p.Z, b.v.X, b.v.Z, R) then
				detras = true
				break
			end
		end
		local estado = estados[a.piloto] or ReglasRebufo.nuevoEstado()
		estados[a.piloto] = estado
		local hasta = ReglasRebufo.paso(estado, detras, dt, ahora, R)
		-- Cada cambio de atributo viaja por internet: mientras sigue detrás, se
		-- renueva de a saltos (cuando le queda menos de media duración), no
		-- en cada décima.
		local actual = a.mulita:GetAttribute("RebufoHasta")
		local queda = if typeof(actual) == "number" then actual - ahora else 0
		if hasta > ahora and queda < R.Duracion / 2 then
			a.mulita:SetAttribute("RebufoHasta", hasta)
		end
	end
end

-- Al cambiar de fase nadie sigue en rebufo.
local function alCambiarFase()
	table.clear(estados)
	for _, piloto in Pilotos.lista() do
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita ~= nil then
			mulita:SetAttribute("RebufoHasta", nil)
		end
	end
end

function ControlRebufo.iniciar()
	if not R.Activado then
		return
	end
	RunService.Heartbeat:Connect(function(dt: number)
		acumulado += dt
		if acumulado >= R.Intervalo then
			revisar(acumulado)
			acumulado = 0
		end
	end)
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
	Pilotos.alQuitar(function(piloto: Piloto)
		estados[piloto] = nil
	end)
end

return ControlRebufo
