--!strict
-- ConfiguracionPoderes
-- Las cajas de poderes de la pista y los 10 poderes. Todo lo ajustable está aquí.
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
-- Quien va atrás recibe los mejores (pulgas contra el primero y alfalfa para el
-- súper turbo); quien va adelante, sobre todo los de defensa y empujón.
local Pesos = {
	-- El poncho (defensa) sale más adelante; el bostezo (frena a los de
	-- alrededor), más atrás.
	-- El bate sale poco adelante (el primero no tiene a quién pegarle) y más
	-- en el medio, donde siempre hay alguien justo adelante.
	-- El pique sale más en el medio, donde casi siempre hay rivales cerca.
	-- Poco: cada pique pone toda la carrera en cámara lenta un rato.
	-- El triple acierto (un turbo que hay que ganarse) sale más atrás, donde
	-- más falta hace.
	Adelante = table.freeze({ Rebuzno = 35, Herradura = 20, Globo = 20, Pulgas = 5, Alfalfa = 5, Bostezo = 5, Poncho = 10, Bate = 5, Pique = 4, TripleAcierto = 5 }),
	Medio = table.freeze({ Rebuzno = 20, Herradura = 25, Globo = 15, Pulgas = 15, Alfalfa = 10, Bostezo = 10, Poncho = 5, Bate = 15, Pique = 6, TripleAcierto = 10 }),
	Atras = table.freeze({ Rebuzno = 10, Herradura = 20, Globo = 10, Pulgas = 20, Alfalfa = 20, Bostezo = 15, Poncho = 5, Bate = 10, Pique = 5, TripleAcierto = 15 }),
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

-- Herradura bumerán: vuela hasta el corredor de adelante más cercano, lo lanza
-- por el aire y lo frena; después vuelve hacia ti (solo adorno).
-- Si vas primero, se la lanza al que viene detrás.
local Herradura = {
	Nombre = "Herradura bumerán",
	-- Studs/s a los que vuela (para saber cuánto tarda en llegar).
	Velocidad = 120,
	-- Si el objetivo está más lejos que esto, no lo alcanza.
	Alcance = 250,
	-- Studs/s hacia arriba con que lanza al golpeado.
	Arriba = 55,
	-- Qué parte de su velocidad horizontal le quita (0,7 = el 70 %).
	Frenado = 0.7,
	SinControl = 1,
	-- Tamaño de la herradura que se ve volar (studs).
	Tamano = 2,
	Color = Color3.fromRGB(190, 190, 200),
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
	SinControl = 0.9,
	-- El globo que se ve sobre la mulita (diámetro, en studs).
	TamanoGlobo = 5,
	Color = Color3.fromRGB(255, 120, 180),
}

-- Alfalfa cósmica: llena la estamina y, durante unos segundos, abre la
-- posibilidad del súper turbo (tres galopes perfectos seguidos).
-- La duración debe alcanzar para tres galopes: cada uno tarda anillo (1 s) +
-- turbo (1,5 s) + espera (1,5 s). La prueba de ReglasSuperTurbo lo comprueba.
local Alfalfa = {
	Nombre = "Alfalfa cósmica",
	Duracion = 14,
	Particulas = 20,
	Color = Color3.fromRGB(150, 255, 120),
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

-- Poncho giratorio: un poncho gira alrededor de tu mulita como un remolino y,
-- mientras gira, ningún poder te toca (rebuzno, herradura, pulgas ni bostezo).
local Poncho = {
	Nombre = "Poncho giratorio",
	Duracion = 4,
	-- Ancho del poncho (el disco que gira) y vueltas por segundo.
	Tamano = 7,
	VueltasPorSegundo = 1.5,
	Color = Color3.fromRGB(200, 60, 50),
}

-- Bate absurdo: de tu mulita sale un bate de madera gigante que se estira
-- como un telescopio hasta la mulita que va justo adelante y la manda a volar
-- ("¡PLONK!"). Cae enseguida sobre la pista y sigue corriendo: el golpe le
-- quita parte de la velocidad, no la saca de la carrera. Si vas primero o el de
-- adelante está muy lejos, el bate le pega al aire.
local Bate = {
	Nombre = "Bate absurdo",
	-- Hasta dónde se estira el bate (studs). Más lejos, no llega.
	Alcance = 60,
	-- Studs/s hacia arriba con que sale volando. El salto (unos 9 studs, más
	-- el alto de la mulita) debe quedar debajo de la barrera de los muros
	-- (ReglasPoderes.prueba lo comprueba), para que caiga dentro de la pista.
	Arriba = 60,
	-- Qué parte de su velocidad horizontal le quita (0,5 = la mitad).
	Frenado = 0.5,
	-- Segundos sin manejar (casi lo que dura el vuelo): vuelve pronto.
	SinControl = 0.9,
	-- Segundos que tarda el bate en estirarse hasta el golpeado (el golpe
	-- llega al final), y lo que tarda en encogerse y desaparecer.
	Estirarse = 0.25,
	Encogerse = 0.35,
	-- Grosor del bate (studs) y lo que mide al salir, antes de estirarse.
	Grosor = 1.6,
	LargoInicial = 5,
	Color = Color3.fromRGB(200, 150, 90),
	-- El cartelito sobre el golpeado.
	TextoGolpe = "¡PLONK!",
	DuracionCartel = 1.2,
}

-- ¡Pique!: reta a hasta 3 rivales cercanos a un duelo de flechas (los
-- números del duelo están en ConfiguracionDuelo.Pique). Si no hay nadie cerca,
-- no se gasta.
local Pique = {
	Nombre = "¡Pique!",
	Color = Color3.fromRGB(255, 120, 60),
}

-- Triple acierto: tres pruebas de reflejos seguidas. En cada una una aguja
-- gira en un dial y hay que apretar el botón del poder (E, X del mando o
-- PODER en el celular) cuando pasa por la zona marcada. Cada prueba tiene la
-- zona más chica y la aguja más rápida. Cuantos más aciertos, más turbo; fallar
-- una no corta las siguientes. Mientras tanto se sigue manejando.
-- El servidor juzga cada toque (ReglasTripleAcierto) con margen por el lag.
local TripleAcierto = {
	Nombre = "Triple acierto",
	-- Segundos entre usar el poder y que empiece a girar la primera aguja
	-- (para ver el dial antes), y entre una prueba y la siguiente.
	Aviso = 0.8,
	Pausa = 0.45,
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
	-- Con 3 es el "brutal": además se ve como súper turbo (estela arcoíris).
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

local ConfiguracionPoderes = {
	-- Interruptor general: false = no hay cajas ni poderes.
	Activados = true,
	-- Orden en que se muestran (y se prueban).
	Lista = table.freeze({ "Rebuzno", "Herradura", "Pulgas", "Globo", "Alfalfa", "Bostezo", "Poncho", "Bate", "Pique", "TripleAcierto" }),
	Cajas = table.freeze(Cajas),
	Pesos = table.freeze(Pesos),
	Rebuzno = table.freeze(Rebuzno),
	Herradura = table.freeze(Herradura),
	Pulgas = table.freeze(Pulgas),
	Globo = table.freeze(Globo),
	Alfalfa = table.freeze(Alfalfa),
	Bostezo = table.freeze(Bostezo),
	Poncho = table.freeze(Poncho),
	Bate = table.freeze(Bate),
	Pique = table.freeze(Pique),
	TripleAcierto = table.freeze(TripleAcierto),
}

return table.freeze(ConfiguracionPoderes)
