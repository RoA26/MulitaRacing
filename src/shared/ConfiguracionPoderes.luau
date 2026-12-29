--!strict
-- ConfiguracionPoderes
-- Las cajas de poderes de la pista y los 14 poderes. Todo lo ajustable está aquí.
-- Los poderes son ideas propias del juego (nada de personajes ni marcas ajenas).
-- El servidor decide qué poder toca, a quién golpea y con cuánta fuerza
-- (ControlPoderes); los clientes solo muestran.

-- ── Cajas ────────────────────────────────────────────────────────────────────
local Cajas = {
	-- Dónde hay filas de cajas lo dice cada pista (CajasPoder en
	-- ConfiguracionPista).
	-- Corrimiento de cada caja de una fila hacia el costado (studs desde el
	-- centro del camino). El camino mide 40 de ancho.
	Laterales = table.freeze({ -12, 0, 12 }),
	-- Altura del centro de la caja sobre el camino.
	Altura = 3,
	Tamano = 3,
	-- Distancia (studs) a la que una mulita recoge la caja. El servidor la mide;
	-- no se usa Touched, que el cliente dueño de la física podría falsear.
	RadioRecoger = 5,
	-- Segundos hasta que una caja recogida vuelve a aparecer.
	TiempoReaparicion = 4,
	-- Vueltas por segundo que gira la caja (solo adorno, en el cliente).
	GiroPorSegundo = 0.5,
	-- Transparencia de una caja disponible (algo transparente, como de cristal).
	Transparencia = 0.2,
	Color = Color3.fromRGB(255, 200, 60),
}

-- ── Qué poder toca ───────────────────────────────────────────────────────────
-- Los corredores se dividen en tres grupos según su posición: los de Adelante
-- (primer tercio), los del Medio y los de Atrás (último tercio). Cada grupo
-- tiene sus pesos: un poder con peso 30 sale el triple de veces que uno con 10.
-- Quien va atrás recibe los mejores (pulgas contra el primero y MaxSpeed para el
-- súper turbo); quien va adelante, sobre todo los de defensa y empujón.
local Pesos = {
	-- Equilibrio: los poderes fuertes (peñón, batazo, Johnatan, tapa de olla,
	-- pulgas y MaxSpeed) salen mucho más atrás y casi nada adelante; adelante
	-- salen sobre todo los de defensa (gorra, caldero) y la varilla, que se
	-- deja para los que vienen detrás.
	-- El batazo sale poco adelante (el primero no tiene a quién perseguir).
	Adelante = table.freeze({
		Rebuzno = 20, Penon = 8, Pulgas = 2, Globo = 15, Bostezo = 5, Gorra = 12,
		Batazo = 2, MaxSpeed = 4, Varilla = 18, Johnatan = 3, Tapa = 3, Caldero = 17, Vive200 = 4, Vacio = 1, Doom = 0,
	}),
	Medio = table.freeze({
		Rebuzno = 12, Penon = 14, Pulgas = 8, Globo = 10, Bostezo = 8, Gorra = 6,
		Batazo = 10, MaxSpeed = 10, Varilla = 10, Johnatan = 8, Tapa = 10, Caldero = 8, Vive200 = 10, Vacio = 5, Doom = 1,
	}),
	Atras = table.freeze({
		Rebuzno = 5, Penon = 12, Pulgas = 14, Globo = 6, Bostezo = 8, Gorra = 4,
		Batazo = 14, MaxSpeed = 12, Varilla = 3, Johnatan = 12, Tapa = 14, Caldero = 4, Vive200 = 14, Vacio = 8, Doom = 4,
	}),
}

-- Los poderes fuertes (para el equilibrio y la prueba).
local Fuertes = table.freeze({ "Penon", "Batazo", "Johnatan", "Tapa", "Pulgas", "MaxSpeed", "Vive200", "Vacio", "Doom" })

-- Equilibrio entre golpes.
local Equilibrio = {
	-- Después de salir volando por un golpe, segundos (contados desde que
	-- vuelve el control) en que ningún golpe más te toca: nadie queda tumbado
	-- en cadena.
	ProteccionTrasGolpe = 1.5,
	-- Cuántos ataques grandes (peñón rodando, batazo persiguiendo, tapa
	-- volando, Johnatan en camino o contando) puede haber a la vez en la carrera. Si ya
	-- están todos, el poder no se gasta: queda guardado para después.
	AtaquesGrandesMaximos = 3,
	-- Con dos casillas habría el doble de golpes: si ya llevas un poder
	-- fuerte, en la caja siguiente los fuertes pesan esto (la mitad).
	FactorFuertesConUno = 0.5,
}

