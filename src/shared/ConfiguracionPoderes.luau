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
	-- Equilibrio: los poderes fuertes (peñón, batazo, martillo, tapa de olla,
	-- pulgas y MaxSpeed) salen mucho más atrás y casi nada adelante; adelante
	-- salen sobre todo los de defensa (gorra, caldero) y la varilla, que se
	-- deja para los que vienen detrás.
	-- El batazo sale poco adelante (el primero no tiene a quién perseguir).
	-- El pique sale más en el medio, donde casi siempre hay rivales cerca.
	-- Poco: cada pique pone toda la carrera en cámara lenta un rato.
	Adelante = table.freeze({
		Rebuzno = 20, Penon = 8, Pulgas = 2, Globo = 15, Bostezo = 5, Gorra = 12,
		Batazo = 2, Pique = 4, MaxSpeed = 2, Varilla = 18, Martillo = 3, Tapa = 3, Caldero = 15,
	}),
	Medio = table.freeze({
		Rebuzno = 12, Penon = 14, Pulgas = 8, Globo = 10, Bostezo = 8, Gorra = 6,
		Batazo = 10, Pique = 6, MaxSpeed = 8, Varilla = 10, Martillo = 8, Tapa = 10, Caldero = 8,
	}),
	Atras = table.freeze({
		Rebuzno = 5, Penon = 12, Pulgas = 14, Globo = 6, Bostezo = 8, Gorra = 4,
		Batazo = 14, Pique = 4, MaxSpeed = 16, Varilla = 3, Martillo = 12, Tapa = 14, Caldero = 4,
	}),
}

-- Los poderes fuertes (para el equilibrio y la prueba).
local Fuertes = table.freeze({ "Penon", "Batazo", "Martillo", "Tapa", "Pulgas", "MaxSpeed" })

