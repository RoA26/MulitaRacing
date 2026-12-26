--!strict
-- ValidarVelocidad
-- Revisa en cada cuadro que ninguna mulita vaya más rápido de lo permitido.
-- Hace falta porque cada jugador calcula la física de su propia mulita (para que
-- responda sin retraso): un tramposo podría cambiar ese cálculo y volar.
--
-- Mira dos cosas, porque un tramposo puede engañar a cada una por separado:
--   1. La velocidad que DICE la pieza (AssemblyLinearVelocity). Si pasa del
--      doble del límite, es trampa al instante; si se pasa un poco del
--      límite, solo si dura un rato (TiempoTolerancia).
--   2. La distancia que REALMENTE recorrió en los últimos segundos
--      (VentanaMedicion). Un tramposo puede mover la mulita cambiando su posición
--      directamente, con la velocidad en 0, y el punto 1 no lo vería. Tampoco
--      sirve ir muy rápido y normal "a pulsos": aquí cuenta el promedio.
--
-- Castigo: la mulita vuelve a donde estaba al principio de la ventana (antes de
-- la trampa). Frenarla no alcanzaba: la distancia ganada quedaba ganada.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

local Manejo = ConfiguracionMulita.Manejo
local Validacion = ConfiguracionMulita.ValidacionVelocidad

local ValidarVelocidad = {}

-- Dónde estaba la mulita en un momento.
type Muestra = {
	tiempo: number,
	cframe: CFrame,
}

-- Lo que recordamos de cada jugador.
type Estado = {
	-- La pieza que estamos midiendo. Si cambia (la mulita se recreó), empezamos
	-- de cero: el salto de la vieja a la nueva no es un movimiento real.
	mulita: BasePart,
	-- Posiciones de los últimos VentanaMedicion segundos, de la más vieja a la
	-- más nueva.
	muestras: { Muestra },
	-- Segundos seguidos que la velocidad reportada lleva por encima del límite.
	tiempoExcedido: number,
}

local estados: { [Player]: Estado? } = {}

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

-- Solo la parte horizontal: caer rápido no es trampa.
local function horizontal(vector: Vector3): number
	return Vector3.new(vector.X, 0, vector.Z).Magnitude
end

-- Devuelve la mulita a la posición más vieja que recordamos.
local function castigar(jugador: Player, estado: Estado, motivo: string)
	-- warn escribe un aviso en la consola (Output) de Studio: útil para ver si la
	-- validación salta por error al probar.
	warn(string.format("%s: %s. Vuelve %.1f s atrás.", jugador.Name, motivo, os.clock() - estado.muestras[1].tiempo))
	local destino = estado.muestras[1].cframe
	-- Olvidamos las muestras: después del teletransporte se empieza a medir de nuevo.
	estados[jugador] = nil
	-- colocar la deja anclada un momento y con velocidad 0.
	ServicioMulitas.colocar(jugador, destino)
end

local function revisar(jugador: Player, dt: number)
	local mulita = ServicioMulitas.obtener(jugador)
	-- Anclada = quieta a propósito (cuenta regresiva o teletransporte).
	if mulita == nil or mulita.Anchored then
		estados[jugador] = nil
		return
	end

	-- Seguimos con lo que había, salvo que sea la primera vez o una mulita nueva.
	local anterior = estados[jugador]
	local estado: Estado = if anterior ~= nil and anterior.mulita == mulita
		then anterior
		else { mulita = mulita, muestras = {}, tiempoExcedido = 0 }
	estados[jugador] = estado

	-- Guardamos la posición de ahora y borramos las que ya no hacen falta: nos
	-- quedamos con justo una más vieja que la ventana (el punto de partida).
	local ahora = os.clock()
	table.insert(estado.muestras, { tiempo = ahora, cframe = mulita.CFrame })
	while #estado.muestras >= 2 and ahora - estado.muestras[2].tiempo >= Validacion.VentanaMedicion do
		table.remove(estado.muestras, 1)
	end

	local permitida = velocidadPermitida(mulita)

	-- 1. Velocidad reportada.
	local reportada = horizontal(mulita.AssemblyLinearVelocity)
	-- Muy por encima del límite: castigo inmediato. Un golpe así, aunque dure
	-- un instante y recorra poco, sirve para lanzar a otra mulita fuera de la
	-- pista. Ningún choque normal llega a esto.
	if reportada > permitida * Validacion.FactorExtremo then
		castigar(jugador, estado, string.format("golpe de velocidad de %.0f studs/s (máximo %.0f)", reportada, permitida))
		return
	end
	-- Algo por encima: tolerancia, porque un choque puede lanzarla un instante.
	if reportada > permitida then
		estado.tiempoExcedido += dt
	else
		estado.tiempoExcedido = math.max(estado.tiempoExcedido - dt, 0)
	end
	if estado.tiempoExcedido > Validacion.TiempoTolerancia then
		castigar(jugador, estado, string.format("velocidad de %.0f studs/s (máximo %.0f)", reportada, permitida))
		return
	end

	-- 2. Distancia real en la ventana. Solo cuando ya hay una ventana completa:
	-- con menos tiempo, un salto chico daría una velocidad enorme.
	-- Con lag, las posiciones llegan atrasadas y a saltos; medir en 2 segundos
	-- (y no en un cuadro) hace que eso casi no cambie el promedio.
	local primera = estado.muestras[1]
	local transcurrido = ahora - primera.tiempo
	if transcurrido >= Validacion.VentanaMedicion then
		local medida = horizontal(mulita.Position - primera.cframe.Position) / transcurrido
		if medida > permitida then
			castigar(jugador, estado, string.format("recorrió a %.0f studs/s (máximo %.0f)", medida, permitida))
		end
	end
end

local function alPasarCuadro(dt: number)
	for _, jugador in Players:GetPlayers() do
		revisar(jugador, dt)
	end
end

-- Arranca la validación. Se llama una sola vez, desde Principal.
function ValidarVelocidad.iniciar()
	RunService.Heartbeat:Connect(alPasarCuadro)
	Players.PlayerRemoving:Connect(function(jugador: Player)
		estados[jugador] = nil
	end)
end

return ValidarVelocidad
