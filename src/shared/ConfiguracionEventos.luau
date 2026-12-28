--!strict
-- ConfiguracionEventos
-- Lo que pasa en la carrera sin que nadie use un poder:
--   - el meteorito (un evento al azar, como mucho uno por carrera);
--   - el rebufo (ir detrás de un rival da un pequeño impulso);
--   - el tramo final (la última vuelta: aviso grande y música más rápida).
-- Lo decide el servidor (ControlMeteorito, ControlRebufo, Partida); los
-- clientes solo lo dibujan y lo hacen sonar.

local ConfiguracionEventos = {}

-- ── Meteorito ───────────────────────────────────────────────────────────────
-- Cae una vez por carrera, en un momento al azar entre DesdeFraccion y
-- HastaFraccion de la carrera (contada con el que va primero). Nunca durante
-- un duelo: si hay uno, espera a que termine (y un rato más).
-- Apunta a donde va a estar un corredor al azar dentro de Aviso segundos
-- (siguiendo la línea central de la pista a su velocidad): una sombra y un
-- círculo avisan dónde cae y le dan tiempo a esquivarlo. Quien esté adentro del círculo al caer sale volando. Queda un
-- cráter con borde que sirve de rampa y después desaparece.
ConfiguracionEventos.Meteorito = table.freeze({
	Activado = true,
	DesdeFraccion = 0.2,
	HastaFraccion = 0.85,
	-- Segundos desde que aparecen la sombra y el círculo hasta que cae.
	Aviso = 2,
	-- Después de un duelo, segundos de espera antes de poder caer.
	EsperaTrasDuelo = 3,
	-- Radio del círculo (studs): quien esté adentro al caer sale volando. El
	-- camino mide 40 de ancho: con 12 se puede esquivar por un costado.
	Radio = 12,
	-- Alto máximo (studs) sobre el piso del círculo para que cuente: quien
	-- pasa saltando muy alto se salva.
	Alto = 8,
	-- De qué altura cae (studs sobre el piso).
	AlturaCaida = 160,
	-- Tamaño de la roca (diámetro).
	Tamano = 7,
	-- El golpe (igual que los de los poderes: ver ReglasPoderes.golpe).
	Arriba = 65,
	Frenado = 0.6,
	SinControl = 0.8,
	-- El cráter: un borde redondo de tierra, con rampa por fuera y por
	-- dentro, para saltar desde cualquier lado.
	RadioCrater = 12,
	AltoBorde = 2.2,
	AnchoBorde = 9,
	Tramos = 12,
	-- Segundos que dura el cráter y lo que tarda en desaparecer.
	DuracionCrater = 10,
	Desaparecer = 1,
	-- Colores (sin brillo: nada de destellos).
	ColorRoca = Color3.fromRGB(90, 70, 60),
	ColorSombra = Color3.fromRGB(20, 15, 15),
	ColorCirculo = Color3.fromRGB(230, 70, 40),
	ColorCrater = Color3.fromRGB(110, 85, 65),
	ColorFondo = Color3.fromRGB(60, 45, 35),
})

-- ── Rebufo ──────────────────────────────────────────────────────────────────
-- Ir justo detrás de un rival (en su "bolsa de aire") un rato carga el rebufo;
-- cargado, das un poco más de velocidad para pasarlo. Al salir de atrás dura
-- un momento más (para completar la pasada).
-- Es chico a propósito: ayuda a alcanzar, pero no reemplaza al galope.
ConfiguracionEventos.Rebufo = table.freeze({
	Activado = true,
	-- Studs/s de más con el rebufo (la máxima normal es 45).
	VelocidadExtra = 6,
	-- El rival tiene que estar delante entre estas distancias (studs)…
	DistanciaMinima = 4,
	DistanciaMaxima = 28,
	-- …y casi en tu línea: a lo sumo este corrimiento de costado (studs).
	Costado = 4,
	-- Los dos tienen que ir rápido (studs/s) y en la misma dirección (coseno
	-- del ángulo entre las dos direcciones: 0,8 ≈ 37 grados).
	VelocidadMinima = 25,
	MismaDireccion = 0.8,
	-- Segundos detrás que hacen falta para cargarlo.
	TiempoCarga = 0.8,
	-- Segundos que dura después de salir de atrás.
	Duracion = 1.2,
	-- Cada cuántos segundos lo revisa el servidor (no hace falta en cada
	-- cuadro).
	Intervalo = 0.1,
	-- La validación de velocidad lo acepta este rato más después de que se
	-- termina (mientras la mulita frena hasta su máxima normal).
	Gracia = 1.5,
})

-- ── Tramo final ─────────────────────────────────────────────────────────────
-- La última vuelta (o, si la pista se corre en una sola vuelta, su último
-- tercio): un aviso grande y la música un poco más rápida.
ConfiguracionEventos.TramoFinal = table.freeze({
	-- En una carrera de una sola vuelta, desde qué parte empieza.
	FraccionUnaVuelta = 2 / 3,
	TextoUltimaVuelta = "¡ÚLTIMA VUELTA!",
	TextoRectaFinal = "¡TRAMO FINAL!",
	-- Segundos que se ve el aviso (entra, queda y se va suave).
	DuracionAviso = 2.5,
	Entrada = 0.35,
	Salida = 0.5,
	-- Velocidad de la música (1 = normal) y lo que tarda en cambiar.
	VelocidadMusica = 1.12,
	TransicionMusica = 1.5,
	ColorTexto = Color3.fromRGB(255, 225, 90),
})

return table.freeze(ConfiguracionEventos)
