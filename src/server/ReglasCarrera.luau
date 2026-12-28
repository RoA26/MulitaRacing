--!strict
-- ReglasCarrera
-- Las cuentas de la carrera: vueltas, qué checkpoint sigue, cuándo se terminó,
-- si un movimiento es creíble y quién va adelante.
-- Lógica pura (sin Roblox): las posiciones llegan como números X y Z, para poder
-- probarla con luau en pruebas/ReglasCarrera.prueba.luau.
--
-- Cómo se cuenta: "cruces" es cuántos checkpoints cruzó en orden desde la
-- largada. Con 8 checkpoints, 8 cruces = 1 vuelta, 16 = 2 vueltas, etc.
-- El checkpoint 1 es la línea de meta; al largar se está DETRÁS de ella, así que
-- el primero que hay que cruzar es el 2.

local ReglasCarrera = {}

-- Vueltas completas.
function ReglasCarrera.vueltasCompletas(cruces: number, checkpoints: number): number
	return math.floor(cruces / checkpoints)
end

-- Vuelta en la que va (1, 2, 3), sin pasarse del total.
function ReglasCarrera.vueltaActual(cruces: number, checkpoints: number, vueltas: number): number
	return math.min(ReglasCarrera.vueltasCompletas(cruces, checkpoints) + 1, vueltas)
end

-- Número del próximo checkpoint que debe cruzar.
-- Con 8 checkpoints: 0 cruces → el 2, 6 cruces → el 8, 7 cruces → el 1 (meta),
-- 8 cruces → el 2 otra vez.
function ReglasCarrera.siguienteCheckpoint(cruces: number, checkpoints: number): number
	return ((cruces + 1) % checkpoints) + 1
end

-- El checkpoint cruzado justo antes del siguiente (el último que pasó).
function ReglasCarrera.checkpointAnterior(cruces: number, checkpoints: number): number
	return (cruces % checkpoints) + 1
end

-- ¿Terminó la carrera con estos cruces?
function ReglasCarrera.termino(cruces: number, checkpoints: number, vueltas: number): boolean
	return cruces >= checkpoints * vueltas
end

-- ¿Está en el tramo final? La última vuelta; si la carrera es de una sola
-- vuelta, desde "fraccionUnaVuelta" de esa vuelta (por ejemplo, el último
-- tercio). Una vez terminada la carrera, también (no se apaga al cruzar).
function ReglasCarrera.tramoFinal(cruces: number, checkpoints: number, vueltas: number, fraccionUnaVuelta: number): boolean
	if vueltas > 1 then
		return cruces >= checkpoints * (vueltas - 1)
	end
	return cruces >= math.ceil(checkpoints * fraccionUnaVuelta)
end

-- Distancia máxima creíble entre dos posiciones separadas por "transcurrido"
-- segundos (ver ConfiguracionCarrera: MargenAvance, AvanceFijo, TiempoMaximoAvance).
export type ConfigAvance = {
	MargenAvance: number,
	AvanceFijo: number,
	TiempoMaximoAvance: number,
}
function ReglasCarrera.avancePermitido(transcurrido: number, velocidadTope: number, config: ConfigAvance): number
	local segundos = math.clamp(transcurrido, 0, config.TiempoMaximoAvance)
	return velocidadTope * config.MargenAvance * segundos + config.AvanceFijo
end

-- Cuánto avanzó desde el checkpoint anterior (A) hacia el siguiente (B), de 0
-- (en A) a 1 (en B). Proyecta la posición sobre la línea A→B: así, en una curva,
-- quien va por adentro y quien va por afuera a la misma altura del tramo quedan
-- parejos. (Antes se medía la distancia en línea recta a B, que en las curvas
-- podía ordenar mal.) Puede dar menos de 0 o más de 1 si se pasó de los extremos.
function ReglasCarrera.progresoEnTramo(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local largo2 = dx * dx + dz * dz
	if largo2 == 0 then
		return 0
	end
	return ((x - ax) * dx + (z - az) * dz) / largo2
end

-- Lo que hace falta saber de un corredor para ordenarlo.
export type Avance = {
	terminado: boolean,
	-- Segundos que tardó (solo si terminó).
	tiempoFinal: number?,
	cruces: number,
	-- Avance dentro del tramo actual (ver progresoEnTramo). Sin mulita: -math.huge.
	progreso: number,
}

-- ¿"a" va adelante de "b"? Reglas, en orden de importancia:
--   1. Los que terminaron van primero, ordenados por su tiempo.
--   2. Después, quien cruzó más checkpoints (eso ya incluye las vueltas).
--   3. Si cruzaron los mismos, quien avanzó más en el tramo.
function ReglasCarrera.vaAntes(a: Avance, b: Avance): boolean
	if a.terminado ~= b.terminado then
		return a.terminado
	end
	if a.terminado then
		return (a.tiempoFinal or 0) < (b.tiempoFinal or 0)
	end
	if a.cruces ~= b.cruces then
		return a.cruces > b.cruces
	end
	return a.progreso > b.progreso
end

-- Ordena del 1º al último. "avanceDe" da el Avance de cada elemento; se calcula
-- una sola vez por elemento, porque table.sort compara muchas veces cada par.
function ReglasCarrera.ordenar<T>(lista: { T }, avanceDe: (T) -> Avance): { T }
	local avances: { [T]: Avance } = {}
	for _, elemento in lista do
		avances[elemento] = avanceDe(elemento)
	end
	-- table.clone copia la lista, para no desordenar la original.
	local orden = table.clone(lista)
	table.sort(orden, function(a: T, b: T): boolean
		return ReglasCarrera.vaAntes(avances[a], avances[b])
	end)
	return orden
end

return ReglasCarrera
