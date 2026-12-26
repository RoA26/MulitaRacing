--!strict
-- SeguimientoCarrera
-- Sigue a cada corredor durante la carrera: qué checkpoints cruzó, en qué vuelta
-- va y cuándo terminó.
-- Regla anti-atajos: solo se revisa el SIGUIENTE checkpoint de cada corredor.
-- Si alguien corta camino y se saltea uno, los que vienen después no le cuentan
-- hasta que vuelva a buscar el que le falta. Así una vuelta solo vale si pasó
-- por todos, en orden.
--
-- Cómo se cuenta: "cruces" es cuántos checkpoints cruzó en orden desde la
-- largada. Con 8 checkpoints, 8 cruces = 1 vuelta, 16 = 2 vueltas, etc.
-- El checkpoint 1 es la línea de meta; al largar se está DETRÁS de ella, así que
-- el primero que hay que cruzar es el 2 (cruzar la línea al salir no cuenta).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

local SeguimientoCarrera = {}

-- La mayor velocidad posible sin trampa: la máxima con un galope perfecto.
-- Calculada (no escrita a mano) para que siga bien si cambian esos números.
local velocidadTope = ConfiguracionMulita.Manejo.VelocidadMaxima + ConfiguracionMulita.Galope.Perfecto.VelocidadExtra

export type Corredor = {
	jugador: Player,
	-- Su lugar en la parrilla (1 a 8).
	lugarSalida: number,
	-- Checkpoints cruzados en orden desde la largada.
	cruces: number,
	-- Última posición NUEVA que llegó del jugador (nil = recién teletransportado)
	-- y la hora en que llegó.
	posicionAnterior: Vector3?,
	tiempoAnterior: number,
	-- La pieza de la mulita en la revisión anterior. Si cambia, la mulita se
	-- recreó en otro lugar y hay que olvidar la posición anterior.
	mulitaAnterior: BasePart?,
	terminado: boolean,
	-- Segundos que tardó en terminar (nil si todavía no terminó).
	tiempoFinal: number?,
	-- Dónde reaparece si se cae o se atasca: su lugar de parrilla al principio,
	-- y después un poco más adelante de su último checkpoint.
	ultimoPunto: CFrame,
	-- Segundos seguidos que lleva casi quieto (para detectar si está atascado).
	tiempoQuieto: number,
}

-- Estado de la carrera actual. Solo hay una carrera a la vez.
local datos: ConstruirPista.DatosPista? = nil
local corredores: { Corredor } = {}
local inicioCarrera = 0

-- ── Cuentas ─────────────────────────────────────────────────────────────────

local function cantidadCheckpoints(): number
	return #ConfiguracionPista.Checkpoints
end

-- Vueltas completas de un corredor.
function SeguimientoCarrera.vueltasCompletas(corredor: Corredor): number
	return math.floor(corredor.cruces / cantidadCheckpoints())
end

-- Vuelta en la que va (1, 2, 3), sin pasarse del total.
function SeguimientoCarrera.vueltaActual(corredor: Corredor): number
	return math.min(SeguimientoCarrera.vueltasCompletas(corredor) + 1, ConfiguracionCarrera.Vueltas)
end

-- Número del próximo checkpoint que debe cruzar.
-- Con 8 checkpoints: 0 cruces → el 2, 6 cruces → el 8, 7 cruces → el 1 (meta),
-- 8 cruces → el 2 otra vez.
function SeguimientoCarrera.siguienteCheckpoint(corredor: Corredor): number
	return ((corredor.cruces + 1) % cantidadCheckpoints()) + 1
end

