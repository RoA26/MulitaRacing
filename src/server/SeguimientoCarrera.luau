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
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

local SeguimientoCarrera = {}

export type Corredor = {
	jugador: Player,
	-- Su lugar en la parrilla (1 a 8).
	lugarSalida: number,
	-- Checkpoints cruzados en orden desde la largada.
	cruces: number,
	-- Dónde estaba en la revisión anterior (nil = recién teletransportado).
	posicionAnterior: Vector3?,
	terminado: boolean,
	-- Segundos que tardó en terminar (nil si todavía no terminó).
	tiempoFinal: number?,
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

-- ── Ciclo de la carrera ─────────────────────────────────────────────────────

-- Prepara una carrera nueva con estos participantes (en orden de parrilla).
function SeguimientoCarrera.empezar(datosPista: ConstruirPista.DatosPista, participantes: { Player }, inicio: number)
	datos = datosPista
	inicioCarrera = inicio
	corredores = {}
	for lugar, jugador in participantes do
		table.insert(corredores, {
			jugador = jugador,
			lugarSalida = lugar,
			cruces = 0,
			posicionAnterior = nil,
			terminado = false,
			tiempoFinal = nil,
		})
	end
end

-- Revisa a todos los corredores. Se llama en cada cuadro durante la carrera.
-- "ahora" es la hora del reloj compartido (GetServerTimeNow).
function SeguimientoCarrera.actualizar(ahora: number)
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
			continue
		end

		local posicion = mulita.Position
		local anterior = corredor.posicionAnterior
		corredor.posicionAnterior = posicion
		if anterior == nil or (posicion - anterior).Magnitude > ConfiguracionCarrera.MaximoAvancePorCuadro then
			continue
		end

		local indice = SeguimientoCarrera.siguienteCheckpoint(corredor)
		if cruzo(d.checkpoints[indice], anterior, posicion) then
			corredor.cruces += 1
			if corredor.cruces >= cantidadCheckpoints() * ConfiguracionCarrera.Vueltas then
				corredor.terminado = true
				corredor.tiempoFinal = ahora - inicioCarrera
			end
		end
	end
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
