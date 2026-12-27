--!strict
-- ConfiguracionSonido
-- Qué audio suena en cada momento, y qué tan fuerte.
-- Todos los audios son de la biblioteca con licencia oficial de Roblox (las
-- cuentas ProSoundEffects y APMOfficial de la tienda de creadores): se pueden
-- usar gratis en cualquier experiencia. Para cambiar uno, basta con poner otro
-- número de audio aquí.

-- Un sonido: el número del audio, su volumen (1 = normal) y su velocidad de
-- reproducción (1 = normal; más alto = más agudo y más corto).
export type Sonido = {
	Audio: number,
	Volumen: number,
	Velocidad: number,
}

local function sonido(audio: number, volumen: number, velocidad: number?): Sonido
	return table.freeze({ Audio = audio, Volumen = volumen, Velocidad = velocidad or 1 })
end

local ConfiguracionSonido = {
	-- ── Efectos ──
	Efectos = table.freeze({
		-- Galope perfecto: un "zum" de aire. Fallido: un quejido de caricatura.
		GalopePerfecto = sonido(9120718279, 0.8),
		GalopeDebil = sonido(9126283592, 0.6),
		GalopeFallido = sonido(9118873669, 0.7),
		-- Un golpe a una mulita (rebuzno, herradura, choque fuerte).
		Golpe = sonido(9118167346, 0.9),
		-- Cuenta regresiva: el mismo pitido para 3, 2 y 1, y más agudo en "¡YA!".
		Cuenta = sonido(9126132982, 0.7),
		Ya = sonido(9126132982, 0.9, 1.5),
		-- Cruzar la meta.
		Meta = sonido(9126134441, 0.9),
		-- Un objeto del escenario que se rompe: el golpe, agudo y corto.
		Rompible = sonido(9118167346, 0.6, 1.7),
		-- Arranca tu súper turbo: el brillo de la alfalfa, más agudo.
		SuperTurbo = sonido(9113248001, 1, 1.5),
	} :: { [string]: Sonido }),

	-- Un sonido por poder, cuando alguien lo usa.
	Poderes = table.freeze({
		Rebuzno = sonido(9118862163, 1),
		Herradura = sonido(9119072660, 0.8),
		Pulgas = sonido(9117960506, 0.6),
		Globo = sonido(9126284289, 0.8, 0.7),
		Alfalfa = sonido(9113248001, 0.9),
		-- Sin audios oficiales de bostezo ni de remolino: el bostezo es el
		-- rebuzno muy lento y el poncho, el silbido del globo más rápido.
		Bostezo = sonido(9118862163, 0.9, 0.45),
		Poncho = sonido(9126284289, 0.8, 1.4),
		-- El bate: el golpe de siempre, más lento y grave ("¡plonk!").
		Bate = sonido(9118167346, 1, 0.7),
		-- El pique: el rebuzno, más agudo y rápido (un desafío).
		Pique = sonido(9118862163, 1, 1.3),
		-- El triple acierto: el brillo de la alfalfa, un poco más agudo.
		TripleAcierto = sonido(9113248001, 0.9, 1.25),
	} :: { [string]: Sonido }),

	-- ── Cascos ──
	-- Un sonido de cascos en bucle mientras tu mulita corre. Se acelera con la
	-- velocidad: a VelocidadMaxima suena a VelocidadAudioMaxima.
	Cascos = sonido(1848358857, 0.5),
	-- Por debajo de esta velocidad (studs/s) los cascos no suenan.
	VelocidadMinimaCascos = 3,
	VelocidadAudioMinima = 0.8,
	VelocidadAudioMaxima = 1.6,

	-- ── Música ──
	-- Una por pista (por el nombre de la pista), en bucle durante la carrera y
	-- el lobby. Si una pista no tiene, no suena nada.
	Musica = table.freeze({
		Pradera = sonido(1846302562, 0.35),
		["Cañón"] = sonido(1840461701, 0.35),
		Glaciar = sonido(1840267803, 0.35),
		["Volcán"] = sonido(1846878346, 0.35),
		-- El Cielo usa por ahora la de la Pradera, un poco más aguda (más
		-- liviana); cuando haya diseño final se le busca una propia.
		Cielo = sonido(1846302562, 0.35, 1.08),
	} :: { [string]: Sonido }),
	-- Segundos que tarda una música en apagarse y la siguiente en subir.
	TiempoCambioMusica = 2,

	-- ── Súper turbo ──
	-- Mientras dura TU súper turbo, la música se vuelve más aguda y "da
	-- vueltas" (un flanger: una copia del sonido que se corre y vuelve).
	SuperTurbo = table.freeze({
		-- Tono de la música (1 = normal; 1,2 = un poco más agudo).
		TonoMusica = 1.2,
		-- Cuánto se mezcla el flanger, qué tan hondo y qué tan rápido gira
		-- (vueltas por segundo).
		MezclaGiro = 0.7,
		ProfundidadGiro = 0.7,
		VelocidadGiro = 0.6,
		-- Segundos que tarda en entrar y en irse.
		Transicion = 0.5,
	}),

	-- ── Distancia ──
	-- Los poderes y golpes de otras mulitas suenan más bajo cuanto más lejos
	-- están de la cámara: a DistanciaPlena suenan enteros, y desde
	-- DistanciaSilencio ya no se oyen.
	DistanciaPlena = 30,
	DistanciaSilencio = 200,

	-- ── Volumen (lo elige cada jugador) ──
	-- Los niveles por los que pasa el botón de volumen, en orden. Empieza en
	-- VolumenInicial (la posición en esta lista).
	NivelesVolumen = table.freeze({ 1, 0.6, 0.3, 0 }),
	VolumenInicial = 1,
	-- Lo mismo, aparte, para la música (así se puede bajar solo la música).
	NivelesMusica = table.freeze({ 1, 0.5, 0 }),
	MusicaInicial = 1,
}

return table.freeze(ConfiguracionSonido)