-- ── Los poderes ──────────────────────────────────────────────────────────────

-- Rebuzno sónico: una onda alrededor tuyo empuja hacia afuera a las mulitas
-- cercanas.
local Rebuzno = {
	Nombre = "Rebuzno sónico",
	Radio = 25,
	-- Studs/s con que empuja hacia afuera, y hacia arriba.
	Fuerza = 60,
	Arriba = 20,
	-- Segundos que la mulita empujada no responde al manejo.
	SinControl = 0.6,
	-- La onda que se ve: segundos que tarda en crecer hasta el radio.
	DuracionOnda = 0.4,
	Color = Color3.fromRGB(120, 200, 255),
}

-- Peñón: una piedra grande que sale rodando hacia adelante siguiendo la
-- pista (curvas incluidas), dando saltitos y levantando polvo. Si hay un
-- rival adelante, se desvía un poco hacia él, pero gira despacio: se puede
-- esquivar. A quien va a golpear le avisa con un sonido y un cartel. Se rompe
-- al pegarle a alguien, al chocar contra un muro o tras unos segundos. A quien
-- toca lo lanza por el aire y lo frena.
local Penon = {
	Nombre = "Peñón",
	-- Diámetro (studs) y velocidad a la que rueda (studs/s, sobre la tuya).
	Tamano = 4.5,
	Velocidad = 85,
	-- Cómo sigue la pista: apunta al punto de la línea central que está
	-- AdelantePista studs más allá.
	AdelantePista = 16,
	-- Cuánto gira como mucho (radianes por segundo): las curvas las dobla,
	-- pero no da vueltas cerradas para perseguir a nadie.
	GiroMaximo = 2.2,
	-- El desvío hacia un rival: solo si está adelante (dentro de un cono:
	-- 0,5 = 60° a cada lado) y a menos de RadioDesvio studs. Peso del desvío
	-- (0 = nada, 1 = va derecho al rival).
	RadioDesvio = 35,
	PesoDesvio = 0.35,
	ConoDesvio = 0.5,
	-- El aviso: al rival más cercano adelante a menos de RadioAviso studs
	-- (una vez por rival).
	RadioAviso = 75,
	-- Segundos que se ve el cartel "¡Cuidado! Un peñón va hacia ti".
	DuracionCartelAviso = 1.5,
	-- Rebotes: altura (studs) y cuántos por segundo.
	AlturaRebote = 2.2,
	RebotesPorSegundo = 2.5,
	-- Distancia (studs, entre centros) a la que golpea a una mulita.
	RadioGolpe = 5.5,
	-- Segundos en que no le pega a quien lo tiró (sale de su lado).
	GraciaDueno = 0.5,
	-- Segundos que rueda como mucho antes de deshacerse solo.
	Vida = 6,
	-- Probabilidad de que una IA avisada lo esquive (se corre de costado
	-- EsquivaIA.Lado studs durante EsquivaIA.Duracion segundos).
	EsquivaIA = table.freeze({ Facil = 0.2, Normal = 0.4, Dificil = 0.65, Lado = 13, Duracion = 1 }),
	-- El golpe: hacia arriba, qué parte de su velocidad le quita y sin control.
	Arriba = 55,
	Frenado = 0.7,
	SinControl = 0.8,
	-- Pedazos al romperse (solo adorno) y segundos que duran.
	Pedazos = 6,
	DuracionPedazos = 1.2,
	-- Partículas de la nube de polvo al romperse (las suelta cada pantalla).
	PolvoRoto = 25,
	Color = Color3.fromRGB(125, 115, 105),
	ColorPolvo = Color3.fromRGB(200, 180, 150),
}

-- Nube de pulgas: persigue al primero (o al segundo, si el primero eres tú) y le
-- invierte el volante unos segundos de tanta picazón.
local Pulgas = {
	Nombre = "Nube de pulgas",
	-- Segundos con el volante invertido.
	Duracion = 3,
	-- Segundos que tarda la nube en llegar (para que se vea venir).
	Demora = 1,
	-- Pulgas (partículas) por segundo en la nube.
	Particulas = 40,
	Color = Color3.fromRGB(110, 80, 50),
}