-- ¿Cruzó el checkpoint al moverse de "desde" a "hasta"?
-- Pasamos las dos posiciones al "punto de vista" del checkpoint
-- (PointToObjectSpace). Ahí, adelante es -Z: cruzar es pasar de Z positivo
-- (detrás) a Z negativo o cero (delante), y hacerlo por dentro del marco.
local function cruzo(checkpoint: CFrame, desde: Vector3, hasta: Vector3): boolean
	local a = checkpoint:PointToObjectSpace(desde)
	local b = checkpoint:PointToObjectSpace(hasta)
	if not (a.Z > 0 and b.Z <= 0) then
		return false
	end
	-- Punto exacto donde cruzó el plano del checkpoint.
	local fraccion = a.Z / (a.Z - b.Z)
	local cruce = a:Lerp(b, fraccion)
	local medioAncho = ConfiguracionPista.Ancho / 2 + ConfiguracionPista.MargenCheckpoint
	local dentroDelAncho = math.abs(cruce.X) <= medioAncho
	local dentroDelAlto = cruce.Y >= -ConfiguracionPista.MargenCheckpoint and cruce.Y <= ConfiguracionPista.AlturaCheckpoint
	return dentroDelAncho and dentroDelAlto
end

-- Punto de reaparición junto a un checkpoint: un poco más adelante, corrido
-- hacia un costado según el lugar de salida. Así dos corredores que caen a la
-- vez no aparecen uno dentro del otro.
local function puntoJuntoACheckpoint(checkpoint: CFrame, lugarSalida: number): CFrame
	local Reaparicion = ConfiguracionPista.Reaparicion
	local centro = (ConfiguracionPista.Parrilla.Lugares + 1) / 2
	local lateral = (lugarSalida - centro) * Reaparicion.SeparacionLateral
	-- En el espacio del checkpoint, -Z es "adelante".
	return checkpoint * CFrame.new(lateral, Reaparicion.AlturaAparicion, -Reaparicion.AdelantoCheckpoint)
end

-- ── Ciclo de la carrera ─────────────────────────────────────────────────────

-- Prepara una carrera nueva con estos participantes.
-- "participantes" dice el lugar de parrilla de cada jugador ({[Player]: número}).
-- Es un mapa y no una lista porque si alguien se fue durante la cuenta regresiva
-- hay un hueco, y cada uno debe conservar SU lugar (de ahí sale dónde reaparece).
function SeguimientoCarrera.empezar(
	datosPista: ConstruirPista.DatosPista,
	participantes: { [Player]: number? },
	inicio: number
)
	datos = datosPista
	inicioCarrera = inicio
	corredores = {}
	for jugador, lugar in participantes do
		if lugar == nil then
			continue
		end
		table.insert(corredores, {
			jugador = jugador,
			lugarSalida = lugar,
			cruces = 0,
			posicionAnterior = nil,
			tiempoAnterior = inicio,
			mulitaAnterior = nil,
			terminado = false,
			tiempoFinal = nil,
			ultimoPunto = datosPista.parrilla[lugar],
			tiempoQuieto = 0,
		})
	end
end

-- Revisa si un corredor está atascado y, si es así, lo hace reaparecer.
local function revisarAtascado(corredor: Corredor, mulita: BasePart, dt: number)
	local velocidad = mulita.AssemblyLinearVelocity
	local horizontal = Vector3.new(velocidad.X, 0, velocidad.Z).Magnitude
	if horizontal < ConfiguracionCarrera.UmbralAtascado then
		corredor.tiempoQuieto += dt
	else
		corredor.tiempoQuieto = 0
	end
	if corredor.tiempoQuieto > ConfiguracionCarrera.TiempoAtascado then
		corredor.tiempoQuieto = 0
		ServicioMulitas.reaparecer(corredor.jugador)
	end
end

