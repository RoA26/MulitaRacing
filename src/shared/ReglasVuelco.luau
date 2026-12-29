--!strict
-- ReglasVuelco
-- Las cuentas que evitan que una carromula dé la vuelta o quede parada de
-- trompa. Las usan ManejoArcade (jugadores e IA) y ServicioMulitas (la red de
-- seguridad). Solo números, sin nada de Roblox, para probarlas fuera del
-- juego (pruebas/ReglasVuelco.prueba.luau).
--
-- Qué pasaba antes: el rayo que busca el suelo aceptaba cualquier cosa que
-- tocara. En el borde de una rampa a veces toca, por un solo cuadro, la cara
-- del extremo de un bloque inclinado, casi parada. La mulita copiaba esa
-- inclinación como si fuera el suelo y, si justo despegaba, la conservaba
-- todo el vuelo (en el aire nadie le cambiaba la orientación). Caía de
-- trompa, y ya inclinada el rayo no alcanzaba el suelo: creía seguir en el
-- aire para siempre y quedaba trabada en velocidad 0.

local ReglasVuelco = {}

export type Config = {
	NormalMinimaSuelo: number,
	InclinacionMaximaAire: number,
	ArribaMinimo: number,
	TiempoVolcada: number,
}

-- ¿Lo que tocó el rayo sirve como suelo? "normalY" es cuánto apunta hacia
-- arriba la cara tocada (1 = piso plano, 0 = pared).
function ReglasVuelco.sueloValido(normalY: number, config: Config): boolean
	return normalY >= config.NormalMinimaSuelo
end

-- Cuánto cabecea en el aire (radianes; positivo = trompa arriba), según hacia
-- dónde va: subiendo levanta la trompa, cayendo la baja, nunca más que
-- InclinacionMaximaAire. Así parece que salta, pero nunca queda vertical.
function ReglasVuelco.inclinacionAire(velocidadY: number, velocidadHorizontal: number, config: Config): number
	local maximo = math.rad(config.InclinacionMaximaAire)
	-- Quieta en el aire (cae derecho) no hay hacia dónde cabecear: el tope.
	local angulo = math.atan2(velocidadY, math.max(velocidadHorizontal, 0.001))
	return math.clamp(angulo, -maximo, maximo)
end

-- La red de seguridad, un cuadro a la vez. "tiempo" es cuánto lleva volcada
-- hasta ahora; "arribaY" cuánto apunta su arriba hacia el cielo; "exenta" si
-- ahora no se cuenta (anclada, empujada por un poder, rodando en la salida).
-- Devuelve el tiempo nuevo y si hay que enderezarla ya.
function ReglasVuelco.contarVolcada(tiempo: number, arribaY: number, dt: number, exenta: boolean, config: Config): (number, boolean)
	if exenta or arribaY >= config.ArribaMinimo then
		return 0, false
	end
	local nuevo = tiempo + dt
	if nuevo > config.TiempoVolcada then
		return 0, true
	end
	return nuevo, false
end

return ReglasVuelco
