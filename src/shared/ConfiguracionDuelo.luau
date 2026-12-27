--!strict
-- ConfiguracionDuelo
-- Los números del duelo de tiempo.
--
-- Cómo es un duelo:
--   1. Alguien aprieta DUELO (Q, botón B del mando o el botón táctil). Gasta
--      estamina. Todas las mulitas de la carrera van más lento un momento.
--   2. Durante VentanaUnirse segundos, los demás pueden apretar DUELO para
--      unirse (las IA también).
--   3. Aparece una combinación de flechas, la MISMA para todos los que están
--      en el duelo. Hay que apretarlas en orden (flechas, WASD, la cruz del
--      mando o los botones de flecha en el celular). Al primer error se acaba
--      tu combinación.
--   4. Al terminar el tiempo, el servidor cuenta los aciertos seguidos de
--      cada uno. Quien acertó más gana un turbo: más fuerte cuantos más
--      aciertos. Si los que más acertaron empatan, el duelo se anula (nadie gana
--      turbo). Si estaba solo, gana el turbo de sus aciertos.
-- El servidor decide todo: la combinación, qué teclas valen y el resultado.

-- Cómo juega cada dificultad de IA el duelo.
export type DueloIA = {
	-- Probabilidad por segundo de empezar un duelo (cuando le alcanza la
	-- estamina y no hay otro duelo).
	IniciarPorSegundo: number,
	-- Probabilidad de unirse a un duelo que empezó otro.
	ProbabilidadUnirse: number,
	-- Probabilidad de acertar cada flecha (al primer error para).
	Acierto: number,
	-- Segundos que tarda en apretar cada flecha (al azar entre estos dos). La
	-- dificultad está en el acierto, no en la velocidad: todas llegan a tiempo.
	TiempoMinimo: number,
	TiempoMaximo: number,
}

local ConfiguracionDuelo = {
	-- Interruptor: false = no hay duelos (el botón no aparece y el servidor
	-- rechaza los pedidos).
	Activado = true,

	-- ── Costo y esperas ──
	-- Estamina que gasta empezar o unirse a un duelo (la barra llega a 100).
	CostoEstamina = 40,
	-- Segundos que cada corredor espera entre un duelo y otro.
	EsperaCorredor = 12,
	-- Segundos entre el final de un duelo y el comienzo del siguiente (de
	-- cualquiera): así la carrera no se vuelve una cámara lenta continua.
	EsperaEntreDuelos = 12,

	-- ── Tiempos del duelo (segundos) ──
	-- Para unirse después de que empieza.
	VentanaUnirse = 0.35,
	-- Para apretar la combinación (empieza al terminar la ventana para unirse).
	TiempoCombinacion = 1,
	-- Margen por el lag: una tecla que llega hasta esto tarde todavía vale.
	MargenLag = 0.2,

	-- ── Cámara lenta ──
	-- Mientras dura el duelo (unirse + combinación ≈ 1,35 s), todas las mulitas
	-- van como mucho a esta proporción de la velocidad máxima.
	FactorLento = 0.35,

	-- ── Combinación ──
	-- Flechas por combinación y cuáles hay.
	LargoCombinacion = 5,
	Simbolos = table.freeze({ "Arriba", "Derecha", "Abajo", "Izquierda" }),
	-- Contra trampas: una tecla que llega antes de esto después de mostrar la
	-- combinación no vale (nadie reacciona tan rápido), y entre dos teclas
	-- tiene que haber al menos IntervaloMinimo (un programa que manda las 4 de
	-- golpe queda en 1 acierto).
	ReaccionMinima = 0.1,
	IntervaloMinimo = 0.06,

	-- ── Premio ──
	-- Velocidad extra del turbo por cada acierto, y cuánto dura. Con 5 aciertos
	-- son 35 más (un poco más que un galope perfecto, que da 30), y dura más.
	ExtraPorAcierto = 7,
	-- Cuántos tienen que haber entrado al duelo para que haya ganador. Con 1
	-- (nadie se unió) no hay duelo: se anula y se devuelve la estamina. Si no,
	-- se podría "ganar" un duelo solo (turbo y misión gratis).
	MinimoParticipantes = 2,
	DuracionTurbo = 2,

	-- ── IA ──
	IA = table.freeze({
		Facil = table.freeze({
			IniciarPorSegundo = 0.004,
			ProbabilidadUnirse = 0.15,
			Acierto = 0.6,
			TiempoMinimo = 0.13,
			TiempoMaximo = 0.17,
		} :: DueloIA),
		Normal = table.freeze({
			IniciarPorSegundo = 0.006,
			ProbabilidadUnirse = 0.25,
			Acierto = 0.75,
			TiempoMinimo = 0.12,
			TiempoMaximo = 0.17,
		} :: DueloIA),
		Dificil = table.freeze({
			IniciarPorSegundo = 0.008,
			ProbabilidadUnirse = 0.35,
			Acierto = 0.85,
			TiempoMinimo = 0.11,
			TiempoMaximo = 0.16,
		} :: DueloIA),
	} :: { [string]: DueloIA }),

	-- ── Pantalla ──
	-- La pantalla pierde un poco de color durante la cámara lenta (sin
	-- destellos: baja y sube despacio). Con "efectos reducidos", no.
	Desaturacion = -0.45,
	TiempoTransicion = 0.25,
	-- Segundos que se muestra el resultado ("¡Ganaste el duelo!").
	TiempoMensaje = 2,
}

return table.freeze(ConfiguracionDuelo)
