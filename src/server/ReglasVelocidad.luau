--!strict
-- ReglasVelocidad
-- Las cuentas de la validación de velocidad, puras (sin Roblox), para probarlas
-- en pruebas/ReglasVelocidad.prueba.luau. Las usan ValidarVelocidad (castigo)
-- y SeguimientoCarrera (avance creíble).
--
-- Autorizaciones: cuando el SERVIDOR mueve una mulita más rápido de lo normal
-- (un poder que la empuja o la lanza, un golpe), anota una autorización: "esta
-- mulita puede ir X studs/s más rápido durante Y segundos". Así la validación
-- acepta ese movimiento legítimo. El cliente no puede crear autorizaciones:
-- solo el servidor las anota, y cada una tiene un límite y una duración máxima.

local ReglasVelocidad = {}

-- Los números que usa (ConfiguracionMulita.ValidacionVelocidad).
export type Config = {
	MargenProporcional: number,
	MargenFijo: number,
	GraciaTrasTurbo: number,
	GraciaTrasAutorizacion: number,
	GraciaTrasEmpuje: number,
	MargenTeletransporte: number,
	FrenadoMinimo: number,
	TiempoTolerancia: number,
	FactorExtremo: number,
	TiempoExtremo: number,
	VentanaMedicion: number,
	RapidezDatoViejo: number,
	ExtraMaximoAutorizado: number,
	DuracionMaximaAutorizacion: number,
}

export type Autorizacion = {
	extra: number,
	hasta: number,
	-- true si es la de "empujada por una IA" (ver anotarEmpuje): hay una sola
	-- por mulita, que se renueva en vez de sumarse.
	empuje: boolean?,
}

-- Una posición en un momento. "dato" es lo que el que llama quiera guardar
-- junto (ValidarVelocidad guarda el CFrame para poder devolver la mulita ahí).
export type Muestra<T> = {
	tiempo: number,
	x: number,
	z: number,
	-- La velocidad horizontal que reportaba la pieza en ese momento.
	rapidez: number,
	dato: T,
}

export type Estado<T> = {
	-- Posiciones de los últimos VentanaMedicion segundos, de la más vieja a la
	-- más nueva.
	muestras: { Muestra<T> },
	-- Segundos seguidos que la velocidad reportada lleva por encima del límite.
	tiempoExcedido: number,
	-- Segundos seguidos que lleva por encima del límite extremo.
	tiempoExtremo: number,
}

function ReglasVelocidad.nuevoEstado<T>(): Estado<T>
	return { muestras = {}, tiempoExcedido = 0, tiempoExtremo = 0 }
end

-- Anota una autorización, recortada a los máximos de la configuración (así un
-- error de programación en un poder no abre la puerta a velocidades absurdas).
function ReglasVelocidad.autorizar(lista: { Autorizacion }, extra: number, duracion: number, ahora: number, cfg: Config)
	local extraRecortado = math.clamp(extra, 0, cfg.ExtraMaximoAutorizado)
	local duracionRecortada = math.clamp(duracion, 0, cfg.DuracionMaximaAutorizacion)
	table.insert(lista, { extra = extraRecortado, hasta = ahora + duracionRecortada })
end

-- Empujada por una IA. La IA fija su propia velocidad en cada cuadro, así que
-- si choca de atrás arrastra a la otra mulita a su velocidad (visto en Studio:
-- de 45 a 75 con una IA en turbo). Si eso pasa justo antes de una cresta, la
-- mulita vuela sin poder frenar y la validación castigaba a la víctima del
-- choque. El que llama la anota en cada cuadro que siguen pegadas, pero aquí se
-- renueva UNA sola autorización en vez de agregar una por cuadro: sumadas, a 60
-- cuadros por segundo, permitirían cualquier velocidad.
function ReglasVelocidad.anotarEmpuje(lista: { Autorizacion }, extra: number, duracion: number, ahora: number, cfg: Config)
	local extraRecortado = math.clamp(extra, 0, cfg.ExtraMaximoAutorizado)
	local hasta = ahora + math.clamp(duracion, 0, cfg.DuracionMaximaAutorizacion)
	for _, autorizacion in lista do
		if autorizacion.empuje then
			-- Lo que sigue valiendo de la vieja (puede venir bajando) o la nueva,
			-- lo que sea más: nunca se suman.
			local vigente = ReglasVelocidad.extraVigente(autorizacion.extra, autorizacion.hasta, cfg.GraciaTrasEmpuje, ahora, cfg)
			autorizacion.extra = math.max(vigente, extraRecortado)
			autorizacion.hasta = math.max(autorizacion.hasta, hasta)
			return
		end
	end
	if extraRecortado > 0 then
		table.insert(lista, { extra = extraRecortado, hasta = hasta, empuje = true })
	end