-- Mulita globo: te inflas y das un salto largo hacia adelante.
-- La altura del salto debe quedar por debajo de ConfiguracionPista
-- .AlturaCheckpoint (20), para no saltar por encima de un checkpoint sin que
-- cuente (la prueba lo comprueba: con 60 hacia arriba llega a unos 9 studs).
local Globo = {
	Nombre = "Mulita globo",
	Arriba = 60,
	Adelante = 35,
	SinControl = 0.8,
	-- El globo que se ve sobre la mulita (diámetro, en studs).
	TamanoGlobo = 5,
	Color = Color3.fromRGB(255, 120, 180),
}

-- Bostezo contagioso: tu mulita bosteza tan fuerte que a las de alrededor les
-- da sueño: por unos segundos van más lento (con "Zzz" arriba). Contagia a
-- todas las rivales dentro del radio, adelante o atrás.
local Bostezo = {
	Nombre = "Bostezo contagioso",
	Radio = 45,
	-- Las dormidas van como mucho a esta proporción de su velocidad máxima.
	FactorVelocidad = 0.6,
	Duracion = 2.5,
	-- Lo que tarda en contagiar (lo que dura el bostezo).
	Demora = 0.5,
	DuracionOnda = 0.8,
	Color = Color3.fromRGB(170, 140, 230),
}

-- La gorra del difunto Pupi: mientras dura, ningún poder de otro te toca. Corredor,
-- mula y carreta brillan con colores que cambian suave y dejan una estela; en
-- el último tramo el brillo se apaga poco a poco para avisar que se termina.
-- (Es el mismo poder de inmunidad que antes era el poncho.)
local Gorra = {
	Nombre = "La gorra del difunto Pupi",
	Duracion = 5,
	-- Segundos que tarda una vuelta completa de colores (suave, sin destellos).
	VueltaColores = 2.5,
	-- Los últimos segundos, el brillo se apaga de a poco.
	Apagado = 1.2,
	-- Qué tan fuerte brilla (0 = nada, 1 = color pleno encima).
	Brillo = 0.45,
	-- Largo de la estela (segundos que dura cada punto).
	DuracionEstela = 0.5,
	-- La gorra que se ve en la cabeza del conductor.
	ColorGorra = Color3.fromRGB(40, 90, 200),
	ColorVisera = Color3.fromRGB(240, 240, 240),
}

-- Batazo: sale de tu mano un bate volador que gira como un búmeran y
-- persigue al rival de adelante. Al alcanzarlo gira a su alrededor: pasa
-- una vez ("¡FIU!"), pasa otra vez ("¡FIU!"), se frena echándose para atrás
-- y pega ("¡PLONK!"), en los mismos tres tiempos de siempre, para que se
-- pueda aprender el ritmo. Se esquiva apretando el botón del poder justo en
-- el tercero; entonces pasa de largo y se clava en el piso. Si vas primero,
-- no hay a quién perseguir: no se gasta.
local Batazo = {
	Nombre = "Batazo",
	-- Studs/s que el bate vuela más rápido que su objetivo, y velocidad
	-- mínima (para alcanzar a alguien que va lento).
	VentajaVelocidad = 25,
	VelocidadMinima = 60,
	-- Si el objetivo está más lejos que esto al tirarlo, no lo alcanza.
	Alcance = 220,
	-- Segundos que persigue como mucho; si no lo alcanza, se rinde.
	Vida = 8,
	-- Distancia (studs) a la que empieza a avisar.
	DistanciaAviso = 9,
	-- Segundos entre un golpe de aviso y el siguiente (el tercero pega).
	EntreGolpes = 0.6,
	-- Ventana para esquivar: el toque vale si llega desde AntesEsquivar
	-- segundos antes del tercer golpe hasta DespuesEsquivar después. Con
	-- margen por lag, como el duelo.
	AntesEsquivar = 0.3,
	DespuesEsquivar = 0.12,
	MargenLagMinimo = 0.05,
	MargenLagMaximo = 0.15,
	-- Probabilidad de que una IA lo esquive, según su dificultad.
	EsquivaIA = table.freeze({ Facil = 0.15, Normal = 0.35, Dificil = 0.6 }),
	-- El golpe.
	Arriba = 60,
	Frenado = 0.5,
	SinControl = 0.8,
	-- ── El vuelo ──
	-- Vueltas por segundo sobre sí mismo (como un búmeran) y a qué altura
	-- sobre la mula vuela.
	GiroPorSegundo = 3,
	AlturaVuelo = 2,
	-- Al alcanzarlo gira a su alrededor a este radio (studs). Cada vuelta
	-- dura EntreGolpes: pasa en el primer y en el segundo tiempo.
	RadioOrbita = 5,
	-- Antes del tercer tiempo se frena y se echa para atrás estos segundos
	-- (y abre los ojos).
	Retroceso = 0.25,
	TextoPase = "¡FIU!",
	-- Esquivado: pasa de largo (studs/s, segundos), se clava en el piso y
	-- tiembla estos segundos antes de desaparecer.
	VelocidadDeLargo = 55,
	DuracionDeLargo = 0.35,
	DuracionClavado = 0.8,
	-- La estela corta (segundos que dura cada punto).
	DuracionEstela = 0.15,
	-- ── El bate (5 studs, 12 piezas, sin choque) ──
	-- Medidas en studs: diámetro y largo de cada parte, desde la perilla.
	Perilla = table.freeze({ Diametro = 0.7, Largo = 0.25 }),
	Mango = table.freeze({ Diametro = 0.4, Largo = 1.5 }),
	Cuello = table.freeze({ 0.5, 0.7, 0.9 }),
	LargoCuello = 0.4,
	-- El barril: 1,15 de diámetro y 1,8 de largo contando la punta redonda.
	Barril = table.freeze({ Diametro = 1.15, Largo = 1.8 }),
	ColorMadera = Color3.fromRGB(226, 182, 122),
	ColorCinta = Color3.fromRGB(25, 25, 25),
	ColorAnillos = Color3.fromRGB(245, 245, 245),
	ColorBandas = Color3.fromRGB(205, 35, 35),
	TextoGolpe = "¡PLONK!",
	TextoEsquiva = "¡ESQUIVADO!",
	DuracionCartel = 1.2,
}