-- Equilibrio entre golpes.
local Equilibrio = {
	-- Después de salir volando por un golpe, segundos (contados desde que
	-- vuelve el control) en que ningún golpe más te toca: nadie queda tumbado
	-- en cadena.
	ProteccionTrasGolpe = 1.5,
	-- Cuántos ataques grandes (peñón rodando, batazo persiguiendo, tapa
	-- volando, martillo por caer) puede haber a la vez en la carrera. Si ya
	-- están todos, el poder no se gasta: queda guardado para después.
	AtaquesGrandesMaximos = 3,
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

-- Batazo: sale un muñeco de madera con un bate que persigue al rival de
-- adelante. Al alcanzarlo suenan tres golpes de aviso ("¡TOC! ¡TOC!") y en el
-- tercero lo manda a volar. Se esquiva apretando el botón del poder justo en
-- el tercer golpe. Si vas primero, no hay a quién perseguir: no se gasta.
local Batazo = {
	Nombre = "Batazo",
	-- Studs/s que el muñeco corre más rápido que su objetivo, y velocidad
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
	-- El muñeco: alto (studs) y colores.
	Alto = 4,
	ColorMadera = Color3.fromRGB(180, 130, 80),
	ColorBate = Color3.fromRGB(120, 80, 45),
	TextoGolpe = "¡PLONK!",
	TextoEsquiva = "¡ESQUIVADO!",
	DuracionCartel = 1.2,
}

-- ¡Pique!: reta a hasta 3 rivales cercanos a un duelo de flechas (los
-- números del duelo están en ConfiguracionDuelo.Pique). Si no hay nadie cerca,
-- no se gasta.
local Pique = {
	Nombre = "¡Pique!",
	Color = Color3.fromRGB(255, 120, 60),
}

-- MaxSpeed: una lata de energizante. Al tomarla salen tres pruebas de tiempo
-- seguidas, sin pausa (es el viejo "Triple acierto"): en cada una una aguja
-- gira en un dial y hay que apretar el botón del poder (E, X del mando o
-- PODER en el celular) cuando pasa por la zona marcada. Cada prueba tiene la
-- zona más chica y la aguja más rápida. Cuantos más aciertos, más turbo; con
-- los tres, el súper turbo completo. Fallar una no corta las siguientes.
-- Mientras tanto se sigue manejando.
-- El servidor juzga cada toque (ReglasTripleAcierto) con margen por el lag.
local MaxSpeed = {
	Nombre = "MaxSpeed",
	-- Segundos entre usar el poder y que empiece a girar la primera aguja
	-- (para ver el dial antes), y entre una prueba y la siguiente (sin pausa).
	Aviso = 0.8,
	Pausa = 0,
	-- Las tres pruebas, de la más fácil a la de reflejos extremos:
	--   Ancho: ancho de la zona marcada (grados del dial);
	--   Velocidad: grados por segundo que gira la aguja;
	--   Vueltas: cuántas vueltas da antes de cerrarse (si no apretaste, es
	--   un fallo). La zona siempre queda dentro de la primera vuelta.
	Pruebas = table.freeze({
		table.freeze({ Ancho = 70, Velocidad = 220, Vueltas = 1.25 }),
		table.freeze({ Ancho = 42, Velocidad = 360, Vueltas = 1.25 }),
		table.freeze({ Ancho = 20, Velocidad = 560, Vueltas = 1 }),
	}),
	-- Dónde puede caer el centro de la zona (grados desde arriba, en el
	-- sentido del reloj): nunca pegado al arranque de la aguja.
	CentroDesde = 80,
	CentroHasta = 300,
	-- Margen por lag (como el duelo): el cliente dice cuándo apretó y el
	-- servidor lo acepta hasta este atraso (su ping, entre los dos topes).
	MargenLagMinimo = 0.05,
	MargenLagMaximo = 0.15,
	-- Premio según los aciertos: turbo extra (studs/s) y segundos.
	-- Con 3 es el súper turbo completo (estela arcoíris).
	Premios = table.freeze({
		table.freeze({ Extra = 15, Duracion = 1.5 }),
		table.freeze({ Extra = 30, Duracion = 2.2 }),
		table.freeze({ Extra = 55, Duracion = 3.2 }),
	}),
	-- Probabilidad de que una IA acierte cada prueba, según su dificultad.
	IA = table.freeze({
		Facil = table.freeze({ 0.6, 0.3, 0.08 }),
		Normal = table.freeze({ 0.8, 0.55, 0.25 }),
		Dificil = table.freeze({ 0.95, 0.8, 0.5 }),
	}),
	-- Violeta y dorado: no se confunde con el anillo verde del galope ni con
	-- el arcoíris del súper turbo.
	Color = Color3.fromRGB(170, 90, 255),
	ColorZona = Color3.fromRGB(255, 205, 60),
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

-- Martillo del Trueno: un martillo enorme sube sobre tu mulita y golpea el
-- piso: tumba a los rivales cercanos. Antes de caer avisa con un círculo en el
-- piso y un trueno, para que los demás alcancen a alejarse.
local Martillo = {
	Nombre = "Martillo del Trueno",
	Radio = 28,
	-- Segundos entre el aviso y el golpe.
	Aviso = 0.9,
	-- El golpe: hacia arriba, qué parte de su velocidad le quita y sin control.
	Arriba = 50,
	Frenado = 0.6,
	SinControl = 0.8,
	Color = Color3.fromRGB(255, 230, 90),
	ColorMango = Color3.fromRGB(120, 80, 45),
	ColorCabeza = Color3.fromRGB(150, 150, 165),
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
		"Batazo", "Pique", "MaxSpeed", "Varilla", "Martillo", "Tapa", "Caldero",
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
	Pique = table.freeze(Pique),
	MaxSpeed = table.freeze(MaxSpeed),
	Varilla = table.freeze(Varilla),
	Martillo = table.freeze(Martillo),
	Tapa = table.freeze(Tapa),
	Caldero = table.freeze(Caldero),
}

return table.freeze(ConfiguracionPoderes)