end

-- Cuánto de un extra (turbo o autorización) sigue contando "ahora".
-- Hasta "hasta" + gracia cuenta entero: la gracia cubre que la medición promedia
-- los últimos segundos. Después baja de a poco, al ritmo más lento al que una
-- mulita puede frenar (FrenadoMinimo): un súper turbo enorme tarda más en
-- "deshacerse" que uno chico, y una gracia fija castigaba al que frenaba bien.
function ReglasVelocidad.extraVigente(extra: number, hasta: number, gracia: number, ahora: number, cfg: Config): number
	local pasado = ahora - (hasta + gracia)
	if pasado <= 0 then
		return extra
	end
	return math.max(extra - cfg.FrenadoMinimo * pasado, 0)
end

-- Velocidad extra autorizada ahora: la SUMA de las vigentes (dos golpes casi
-- juntos pueden sumar sus empujones). Borra las que ya no cuentan.
function ReglasVelocidad.extraAutorizado(lista: { Autorizacion }, ahora: number, cfg: Config): number
	local total = 0
	for i = #lista, 1, -1 do
		-- El empuje de una IA tiene una gracia más corta: la velocidad que deja
		-- un choque no tiene por qué durar, y así un tramposo no puede usar un
		-- toque para ir más rápido varios segundos.
		local gracia = if lista[i].empuje then cfg.GraciaTrasEmpuje else cfg.GraciaTrasAutorizacion
		local vigente = ReglasVelocidad.extraVigente(lista[i].extra, lista[i].hasta, gracia, ahora, cfg)
		if vigente <= 0 then
			table.remove(lista, i)
		else
			total += vigente
		end
	end
	return total
end

-- La mayor velocidad legítima ahora, sin margen: la máxima normal, más el turbo
-- (que el servidor escribe en la mulita), más las autorizaciones.
function ReglasVelocidad.velocidadSinMargen(
	maxima: number,
	turboHasta: number,
	turboExtra: number,
	lista: { Autorizacion },
	ahora: number,
	cfg: Config
): number
	local turbo = ReglasVelocidad.extraVigente(turboExtra, turboHasta, cfg.GraciaTrasTurbo, ahora, cfg)
	return maxima + turbo + ReglasVelocidad.extraAutorizado(lista, ahora, cfg)
end

-- La velocidad permitida, ya con margen (choques, bajadas, lag).
function ReglasVelocidad.permitida(sinMargen: number, cfg: Config): number
	return sinMargen * cfg.MargenProporcional + cfg.MargenFijo
end