-- MaxSpeed: una lata de energizante. Al apretar el botón del poder, turbo
-- inmediato (ControlGalope.darTurbo): se nota más que un galope perfecto
-- (+30 por 1,5 s) pero menos que el súper turbo (+60 por 4 s). La lata que
-- se ve (EfectosPoderes) es solo adorno: la animación nunca atrasa el turbo.
-- Durante un GO BEYOND queda guardada, para no perder el turbo respondiendo
-- flechas.
local MaxSpeed = {
	Nombre = "MaxSpeed",
	Extra = 45,
	Duracion = 3,
	-- ── La lata (original, sin marcas reales; máximo 8 piezas) ──
	-- Cilindro negro mate con una banda amarilla en diagonal y un rayo
	-- blanco, borde y tapa plateados, y la anilla.
	Alto = 1.2,
	Ancho = 0.7,
	ColorCuerpo = Color3.fromRGB(25, 25, 28),
	ColorBanda = Color3.fromRGB(255, 205, 40),
	ColorRayo = Color3.fromRGB(255, 255, 255),
	ColorMetal = Color3.fromRGB(200, 204, 212),
	GiroBanda = 25,
	-- La secuencia: aparece en la mano, se destapa (con gotitas: "¡tss!"),
	-- vuela hacia atrás girando y rebota una vez.
	Destapar = 0.25,
	Gotitas = 14,
	ColorGotitas = Color3.fromRGB(255, 230, 120),
	VueloAtras = 9,
	VueloArriba = 7,
	DuracionVuelo = 0.7,
	VueltasVuelo = 3,
	AlturaRebote = 1.6,
	DuracionRebote = 0.35,
	-- Mientras dura el turbo: dos líneas amarillas de las ruedas y un cono
	-- de viento blanco adelante.
	ColorLineas = Color3.fromRGB(255, 215, 40),
	DuracionLinea = 0.35,
	VientoPorSegundo = 45,
	Color = Color3.fromRGB(255, 205, 40),
}

-- Varilla de aluminio: trampas que se dejan en el piso, atravesadas en el
-- camino detrás tuyo. Trae 3 cargas: cada toque del botón del poder suelta
-- una. Quien la choca (también su dueño) sale volando con un "¡CLANG!" fuerte
-- que oyen los cercanos, y la varilla desaparece. Se ve (brilla plateada), se
-- puede esquivar por el costado o saltar por encima.
local Varilla = {
	Nombre = "Varilla de aluminio",
	-- Cargas que trae, y segundos mínimos entre una y la siguiente (para que
	-- un toque largo no suelte las 3 juntas).
	Cargas = 3,
	EntreCargas = 0.35,
	-- Largo y grosor (studs). El camino mide 40: tapa un pedazo, no todo.
	Largo = 12,
	Grosor = 0.8,
	-- Studs detrás de la mulita donde cae.
	Atras = 7,
	-- Segundos hasta que funciona (para que no la choque su dueño al soltarla).
	Armado = 0.8,
	-- Choca a una mulita cuyo centro pasa a menos de esto (studs) de la
	-- varilla, y que no va por encima (saltando) más alto que AlturaSalto.
	RadioChoque = 2.8,
	AlturaSalto = 3,
	-- Cuántas puede haber a la vez en la pista, de cada jugador y en total:
	-- con más, se va la más vieja (la del mismo dueño, o la más vieja de todas).
	MaximasPorJugador = 3,
	Maximas = 12,
	Arriba = 55,
	Frenado = 0.6,
	SinControl = 0.8,
	Color = Color3.fromRGB(200, 205, 215),
}

