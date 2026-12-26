--!strict
-- ConfiguracionPoderes
-- Las cajas de poderes de la pista y los 5 poderes. Todo lo ajustable está aquí.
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
	Adelante = table.freeze({ Rebuzno = 35, Herradura = 20, Globo = 20, Pulgas = 5, Alfalfa = 5, Bostezo = 5, Poncho = 10 }),
	Medio = table.freeze({ Rebuzno = 20, Herradura = 25, Globo = 15, Pulgas = 15, Alfalfa = 10, Bostezo = 10, Poncho = 5 }),
	Atras = table.freeze({ Rebuzno = 10, Herradura = 20, Globo = 10, Pulgas = 20, Alfalfa = 20, Bostezo = 15, Poncho = 5 }),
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

local ConfiguracionPoderes = {
	-- Interruptor general: false = no hay cajas ni poderes.
	Activados = true,
	-- Orden en que se muestran (y se prueban).
	Lista = table.freeze({ "Rebuzno", "Herradura", "Pulgas", "Globo", "Alfalfa", "Bostezo", "Poncho" }),
	Cajas = table.freeze(Cajas),
	Pesos = table.freeze(Pesos),
	Rebuzno = table.freeze(Rebuzno),
	Herradura = table.freeze(Herradura),
	Pulgas = table.freeze(Pulgas),
	Globo = table.freeze(Globo),
	Alfalfa = table.freeze(Alfalfa),
	Bostezo = table.freeze(Bostezo),
	Poncho = table.freeze(Poncho),
}

return table.freeze(ConfiguracionPoderes)
