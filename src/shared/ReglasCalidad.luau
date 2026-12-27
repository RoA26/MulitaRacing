--!strict
-- ReglasCalidad
-- Las cuentas de la calidad gráfica automática: con los cuadros por segundo
-- de cada momento, decide si hay que bajar o subir un nivel.
--   - Baja un nivel si va lento (debajo de BajarDebajoDe) durante
--     SegundosParaBajar seguidos.
--   - Sube un nivel si va sobrado (arriba de SubirArribaDe) durante
--     SegundosParaSubir seguidos (más tiempo: así no salta de un nivel a otro).
-- Sin Roblox: se puede probar fuera del juego (por eso la configuración llega
-- como argumento).

local ReglasCalidad = {}

export type Config = {
	BajarDebajoDe: number,
	SegundosParaBajar: number,
	SubirArribaDe: number,
	SegundosParaSubir: number,
}

export type Estado = {
	-- Posición en el orden (1 = el mejor nivel).
	indice: number,
	lento: number,
	sobrado: number,
}

function ReglasCalidad.nuevo(indice: number): Estado
	return { indice = indice, lento = 0, sobrado = 0 }
end

-- Avanza "dt" segundos en los que el juego fue a "fps" cuadros por segundo.
-- "cantidad" es cuántos niveles hay. Devuelve true si cambió de nivel.
function ReglasCalidad.paso(estado: Estado, fps: number, dt: number, cantidad: number, C: Config): boolean
	if fps < C.BajarDebajoDe then
		estado.lento += dt
		estado.sobrado = 0
	elseif fps > C.SubirArribaDe then
		estado.sobrado += dt
		estado.lento = 0
	else
		-- En el medio: va bien, no se cambia nada.
		estado.lento = 0
		estado.sobrado = 0
	end
	if estado.lento >= C.SegundosParaBajar and estado.indice < cantidad then
		estado.indice += 1
		estado.lento = 0
		return true
	end
	if estado.sobrado >= C.SegundosParaSubir and estado.indice > 1 then
		estado.indice -= 1
		estado.sobrado = 0
		return true
	end
	return false
end

return ReglasCalidad