-- Johnatan: un mazo de herrero de pueblo que se lanza teledirigido al rival
-- de adelante (si vas primero, al de atrás). Al llegar NO pega: queda
-- flotando sobre él y empieza una cuenta de 3 segundos; al final cae un rayo
-- y lo tumba. Se salva quien en ese instante lleve un turbo fuerte
-- (galope perfecto, MaxSpeed, súper turbo): el rayo cae detrás. La gorra y
-- el caldero lo bloquean como cualquier golpe.
local Johnatan = {
	Nombre = "Johnatan",
	-- Distancia (studs) a la que encuentra a su objetivo; si no hay nadie,
	-- el poder queda guardado.
	Alcance = 220,
	-- Vuela a Velocidad studs/s o a VentajaVelocidad más que su objetivo (lo
	-- que sea mayor), y se deshace si no llega en VidaVuelo segundos.
	Velocidad = 130,
	VentajaVelocidad = 40,
	VidaVuelo = 4,
	-- A qué distancia (studs) cuenta como que llegó, y a qué altura sobre el
	-- rival queda flotando.
	RadioLlegada = 4,
	AlturaMarca = 8,
	-- Segundos de la cuenta (3, 2, 1).
	Cuenta = 3,
	-- Para escapar hace falta un turbo de al menos esto (studs/s extra) en
	-- el instante del rayo; con lag se acepta uno que empezó hasta
	-- MargenTurbo segundos después.
	TurboParaEscapar = 30,
	MargenTurbo = 0.15,
	-- Qué tan seguido la IA intenta galopar para escaparse (y le sale).
	EscapeIA = table.freeze({ Facil = 0.2, Normal = 0.45, Dificil = 0.65 }),
	-- El golpe del rayo: los mismos números del martillo de antes.
	Arriba = 50,
	Frenado = 0.6,
	SinControl = 0.8,
	-- Si se escapó, el rayo cae esta distancia (studs) detrás de él.
	DetrasAlEscapar = 12,
	-- ── El mazo (9 piezas, sin choque, lo mueve el servidor) ──
	Cabeza = Vector3.new(3.2, 2, 2),
	LargoMango = 4.2,
	GrosorMango = 0.45,
	-- Vueltas por segundo mientras vuela, y el vaivén al flotar.
	GiroPorSegundo = 2,
	VaivenFlotando = 0.4,
	ColorHierro = Color3.fromRGB(32, 32, 36),
	ColorDorado = Color3.fromRGB(230, 180, 60),
	ColorMadera = Color3.fromRGB(125, 85, 50),
	ColorCuerda = Color3.fromRGB(200, 40, 40),
	ColorCola = Color3.fromRGB(70, 50, 35),
	ColorChispas = Color3.fromRGB(255, 220, 80),
	ChispasPorSegundo = 30,
	-- ── Lo que se ve de la cuenta (lo dibuja cada cliente) ──
	-- El círculo amarillo en el piso: radio (studs) y color.
	RadioCirculo = 5,
	ColorCirculo = Color3.fromRGB(255, 225, 60),
	-- El número sobre la mula (lo ven todos) y el grande, recortado, solo
	-- en la pantalla del marcado.
	AltoNumero = 160,
	AlturaNumero = 0.36,
	TextoMarcado = "¡{NOMBRE} TE ENCONTRÓ! ¡GALOPA!",
	AltoTextoMarcado = 46,
	AlturaTextoMarcado = 0.2,
	TextoEscapo = "¡SE LE ESCAPÓ A {NOMBRE}!",
	TextoGolpe = "¡CRAC!",
	DuracionCartel = 1.4,
	-- Un trueno por segundo, cada uno más agudo (tono del 3, del 2 y del 1).
	TonosTrueno = table.freeze({ 0.8, 1, 1.25 }),
	-- ── El rayo ──
	-- Tramos del zigzag (entre los dos números), desde qué altura baja, en
	-- cuánto baja y en cuánto se apaga (segundos).
	TramosMinimo = 5,
	TramosMaximo = 7,
	AlturaRayo = 45,
	DesvioRayo = 3,
	BajadaRayo = 0.08,
	ApagadoRayo = 0.3,
	ColorRayoAdentro = Color3.fromRGB(255, 255, 255),
	ColorRayoAfuera = Color3.fromRGB(255, 220, 60),
	-- La luz que hace (solo cerca: sin destello de pantalla completa).
	RangoLuz = 35,
	BrilloLuz = 4,
	-- La mancha oscura en el piso: diámetro (studs) y segundos.
	TamanoMancha = 6,
	DuracionMancha = 2,
}

