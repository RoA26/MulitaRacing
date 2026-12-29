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
		-- Un golpe a una mulita (rebuzno, peñón, batazo, choque fuerte).
		Golpe = sonido(9118167346, 0.9),
		-- Cuando el golpe es a TU mulita, además, un golpe de madera gigante y
		-- grave: se tiene que sentir.
		GolpeFuerte = sonido(9126267420, 1.1, 0.85),
		-- Cuenta regresiva: el mismo pitido para 3, 2 y 1, y más agudo en "¡YA!".
		Cuenta = sonido(9126132982, 0.7),
		Ya = sonido(9126132982, 0.9, 1.5),
		-- Cruzar la meta.
		Meta = sonido(9126134441, 0.9),
		-- Un objeto del escenario que se rompe: el golpe, agudo y corto.
		Rompible = sonido(9118167346, 0.6, 1.7),
		-- Arranca tu súper turbo: un brillo mágico, más agudo.
		SuperTurbo = sonido(9113248001, 1, 1.5),
	} :: { [string]: Sonido }),

	-- Un sonido por poder, cuando alguien lo usa.
	Poderes = table.freeze({
		Rebuzno = sonido(9118862163, 1),
		-- El peñón: piedra contra piedra al soltarlo.
		Penon = sonido(9118608146, 0.9),
		Pulgas = sonido(9117960506, 0.6),
		Globo = sonido(9126284289, 0.8, 0.7),
		-- Sin audios oficiales de bostezo: el bostezo es el rebuzno muy lento.
		Bostezo = sonido(9118862163, 0.9, 0.45),
		-- La gorra: el silbido del globo, más rápido.
		Gorra = sonido(9126284289, 0.8, 1.4),
		-- El batazo: un golpe de madera grande al salir el bate.
		Batazo = sonido(9126267420, 0.9, 0.9),
		-- El pique (al activarse, solo en tu pantalla): el rebuzno, más
		-- agudo y rápido.
		Pique = sonido(9118862163, 1, 1.3),
		-- MaxSpeed: el mismo brillo, un poco más agudo. (No hay un
		-- audio oficial de lata que se abre.)
		MaxSpeed = sonido(9113248001, 0.9, 1.25),
		-- La varilla al caer al piso: un golpe metálico chico.
		Varilla = sonido(140400702305693, 0.6, 1.3),
		-- Johnatan, al lanzarse: piedra pesada muy lenta (un retumbo).
		Johnatan = sonido(9118608146, 1, 0.45),
		-- La tapa al lanzarse: el golpe de un tapacubos.
		Tapa = sonido(9119072660, 0.7, 1.2),
		-- El caldero: un golpe de metal hueco.
		Caldero = sonido(9116524438, 0.8, 0.8),
		-- Vive200: el corcho que salta (el silbido del globo, muy rápido).
		Vive200 = sonido(9126284289, 0.8, 2),
		-- Vacío: el rebuzno "al revés" (no hay audio oficial dado vuelta: el
		-- rebuzno muy grave y lento, como si se lo tragara el hueco).
		Vacio = sonido(9118862163, 1, 0.55),
		-- Doom: la sirena grave del aviso (un retumbo largo y lento).
		Doom = sonido(9118608146, 1.2, 0.35),
	} :: { [string]: Sonido }),

	-- Lo que pasa después de usar algunos poderes (los avisa el servidor).
	-- Suenan según la distancia, salvo la varilla, que se oye más lejos.
	Golpes = table.freeze({
		-- El peñón al romperse.
		PenonRoto = sonido(9118588165, 1),
		-- Alguien chocó una varilla: "¡CLANG!" fuerte.
		Varilla = sonido(140400702305693, 1.6),
		-- Las dos pasadas del bate antes de pegar ("¡FIU!").
		BatazoToc = sonido(137041944943141, 1),
		BatazoEsquivado = sonido(9126284289, 0.8, 1.6),
		-- El rayo de Johnatan: piedra pesada y grave.
		JohnatanRayo = sonido(9118588165, 1.4, 0.6),
		-- Cada segundo de la cuenta: un trueno (el tono lo sube cada
		-- número, ver ConfiguracionPoderes.Johnatan.TonosTrueno).
		JohnatanTrueno = sonido(9118608146, 1),
		-- El zumbido del Vacío, a los que tiene delante.
		VacioAviso = sonido(9113248001, 0.9, 0.5),
		-- Cada láser del Doom al caer.
		DoomLaser = sonido(9118588165, 1.1, 1.4),
		-- La tapa al pegarle a alguien.
		Tapa = sonido(140278004623742, 0.9),
		-- Cada rebote de la tapa (en un muro o en un rival): el mismo metal,
		-- más agudo y corto.
		TapaRebote = sonido(140278004623742, 0.8, 1.5),
		-- Un peñón va hacia alguien: un retumbo de piedra (a quien va a
		-- golpear le suena entero).
		PenonAviso = sonido(9118608146, 1.1, 0.6),
		-- El caldero al romperse.
		CalderoRoto = sonido(9116554603, 1),
		-- El meteorito: el retumbo mientras cae (piedra pesada muy lenta) y el
		-- impacto (piedra que se rompe, grave y fuerte).
		MeteoritoAviso = sonido(140300298413190, 1.2, 0.35),
		Meteorito = sonido(139810215781954, 1.8, 0.5),
	} :: { [string]: Sonido }),
	-- La varilla y el meteorito se oyen enteros hasta esta distancia (studs) y
	-- se apagan del todo en VarillaSilencio: son los más fuertes.
	VarillaPlena = 60,
	VarillaSilencio = 260,
	Lejanos = table.freeze({ Varilla = true, MeteoritoAviso = true, Meteorito = true, JohnatanRayo = true }),
	-- Los que el servidor avisa con un lugar (Vector3) en vez de una pieza.
	EnUnLugar = table.freeze({ MeteoritoAviso = true, Meteorito = true, TapaRebote = true, JohnatanRayo = true, DoomLaser = true }),

	-- La voz de MaxSpeed: suena al destapar la lata (solo para quien la
	-- toma). Vacía (0) hasta que se grabe: con 0 no suena nada. Para
	-- ponerla, sube el audio a Roblox y escribe aquí su número.
	VozMaxSpeed = 0,
	VolumenVoz = 1,

	-- ── Sonidos chistosos ──
	-- Cuando a un corredor le pegan, suelta un sonido chistoso al azar (nunca
	-- el mismo dos veces seguidas). Lo oyen todos, más bajo según la
	-- distancia. Va aparte del golpe de siempre, que sigue sonando.
	-- Cada grupo es una lista de números de audio: para poner los tuyos, sube
	-- el audio a Roblox y agrega su número a la lista (ver docs/sonidos.md).
	-- Si una lista queda vacía ({}) o un audio no carga, suena el golpe de
	-- siempre (Efectos.Golpe) en su lugar, sin error.
	-- Los de ahora son provisionales, de ProSoundEffects (con licencia).
	Quejidos = table.freeze({
		Grupos = table.freeze({
			-- Golpe leve (el rebuzno, choques chicos): quejidos cortos.
			GolpeLeve = table.freeze({ 9120417632, 9120417581, 9120417141, 9120415873 }),
			-- Salir volando (rayo de Johnatan, batazo, peñón, meteorito…): silbatos de
			-- caricatura.
			SalirVolando = table.freeze({ 9119197896, 9119197913, 9119197920, 9119198140 }),
			-- Caer de la pista: silbato que baja y un grito.
			Caida = table.freeze({ 9119198132, 9119198150, 9119198473, 9125652949 }),
			-- Ser tumbado en el último tramo de la carrera: el que más duele.
			TumbadoFinal = table.freeze({ 9120415788, 9120416464, 9120417872, 9126216804 }),
		} :: { [string]: { number } }),
		-- Volumen de todos (1 = normal) y su velocidad base.
		Volumen = 0.9,
		Velocidad = 1,
		-- Cuánto cambia el tono en cada uso: hasta ±12 % (así no suena igual).
		VariacionTono = 0.12,
		-- Un mismo corredor no vuelve a quejarse antes de estos segundos.
		EsperaPorCorredor = 1.2,
		-- Entre dos quejidos cualesquiera, al menos esto (si 8 reciben un
		-- golpe a la vez, suenan de a uno).
		EsperaEntreTodos = 0.15,
		-- Y nunca más de estos a la vez.
		MaximoALaVez = 3,
		-- Ninguno dura más que esto (segundos): los silbatos largos se cortan.
		DuracionMaxima = 2.5,
		-- Un golpe que lanza hacia arriba a esta velocidad (studs/s) o más es
		-- "salir volando"; menos, "golpe leve". (El rebuzno empuja con 20;
		-- Johnatan, peñón y batazo, con 45 o más.)
		SubidaVolando = 40,
	}),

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
		-- El Óvalo usa por ahora la del Volcán, un poco más rápida (más
		-- de carrera); cuando haya diseño final se le busca una propia.
		["Óvalo del Pelero"] = sonido(1846878346, 0.35, 1.06),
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
	-- Y para los sonidos chistosos (0 = apagados).
	NivelesChistosos = table.freeze({ 1, 0.6, 0.3, 0 }),
	ChistososInicial = 1,
}

return table.freeze(ConfiguracionSonido)
