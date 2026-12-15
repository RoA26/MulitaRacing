--!strict
-- ControlGalope
-- Lleva la estamina de cada jugador y decide si su galope sale perfecto, débil
-- o perdido.
-- Todo esto lo decide el servidor: si el cliente pudiera decir "tengo estamina"
-- o "me salió perfecto", un tramposo tendría turbo perfecto infinito.
--
-- Cómo funciona:
--   1. El cliente aprieta la barra espaciadora → envía IniciarGalope.
--      El servidor comprueba estamina y espera, cobra la estamina y anota la hora.
--   2. El cliente aprieta otra vez → envía ConfirmarGalope.
--      El servidor mide CUÁNTO tiempo pasó entre los dos mensajes (no le pregunta
--      al cliente) y elige el turbo.
--   3. El servidor escribe el turbo como atributos de la mulita; el cliente los
--      lee para ir más rápido y para dibujar la barra.
--
-- Es un módulo (no un script suelto) para que la partida pueda llamar a
-- reiniciarEstamina antes de cada largada. Lo arranca Principal con iniciar().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)

local Estamina = ConfiguracionMulita.Estamina
local Galope = ConfiguracionMulita.Galope

local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local IniciarGalope = Remotos:WaitForChild("IniciarGalope") :: RemoteEvent
local ConfirmarGalope = Remotos:WaitForChild("ConfirmarGalope") :: RemoteEvent
local ResultadoGalope = Remotos:WaitForChild("ResultadoGalope") :: RemoteEvent

-- Todo lo que el servidor recuerda del galope de un jugador.
type EstadoGalope = {
	estamina: number,
	-- Hora en que se abrió el anillo, o nil si no hay anillo abierto.
	inicioAnillo: number?,
	-- Hora en que termina el turbo actual (en el pasado si no hay turbo).
	turboTerminaEn: number,
	-- Velocidad extra del último turbo.
	velocidadExtra: number,
	-- Antes de esta hora no se puede empezar otro galope.
	esperaHasta: number,
}

local estados: { [Player]: EstadoGalope? } = {}

local ControlGalope = {}

-- Usamos el reloj compartido del servidor (GetServerTimeNow) y no uno propio,
-- porque los clientes pueden leer exactamente el mismo reloj. Así, cuando el
-- servidor dice "el turbo dura hasta las 1234,5", el cliente lo entiende igual.
local function ahora(): number
	return Workspace:GetServerTimeNow()
end

-- Cambia un atributo solo si el valor es distinto.
-- Cada cambio de atributo viaja por internet a todos los jugadores; si los
-- escribiéramos iguales 60 veces por segundo, gastaríamos red para nada.
local function ponerAtributo(objeto: Instance, nombre: string, valor: number)
	if objeto:GetAttribute(nombre) ~= valor then
		objeto:SetAttribute(nombre, valor)
	end
end

-- ── Paso 1: empezar el galope ───────────────────────────────────────────────
local function alIniciarGalope(jugador: Player)
	local estado = estados[jugador]
	if estado == nil then
		return
	end

	local t = ahora()
	-- Cada condición es una regla del juego. Si alguna falla, rechazamos el pedido.
	local mulita = Mulitas.buscar(jugador)
	-- Anclada = congelada (por ejemplo, en la cuenta regresiva): no se galopa.
	local tieneMulita = mulita ~= nil and not mulita.Anchored
	local anilloCerrado = estado.inicioAnillo == nil
	local sinTurbo = t >= estado.turboTerminaEn
	local yaEspero = t >= estado.esperaHasta
	local alcanzaEstamina = estado.estamina >= Estamina.CostoGalope

	if not (tieneMulita and anilloCerrado and sinTurbo and yaEspero and alcanzaEstamina) then
		-- Avisamos al cliente para que borre el anillo que ya empezó a dibujar.
		ResultadoGalope:FireClient(jugador, "Rechazado")
		return
	end

	-- Se cobra al empezar (ver ConfiguracionMulita: así no se puede cancelar gratis).
	estado.estamina -= Estamina.CostoGalope
	estado.inicioAnillo = t
end