-- Vive200: durante unos segundos vives del galope. El galope no gasta
-- estamina ni tiene espera, y el siguiente anillo se abre solo: solo hay que
-- marcar el ritmo. Cada perfecto seguido sube un nivel (y un turbo más
-- fuerte); un débil o un perdido vuelve al nivel 0, pero el poder sigue.
local Vive200 = {
	Nombre = "Vive200",
	-- Segundos que dura el poder.
	Duracion = 6,
	-- El turbo de cada nivel (studs/s extra), del 1 al tope. El prompt pedía
	-- 30, 38, 48, 54, 60 y 66, pero una racha perfecta sacaba 7,3 s (más de
	-- los 7 permitidos): se bajaron los tres últimos (ver decisiones).
	Niveles = table.freeze({ 30, 38, 48, 52, 56, 60 }),
	-- Segundos que dura cada turbo.
	DuracionTurbo = 1.5,
	-- Qué parte de lo normal carga el pique cada galope (para que no lo
	-- llene de una).
	FactorPique = 0.5,
	-- Desde este nivel deja la estela arcoíris.
	NivelEstela = 3,
	-- ── La botellita (8 piezas, en la mano, la dibuja cada cliente) ──
	ColorVidrio = Color3.fromRGB(60, 190, 90),
	ColorCorcho = Color3.fromRGB(190, 145, 90),
	ColorHerradura = Color3.fromRGB(245, 230, 200),
	Alto = 1.1,
	-- Segundos que la botellita queda en la mano antes de desaparecer.
	EnMano = 1.2,
	-- Chispas verdes de la crin y la cola: por segundo en el nivel 0 y
	-- cuántas más por nivel.
	ColorChispas = Color3.fromRGB(110, 255, 120),
	ChispasBase = 8,
	ChispasPorNivel = 8,
	-- ── Lo que se siente (solo en la pantalla de quien lo usa) ──
	-- Cada galope perfecto tiene dos tiempos: TENSIÓN (el mundo parece
	-- detenerse) y DISPARO (la mula sale y la cámara se queda atrás). Al
	-- tercero seguido (y cada tres), el ESTIRÓN: lo mismo, más grande.
	-- Distancias en studs que se suman a la de la cámara (18 de base);
	-- campos de visión en grados que se suman al de turbo.
	Momento = table.freeze({
		Tension = 0.2,
		Ida = 0.15,
		Vuelta = 0.6,
		DistanciaTension = -4,
		DistanciaDisparo = 6,
		CampoTension = -8,
		CampoDisparo = 20,
		-- Cuánto se apagan los colores (0 = nada, 1 = gris) y el tono del
		-- sonido en la tensión.
		ColorTension = 0.35,
		TonoTension = 0.85,
		-- Cuánto se estira la imagen hacia el frente (0,12 = 12 %).
		Estirar = 0.12,
		-- El rebote al volver (qué parte se pasa para el otro lado).
		Rebote = 0.15,
		-- El estirón (cada tres perfectos seguidos).
		VueltaEstiron = 0.9,
		DistanciaEstiron = 12,
		CampoEstiron = 30,
		EstirarEstiron = 0.25,
		-- Campo de visión máximo en los momentos, y entre galopes.
		CampoMaximo = 110,
		CampoMaximoEntre = 100,
		-- Entre galopes: cada nivel deja la cámara más atrás y más abierta.
		DistanciaPorNivel = 1,
		CampoPorNivel = 3,
		-- En las curvas, la cámara se inclina hacia adentro hasta esto
		-- (grados).
		InclinacionCurva = 6,
		-- En primera persona: solo campo y deformación, a la mitad.
		FactorPrimera = 0.5,
		-- Con el pique activo (sin Vive200), cada perfecto lleva una versión
		-- a esta parte, sin deformación.
		FactorPique = 0.4,
		-- Interruptor de la deformación (CFrame.fromMatrix con un eje
		-- estirado: es un truco, no una función oficial) y qué eje. Probado
		-- en Studio: con "X" la imagen se abre a los costados (se siente
		-- como salir disparado); con "Y" la mula se ve más alta y flaca.
		Deformar = true,
		EjeDeformar = "X",
		-- Líneas de velocidad del estirón: cuántas.
		Lineas = 26,
	}),
}