-- Revisa un cuadro. (x, z) es la posición y (vx, vz) la velocidad horizontal
-- que reporta la pieza: caer rápido no es trampa, por eso solo lo horizontal.
-- Devuelve nil si todo bien, o un texto con el motivo del castigo. En ese caso,
-- la mulita debe volver a estado.muestras[1] (antes de la trampa).
--
-- Mira dos cosas, porque un tramposo puede engañar a cada una por separado:
--   1. La velocidad que DICE la pieza. Si pasa de FactorExtremo veces el límite,
--      es trampa al instante; si se pasa un poco, solo si dura un rato.
--   2. La distancia que REALMENTE recorrió en los últimos VentanaMedicion
--      segundos. Un tramposo puede mover la mulita cambiando su posición, con la
--      velocidad en 0, y el punto 1 no lo vería.
function ReglasVelocidad.revisar<T>(
	estado: Estado<T>,
	ahora: number,
	dt: number,
	x: number,
	z: number,
	vx: number,
	vz: number,
	dato: T,
	permitida: number,
	cfg: Config
): string?
	-- Guardamos la posición de ahora y borramos las que ya no hacen falta: nos
	-- quedamos con justo una más vieja que la ventana (el punto de partida).
	local reportada = math.sqrt(vx * vx + vz * vz)
	-- Conexión lenta: si al servidor no le llegan posiciones nuevas, ve la
	-- mulita en el MISMO lugar exacto aunque diga que va rápido. Ese dato es
	-- viejo: no se guarda como muestra nueva. Así, cuando vuelve la conexión y
	-- la mulita salta adelante, la distancia se divide por el tiempo que pasó
	-- de verdad desde la última posición buena, y no parece un teletransporte.
	-- Una mulita quieta de verdad dice velocidad 0, así que no se confunde.
	local ultima = estado.muestras[#estado.muestras]
	local datoViejo = ultima ~= nil and ultima.x == x and ultima.z == z and ultima.rapidez > cfg.RapidezDatoViejo
	if not datoViejo then
		table.insert(estado.muestras, { tiempo = ahora, x = x, z = z, rapidez = reportada, dato = dato })
	end
	while #estado.muestras >= 2 and ahora - estado.muestras[2].tiempo >= cfg.VentanaMedicion do
		table.remove(estado.muestras, 1)
	end

	-- 1. Velocidad reportada.
	-- Muy por encima: castigo casi inmediato, pero no por un solo cuadro. Visto
	-- en Studio: un choque entre mulitas puede dar UN cuadro a 242 studs/s (la
	-- física separando piezas que se metieron una en otra), y eso castigaba a un
	-- jugador sin trampa. TiempoExtremo deja pasar ese instante; un tramposo que
	-- sostiene la velocidad igual cae enseguida.
	if reportada > permitida * cfg.FactorExtremo then
		estado.tiempoExtremo += dt
		if estado.tiempoExtremo > cfg.TiempoExtremo then
			return string.format("golpe de velocidad de %.0f studs/s (máximo %.0f)", reportada, permitida)
		end
	else
		estado.tiempoExtremo = 0
	end
	-- Algo por encima: tolerancia, porque un choque puede lanzarla un instante.
	if reportada > permitida then
		estado.tiempoExcedido += dt
	else
		estado.tiempoExcedido = math.max(estado.tiempoExcedido - dt, 0)
	end
	if estado.tiempoExcedido > cfg.TiempoTolerancia then
		return string.format("velocidad de %.0f studs/s (máximo %.0f)", reportada, permitida)
	end

	-- 2. Distancia real en la ventana, solo con una ventana completa: con menos
	-- tiempo, un salto chico daría una velocidad enorme. Con lag, las posiciones
	-- llegan a saltos; medir en 2 segundos hace que eso casi no cambie el promedio.
	local primera = estado.muestras[1]
	local transcurrido = ahora - primera.tiempo
	if transcurrido >= cfg.VentanaMedicion then
		local dx, dz = x - primera.x, z - primera.z
		local medida = math.sqrt(dx * dx + dz * dz) / transcurrido
		if medida > permitida then
			return string.format("recorrió a %.0f studs/s (máximo %.0f)", medida, permitida)
		end

		-- 3. ¿Su propia velocidad explica lo que se movió? Todo movimiento de
		-- verdad (manejar, un turbo, un empujón, un choque) mueve la pieza
		-- CON velocidad, así que la suma de "velocidad × tiempo" es al menos la
		-- distancia. Un teletransporte mueve la pieza sin velocidad. Esto no
		-- depende de lo permitido: un empujón autorizado no abre la puerta a
		-- teletransportarse.
		-- Se compara el CAMINO (la suma de cada pasito entre muestras) y no la
		-- distancia en línea recta: un salto de costado alarga poco la línea
		-- recta, pero suma entero al camino.
		local explicada, recorrida = 0, 0
		for i = 2, #estado.muestras do
			local muestra, anterior = estado.muestras[i], estado.muestras[i - 1]
			explicada += muestra.rapidez * (muestra.tiempo - anterior.tiempo)
			local px, pz = muestra.x - anterior.x, muestra.z - anterior.z
			recorrida += math.sqrt(px * px + pz * pz)
		end
		if recorrida > explicada * cfg.MargenProporcional + cfg.MargenTeletransporte then
			return string.format("se movió %.0f studs y su velocidad explica %.0f", recorrida, explicada)
		end
	end
	return nil
end

return ReglasVelocidad