-- Revisa a todos los corredores. Se llama en cada cuadro durante la carrera.
-- "ahora" es la hora del reloj compartido (GetServerTimeNow) y "dt" los
-- segundos desde la revisión anterior.
function SeguimientoCarrera.actualizar(ahora: number, dt: number)
	local d = datos
	if d == nil then
		return
	end

	for _, corredor in corredores do
		if corredor.terminado then
			continue
		end

		local mulita = ServicioMulitas.obtener(corredor.jugador)
		if mulita == nil or mulita.Anchored then
			-- Sin mulita o anclada (reapareciendo): olvidamos la posición anterior
			-- para que el salto del teletransporte no cuente como cruce.
			corredor.posicionAnterior = nil
			corredor.tiempoQuieto = 0
			continue
		end

		revisarAtascado(corredor, mulita, dt)

		-- Mulita nueva (se recreó en otro lugar): el salto desde la vieja no es un
		-- movimiento real.
		if mulita ~= corredor.mulitaAnterior then
			corredor.mulitaAnterior = mulita
			corredor.posicionAnterior = nil
		end

		local posicion = mulita.Position
		local anterior = corredor.posicionAnterior
		if anterior == nil then
			corredor.posicionAnterior = posicion
			corredor.tiempoAnterior = ahora
			continue
		end
		-- Sin posición nueva (con lag pueden pasar varios cuadros así): esperamos.
		-- No actualizamos la hora, para que el próximo salto se compare con todo
		-- el tiempo que pasó.
		if posicion == anterior then
			continue
		end
		local transcurrido = math.min(ahora - corredor.tiempoAnterior, ConfiguracionCarrera.TiempoMaximoAvance)
		corredor.posicionAnterior = posicion
		corredor.tiempoAnterior = ahora
		local avancePermitido = velocidadTope * ConfiguracionCarrera.MargenAvance * transcurrido
			+ ConfiguracionCarrera.AvanceFijo
		if (posicion - anterior).Magnitude > avancePermitido then
			-- Demasiado lejos para tan poco tiempo: teletransporte o trampa.
			continue
		end

		local indice = SeguimientoCarrera.siguienteCheckpoint(corredor)
		if cruzo(d.checkpoints[indice], anterior, posicion) then
			corredor.cruces += 1
			corredor.ultimoPunto = puntoJuntoACheckpoint(d.checkpoints[indice], corredor.lugarSalida)
			if corredor.cruces >= cantidadCheckpoints() * ConfiguracionCarrera.Vueltas then
				corredor.terminado = true
				corredor.tiempoFinal = ahora - inicioCarrera
			end
		end
	end
end

-- Devuelve los corredores ordenados del 1º al último.
-- Reglas, en orden de importancia:
--   1. Los que terminaron van primero, ordenados por su tiempo.
--   2. Después, quien cruzó más checkpoints (eso ya incluye las vueltas).
--   3. Si cruzaron los mismos, quien está más cerca del siguiente checkpoint.
function SeguimientoCarrera.ordenados(): { Corredor }
	local d = datos
	if d == nil then
		return {}
	end

	-- Calculamos cada distancia UNA vez, antes de ordenar. table.sort compara
	-- muchas veces cada par, y calcularla en cada comparación sería un desperdicio.
	local distancia: { [Corredor]: number } = {}
	for _, corredor in corredores do
		local mulita = ServicioMulitas.obtener(corredor.jugador)
		if mulita == nil then
			-- Sin mulita (reapareciendo): queda último entre los de su mismo avance.
			distancia[corredor] = math.huge
		else
			local destino = d.checkpoints[SeguimientoCarrera.siguienteCheckpoint(corredor)].Position
			distancia[corredor] = (destino - mulita.Position).Magnitude
		end
	end

	-- table.clone copia la lista, para no desordenar la original.
	local orden = table.clone(corredores)
	-- table.sort ordena usando una función que responde "¿a va antes que b?".
	table.sort(orden, function(a: Corredor, b: Corredor): boolean
		if a.terminado ~= b.terminado then
			return a.terminado
		end
		if a.terminado then
			return (a.tiempoFinal or 0) < (b.tiempoFinal or 0)
		end
		if a.cruces ~= b.cruces then
			return a.cruces > b.cruces
		end
		return distancia[a] < distancia[b]
	end)
	return orden
end

-- Saca a un corredor (por ejemplo, si se fue del juego).
function SeguimientoCarrera.quitar(jugador: Player)
	for indice, corredor in corredores do
		if corredor.jugador == jugador then
			table.remove(corredores, indice)
			return
		end
	end
end

function SeguimientoCarrera.obtener(jugador: Player): Corredor?
	for _, corredor in corredores do
		if corredor.jugador == jugador then
			return corredor
		end
	end
	return nil
end

function SeguimientoCarrera.lista(): { Corredor }
	return corredores
end

-- Borra la carrera terminada.
function SeguimientoCarrera.terminar()
	datos = nil
	corredores = {}
end

return SeguimientoCarrera