-- Vacío: un hueco morado que avanza por la pista y borra lo que encuentra.
-- Sigue la curva siempre a la misma distancia del centro desde la que lo
-- lanzaste (así se apunta) y atraviesa a todos: a cada rival le pega una
-- vez. También borra varillas, peñones, tapas y bates.
local Vacio = {
	Nombre = "Vacío",
	-- Segundos que carga delante de la mula antes de salir.
	Carga = 0.6,
	-- Diámetro (studs): la pista mide 40, se esquiva cambiando de lado.
	Tamano = 12,
	-- Vuela a Velocidad studs/s o a VentajaVelocidad más que tú (lo que
	-- sea mayor) y dura Vida segundos (o hasta un muro o un hueco).
	Velocidad = 110,
	VentajaVelocidad = 40,
	Vida = 3.5,
	-- El golpe: flota y gira (Arriba bajo) y pierde el 70 % de su velocidad.
	Arriba = 25,
	Frenado = 0.7,
	SinControl = 0.8,
	-- A los rivales que tiene delante, a menos de esto (studs por la pista),
	-- les avisa una vez.
	DistanciaAviso = 90,
	TextoAviso = "¡{NOMBRE}! ¡QUÍTATE DEL MEDIO!",
	-- La IA esquiva (con el mismo sistema del peñón).
	EsquivaIA = table.freeze({ Facil = 0.25, Normal = 0.5, Dificil = 0.7 }),
	-- ── Cómo se ve (4 piezas, 2 emisores y una estela) ──
	-- El centro negro y el halo morado, como parte del tamaño.
	Centro = 0.6,
	Halo = 1.12,
	ColorCentro = Color3.fromRGB(8, 6, 10),
	ColorPiel = Color3.fromRGB(122, 43, 255), -- #7A2BFF
	ColorAro = Color3.fromRGB(250, 248, 255),
	-- El latido de la piel: veces por segundo y cuánto crece.
	Latidos = 3,
	Latido = 0.08,
	-- El aro fino: inclinación (grados) y vueltas por segundo.
	InclinacionAro = 25,
	GiroAro = 1.2,
	-- Los pedacitos que caen hacia adentro, por segundo.
	Pedacitos = 30,
	-- La raya morada oscura que deja (segundos).
	ColorRaya = Color3.fromRGB(60, 20, 120),
	DuracionRaya = 1,
	-- La silueta morada de quien golpea (segundos).
	DuracionSilueta = 0.4,
}

-- Doom: láseres verdes caen del cielo sobre TODOS los rivales. Muy raro
-- (uno por carrera como mucho) y se puede esquivar: el círculo de cada uno
-- lo sigue un rato, después se fija en su carril y hay que salirse.
local Doom = {
	Nombre = "Doom",
	-- Segundos de aviso en total, de los cuales el círculo sigue al rival
	-- Seguir; después queda fijo (Aviso - Seguir para salirse).
	Aviso = 2,
	Seguir = 1.2,
	-- Radio del círculo (studs) y margen por el lag: se pega solo si está
	-- claramente adentro.
	Radio = 7,
	MargenLag = 0.75,
	-- Entre el borde del círculo fijado y el muro queda al menos esto. Con
	-- 1 (pista de 40, radio 7), el círculo queda a lo más a 12 del centro:
	-- una mula de 3 de ancho pegada al muro (centro a 18,5) queda justo
	-- fuera; una más adentro tiene que correrse hacia el muro. Con más, ir
	-- pegado al muro salvaba siempre sin moverse.
	Salida = 1,
	-- El golpe: más suave que Johnatan, porque cae sobre todos.
	Arriba = 25,
	Frenado = 0.55,
	SinControl = 0.6,
	TextoEsquivo = "¡POR UN PELO!",
	-- No se puede usar en los segundos que siguen a GO BEYOND.
	TrasGoBeyond = 5,
	EsquivaIA = table.freeze({ Facil = 0.25, Normal = 0.5, Dificil = 0.7 }),
	-- ── Cómo se ve ──
	Color = Color3.fromRGB(57, 255, 20), -- #39FF14
	ColorCentro = Color3.fromRGB(235, 255, 230),
	-- El cielo un poco verde durante el aviso (solo con efectos normales).
	TinteCielo = Color3.fromRGB(190, 255, 190),
	-- El haz: ancho (studs), en cuánto baja, cuánto se queda y en cuánto se
	-- cierra (segundos), y desde qué altura.
	AnchoHaz = 3,
	BajaHaz = 0.1,
	QuedaHaz = 0.35,
	CierraHaz = 0.15,
	AlturaHaz = 120,
	-- El resplandor llega solo a esto (studs).
	RangoLuz = 20,
	-- El aro quemado con brasas en el piso (segundos).
	DuracionQuemado = 2,
	-- Las letras "DOOM" arriba.
	AltoTitulo = 90,
	AlturaTitulo = 0.14,
}