-- ── Paso 2: confirmar el galope ─────────────────────────────────────────────
local function alConfirmarGalope(jugador: Player)
	local estado = estados[jugador]
	if estado == nil then
		return
	end
	local inicio = estado.inicioAnillo
	if inicio == nil then
		-- No había anillo abierto: el pedido no tiene sentido, lo ignoramos.
		return
	end

	local t = ahora()
	estado.inicioAnillo = nil

	-- Demasiado pronto: fue un doble toque, no un intento de acertar el anillo.
	if t - inicio < Galope.TiempoMinimoConfirmacion then
		estado.esperaHasta = t + Galope.EsperaEntreGalopes
		ResultadoGalope:FireClient(jugador, "Perdido")
		return
	end

	-- desvio: cuánto se adelantó (negativo) o se atrasó (positivo) respecto del
	-- momento en que el anillo se cierra.
	local desvio = (t - inicio) - Galope.DuracionAnillo

	local turbo
	local resultado: string
	if math.abs(desvio) <= Galope.VentanaPerfecta then
		turbo = Galope.Perfecto
		resultado = "Perfecto"
	elseif desvio <= Galope.TiempoMaximoAtraso then
		-- Algo adelantado (pero después del tiempo mínimo) o un poco atrasado:
		-- turbo débil.
		turbo = Galope.Debil
		resultado = "Debil"
	else
		-- Demasiado tarde. Normalmente el bucle de abajo ya lo habría dado por
		-- perdido, pero el mensaje pudo llegar justo entre dos vueltas del bucle.
		estado.esperaHasta = t + Galope.EsperaEntreGalopes
		ResultadoGalope:FireClient(jugador, "Perdido")
		return
	end

	estado.turboTerminaEn = t + turbo.Duracion
	estado.velocidadExtra = turbo.VelocidadExtra
	-- La espera se cuenta desde que TERMINA el turbo, para no poder encadenarlos.
	estado.esperaHasta = estado.turboTerminaEn + Galope.EsperaEntreGalopes
	ResultadoGalope:FireClient(jugador, resultado)
end

-- ── Cada cuadro: recargar, vencer anillos y publicar atributos ──────────────
-- Heartbeat se dispara unas 60 veces por segundo. "dt" son los segundos que
-- pasaron desde la vez anterior: multiplicar por dt hace que la recarga sea igual
-- aunque el servidor vaya más lento o más rápido.
local function alPasarCuadro(dt: number)
	local t = ahora()
	for jugador, estado in estados do
		if estado == nil then
			continue
		end

		-- Si el anillo lleva abierto demasiado tiempo, el galope se pierde.
		local inicio = estado.inicioAnillo
		if inicio ~= nil and t > inicio + Galope.DuracionAnillo + Galope.TiempoMaximoAtraso then
			estado.inicioAnillo = nil
			estado.esperaHasta = t + Galope.EsperaEntreGalopes
			ResultadoGalope:FireClient(jugador, "Perdido")
		end

		-- No se recarga mientras galopa: si no, el turbo saldría casi gratis.
		local galopando = estado.inicioAnillo ~= nil or t < estado.turboTerminaEn
		if not galopando then
			estado.estamina = math.min(estado.estamina + Estamina.RecargaPorSegundo * dt, Estamina.Maxima)
		end

		-- Publicamos el estado en la mulita para que el cliente lo vea.
		-- La estamina va redondeada hacia abajo: alcanza para la barra y cambia
		-- muchas menos veces (menos mensajes por internet).
		local mulita = Mulitas.buscar(jugador)
		if mulita ~= nil then
			ponerAtributo(mulita, "Estamina", math.floor(estado.estamina))
			ponerAtributo(mulita, "EsperaHasta", estado.esperaHasta)
			ponerAtributo(mulita, "TurboHasta", estado.turboTerminaEn)
			ponerAtributo(mulita, "TurboVelocidadExtra", estado.velocidadExtra)
		end
	end
end

-- ── Jugadores que entran y salen ────────────────────────────────────────────
local function alEntrarJugador(jugador: Player)
	-- Empieza con la barra llena para poder galopar en la largada.
	estados[jugador] = {
		estamina = Estamina.Maxima,
		inicioAnillo = nil,
		turboTerminaEn = 0,
		velocidadExtra = 0,
		esperaHasta = 0,
	}
end

local function alSalirJugador(jugador: Player)
	estados[jugador] = nil
end

-- Llena la estamina y borra galopes a medias. La partida lo usa antes de cada
-- largada para que todos salgan en igualdad de condiciones.
function ControlGalope.reiniciarEstamina(jugador: Player)
	local estado = estados[jugador]
	if estado == nil then
		return
	end
	estado.estamina = Estamina.Maxima
	estado.inicioAnillo = nil
	estado.turboTerminaEn = 0
	estado.esperaHasta = 0
end

-- Arranca el control del galope. Se llama una sola vez, desde Principal.
function ControlGalope.iniciar()
	IniciarGalope.OnServerEvent:Connect(alIniciarGalope)
	ConfirmarGalope.OnServerEvent:Connect(alConfirmarGalope)
	RunService.Heartbeat:Connect(alPasarCuadro)
	Players.PlayerAdded:Connect(alEntrarJugador)
	Players.PlayerRemoving:Connect(alSalirJugador)

	for _, jugador in Players:GetPlayers() do
		alEntrarJugador(jugador)
	end
end

return ControlGalope
