--!strict
-- ConfiguracionSensacion
-- La sensación de velocidad en TU pantalla: cuanto más rápido vas, más se
-- abre el campo de visión, más líneas de viento pasan, más polvo levantan
-- los cascos y más fuerte suenan. El súper turbo se siente distinto a todo
-- (líneas de colores, más abiertas y más densas).
-- Solo es imagen y sonido: no cambia nada del juego.
-- Respeta las opciones: con "efectos reducidos" no hay líneas ni polvo y el
-- campo de visión casi no cambia; la opción "Cámara" achica el cambio del
-- campo de visión; en calidad Baja no hay partículas (y en Media, la mitad).
-- Sin destellos: nada brilla (LightEmission 0), todo entra y sale de a poco
-- y los colores del súper turbo dan una vuelta cada 4 segundos o más.

local ConfiguracionSensacion = {
	-- Desde qué parte de la velocidad máxima empieza a notarse (0,5 = la
	-- mitad) y en cuál llega a lo más fuerte (1 = la máxima normal; con
	-- turbo se pasa, y eso es el "más" del turbo).
	Desde = 0.5,
	Hasta = 1.3,

	-- Campo de visión: grados que se suman a lo que ya pone la cámara (normal,
	-- turbo o súper turbo), según la velocidad.
	CampoExtra = 7,
	CampoExtraSuperTurbo = 10,
	-- El total nunca pasa de esto (más abierto marea).
	CampoMaximo = 110,

	-- Líneas de viento: partículas finas y estiradas que pasan junto a la
	-- cámara. Cuántas por segundo a toda velocidad, y en el súper turbo.
	Lineas = 45,
	LineasSuperTurbo = 90,
	-- A qué distancia de la cámara nacen (studs hacia adelante) y el tamaño
	-- de la caja donde nacen (ancho, alto).
	DistanciaLineas = 30,
	AnchoLineas = 34,
	AltoLineas = 16,
	-- Cuánto viven, su grosor y cuánto se estiran.
	VidaLineas = 0.35,
	GrosorLineas = 0.12,
	LargoLineas = 3.5,
	-- Casi transparentes: acompañan sin tapar la pista.
	TransparenciaLineas = 0.55,
	ColorLineas = Color3.fromRGB(240, 245, 255),
	-- En el súper turbo: colores que corren despacio (una vuelta cada
	-- PeriodoColor segundos).
	PeriodoColor = 4,
	SaturacionSuperTurbo = 0.45,

	-- Polvo de los cascos (solo tu mulita, cuando toca el suelo).
	Polvo = 18,
	PolvoSuperTurbo = 28,
	ColorPolvo = Color3.fromRGB(205, 185, 150),

	-- En calidad Media, las partículas se multiplican por esto.
	FactorMedia = 0.5,

	-- Cascos: a toda velocidad (con turbo) suenan hasta esta proporción más
	-- fuerte y más rápido que a la máxima normal.
	CascosVolumenTurbo = 1.35,
	CascosVelocidadTurbo = 0.25,
}

return table.freeze(ConfiguracionSensacion)