-- Tapa de olla: se lanza como un platillo hacia el de adelante. Vuela de
-- verdad: dobla de a poco hacia su objetivo, rebota en los muros y, al pegarle
-- a un rival, salta hacia el siguiente más cercano, hasta 3 golpes. Cada
-- rebote (muro o rival) suena y saca chispas. Cada uno que toca sale volando
-- un poco.
local Tapa = {
	Nombre = "Tapa de olla",
	-- Rivales que toca como mucho.
	Rebotes = 3,
	-- Rebotes en muros como mucho (después cae y se acaba), y segundos que
	-- vuela como mucho.
	RebotesMuro = 6,
	Vida = 6,
	-- Cuánto dobla hacia su objetivo (radianes por segundo): sin límite iría
	-- en línea recta al rival y nunca tocaría un muro.
	GiroMaximo = 4,
	-- El saltito tras cada rebote: altura (studs) y duración (segundos).
	AlturaSalto = 3,
	DuracionSalto = 0.45,
	-- Distancia (studs) a la que le pega a un rival.
	RadioGolpe = 4,
	-- Chispas en cada rebote: cuántas y su tamaño (studs) al salir. Con
	-- 0,25 casi no se veían desde la cámara.
	Chispas = 18,
	TamanoChispa = 0.5,
	ColorChispas = Color3.fromRGB(255, 220, 120),
	-- Distancia (studs) a la que alcanza al primero, y de un rival al siguiente.
	Alcance = 150,
	AlcanceRebote = 70,
	Velocidad = 130,
	Arriba = 45,
	Frenado = 0.5,
	SinControl = 0.8,
	Tamano = 3.5,
	Color = Color3.fromRGB(175, 180, 190),
}

-- Caldero: un escudo que bloquea un solo golpe y se rompe. Mientras no te
-- peguen, dura hasta el final de la carrera.
local Caldero = {
	Nombre = "Caldero",
	-- Diámetro (studs): cuelga atrás de la carreta, chico para no tapar.
	Tamano = 2.2,
	Color = Color3.fromRGB(45, 45, 50),
	-- Segundos que duran los pedazos al romperse.
	DuracionPedazos = 1,
}

local ConfiguracionPoderes = {
	-- Interruptor general: false = no hay cajas ni poderes.
	Activados = true,
	-- Orden en que se muestran (y se prueban).
	Lista = table.freeze({
		"Rebuzno", "Penon", "Pulgas", "Globo", "Bostezo", "Gorra",
		"Batazo", "MaxSpeed", "Varilla", "Johnatan", "Tapa", "Caldero", "Vive200", "Vacio", "Doom",
	}),
	Fuertes = Fuertes,
	Equilibrio = table.freeze(Equilibrio),
	Cajas = table.freeze(Cajas),
	Pesos = table.freeze(Pesos),
	Rebuzno = table.freeze(Rebuzno),
	Penon = table.freeze(Penon),
	Pulgas = table.freeze(Pulgas),
	Globo = table.freeze(Globo),
	Bostezo = table.freeze(Bostezo),
	Gorra = table.freeze(Gorra),
	Batazo = table.freeze(Batazo),
	MaxSpeed = table.freeze(MaxSpeed),
	Varilla = table.freeze(Varilla),
	Johnatan = table.freeze(Johnatan),
	Tapa = table.freeze(Tapa),
	Vive200 = table.freeze(Vive200),
	Vacio = table.freeze(Vacio),
	Doom = table.freeze(Doom),
	Caldero = table.freeze(Caldero),
}

return table.freeze(ConfiguracionPoderes)
