--!strict
-- ConfiguracionGraficos
-- La calidad gráfica que cada jugador elige en Opciones: Alta, Media, Baja o
-- Automática (baja de nivel sola si el juego va lento y vuelve a subir si va
-- sobrado).
--
-- Solo cambia cómo se DIBUJA en tu pantalla, nunca qué hay en el juego: los
-- muros, los árboles, los obstáculos, las cajas y los otros corredores se ven
-- siempre (si no, alguien podría bajar la calidad para ver a través de
-- algo). Lo que cambia: hasta qué distancia se animan los carromulas y se
-- ven sus detalles chicos (ojos, banderines, manos…), las sombras y los
-- efectos de pantalla que no informan nada (brillo, rayos de sol,
-- desenfoque).

export type Nivel = {
	-- Hasta dónde (studs desde la cámara) se mece la carreta y se anima la
	-- mulita. Más lejos quedan quietas: no se nota y ahorra trabajo.
	DistanciaAnimar: number,
	-- Hasta dónde giran las ruedas.
	DistanciaRuedas: number,
	-- Hasta dónde se ven las piezas chicas de cada carromula.
	DistanciaDetalle: number,
	-- Sombras de los carromulas (que se mueven: las sombras que se mueven se
	-- vuelven a dibujar en cada cuadro).
	SombrasCarromulas: boolean,
	-- Sombras del paisaje y de los arbustos de los muros.
	SombrasPaisaje: boolean,
	-- Todas las sombras (la del sol). En Baja no hay ninguna.
	Sombras: boolean,
	-- Efectos de pantalla decorativos (por nombre, en Lighting).
	Bloom: boolean,
	SunRays: boolean,
	DepthOfField: boolean,
	-- Polvo y estrellitas de los golpes y aterrizajes.
	Particulas: boolean,
}

local function nivel(n: Nivel): Nivel
	return table.freeze(n)
end

local ConfiguracionGraficos = {
	-- De mejor a peor: la automática baja de a un paso por esta lista.
	Orden = table.freeze({ "Alta", "Media", "Baja" }),
	Niveles = table.freeze({
		Alta = nivel({
			DistanciaAnimar = 140,
			DistanciaRuedas = 70,
			DistanciaDetalle = 90,
			SombrasCarromulas = true,
			SombrasPaisaje = true,
			Sombras = true,
			Bloom = true,
			SunRays = true,
			DepthOfField = true,
			Particulas = true,
		}),
		Media = nivel({
			DistanciaAnimar = 90,
			DistanciaRuedas = 45,
			DistanciaDetalle = 55,
			SombrasCarromulas = false,
			SombrasPaisaje = true,
			Sombras = true,
			Bloom = true,
			SunRays = false,
			DepthOfField = false,
			Particulas = true,
		}),
		Baja = nivel({
			DistanciaAnimar = 50,
			DistanciaRuedas = 25,
			DistanciaDetalle = 30,
			SombrasCarromulas = false,
			SombrasPaisaje = false,
			Sombras = false,
			Bloom = false,
			SunRays = false,
			DepthOfField = false,
			Particulas = false,
		}),
	}),

	-- Una pieza de un carromula es "detalle" si su diagonal mide menos que
	-- esto (studs): ojos, orejas por dentro, banderines, rayos, manos…
	TamanoDetalle = 1.2,
	-- Las carpetas de un carromula que son todo detalle.
	CarpetasDetalle = table.freeze({ "Adornos" }),
	-- Margen (grados) fuera del borde de la pantalla en el que se sigue
	-- animando: así no se ve "despertar" a uno que entra por el costado.
	MargenPantalla = 20,

	-- Automática.
	Automatica = table.freeze({
		-- Nivel con el que empieza.
		Inicial = "Alta",
		-- Si los cuadros por segundo quedan debajo de esto durante
		-- SegundosParaBajar, baja un nivel. Debajo de 30: muchos celulares
		-- van a 30 cuadros/s fijos (por ajuste o por batería) y se ven bien;
		-- no hay que castigarlos bajando la calidad.
		BajarDebajoDe = 27,
		SegundosParaBajar = 4,
		-- Si quedan arriba de esto durante SegundosParaSubir, sube un nivel
		-- (más lento que bajar, para no saltar de un nivel a otro).
		SubirArribaDe = 50,
		SegundosParaSubir = 15,
	}),

	-- Contador de cuadros por segundo (opcional, apagado al empezar).
	ContadorFps = table.freeze({
		-- Cada cuánto se actualiza el número (segundos).
		Cada = 0.5,
	}),
}

return table.freeze(ConfiguracionGraficos)
