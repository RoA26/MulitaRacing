--!strict
-- ValidarVelocidad
-- Revisa en cada cuadro que ninguna mulita vaya más rápido de lo permitido.
-- Hace falta porque cada jugador calcula la física de su propia mulita (para que
-- responda sin retraso): un tramposo podría cambiar ese cálculo y volar.
-- Si alguien se pasa del límite durante un rato, el servidor le quita el control,
-- lo frena y se lo devuelve un momento después.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

local Manejo = ConfiguracionMulita.Manejo
local Validacion = ConfiguracionMulita.ValidacionVelocidad

local ValidarVelocidad = {}

-- Segundos seguidos que cada jugador lleva por encima del límite.
local tiempoExcedido: { [Player]: number? } = {}

-- Velocidad máxima permitida AHORA para esta mulita (ya con margen).
-- El turbo lo decide el servidor (ControlGalope) y lo escribe en atributos;
-- aquí los leemos, así que el cliente no puede inventarse un turbo.
local function velocidadPermitida(mulita: BasePart): number
	local permitida = Manejo.VelocidadMaxima

	local turboHasta = mulita:GetAttribute("TurboHasta")
	local extra = mulita:GetAttribute("TurboVelocidadExtra")
	if typeof(turboHasta) == "number" and typeof(extra) == "number" then
		if Workspace:GetServerTimeNow() < turboHasta + Validacion.GraciaTrasTurbo then
			permitida += extra
		end
	end

	return permitida * Validacion.MargenProporcional + Validacion.MargenFijo
end

local function alPasarCuadro(dt: number)
	for _, jugador in Players:GetPlayers() do
		local mulita = ServicioMulitas.obtener(jugador)
		-- Anclada = quieta a propósito (cuenta regresiva o teletransporte).
		if mulita == nil or mulita.Anchored then
			tiempoExcedido[jugador] = nil
			continue
		end

		-- Solo la velocidad horizontal: caer rápido no es trampa.
		local velocidad = mulita.AssemblyLinearVelocity
		local horizontal = Vector3.new(velocidad.X, 0, velocidad.Z)

		local acumulado = tiempoExcedido[jugador] or 0
		if horizontal.Magnitude > velocidadPermitida(mulita) then
			acumulado += dt
		else
			-- Baja de a poco en vez de volver a 0: así no se puede esquivar el
			-- castigo yendo rápido y lento a saltitos.
			acumulado = math.max(acumulado - dt, 0)
		end

		if acumulado > Validacion.TiempoTolerancia then
			acumulado = 0
			-- warn escribe un aviso en la consola (Output) de Studio: útil para ver
			-- si la validación salta por error al probar.
			warn(string.format("%s iba demasiado rápido (%.0f studs/s): se lo frena", jugador.Name, horizontal.Magnitude))

			-- Primero quitamos el control (si no, su computadora deshace el freno)
			-- y después lo dejamos a la velocidad máxima normal, sin turbo.
			ServicioMulitas.quitarControl(jugador, Validacion.TiempoCastigo)
			local frenada = horizontal.Unit * Manejo.VelocidadMaxima
			mulita.AssemblyLinearVelocity = Vector3.new(frenada.X, velocidad.Y, frenada.Z)
		end
		tiempoExcedido[jugador] = acumulado
	end
end

-- Arranca la validación. Se llama una sola vez, desde Principal.
function ValidarVelocidad.iniciar()
	RunService.Heartbeat:Connect(alPasarCuadro)
	Players.PlayerRemoving:Connect(function(jugador: Player)
		tiempoExcedido[jugador] = nil
	end)
end

return ValidarVelocidad
