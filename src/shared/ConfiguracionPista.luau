--!strict
-- ConfiguracionPista
-- Todos los números de la pista de prueba: su forma, sus medidas, dónde están los
-- checkpoints, la parrilla de salida y el lobby.
-- La pista se construye por código (ver ConstruirPista) a partir de estos datos:
-- así, para cambiar una curva, basta con mover un punto aquí.
--
-- Cómo leer los puntos: son el centro del camino, en orden de carrera, y el
-- último se une con el primero (circuito cerrado). X = derecha, Z = atrás
-- (en Roblox "adelante" es -Z) e Y = altura. Entre dos puntos seguidos hay un
-- "segmento": el segmento 1 va del punto 1 al 2, y así.

-- Un lugar dentro de la pista: un segmento y qué fracción de su largo
-- (0 = al principio, 0,5 = a la mitad, 1 = al final).
type LugarEnPista = {
	Segmento: number,
	Fraccion: number,
}

local function lugar(segmento: number, fraccion: number): LugarEnPista
	return table.freeze({ Segmento = segmento, Fraccion = fraccion })
end

-- Vista desde arriba (la flecha es el sentido de carrera):
--
--        3 ─── 4 ─── 5
--      ╱               ╲
--     2                 6
--     ↑                 7    ← empieza la subida
--     │                 8    ← meseta arriba
--     │ (largada)       9    ← empieza la bajada
--     1                 10
--      ╲                11
--       15             ╱
--        14 ── 13 ── 12
local Puntos = table.freeze({
	Vector3.new(0, 0, 100), -- 1: recta principal
	Vector3.new(0, 0, -100), -- 2
	Vector3.new(40, 0, -160), -- 3: curva norte
	Vector3.new(120, 0, -180), -- 4
	Vector3.new(200, 0, -160), -- 5
	Vector3.new(240, 0, -100), -- 6
	Vector3.new(240, 0, -60), -- 7: pie de la rampa
	Vector3.new(240, 15, 20), -- 8: arriba de la rampa (15 studs de alto)
	Vector3.new(240, 15, 60), -- 9: fin de la meseta, empieza la bajada
	Vector3.new(240, 0, 160), -- 10: pie de la bajada
	Vector3.new(240, 0, 200), -- 11
	Vector3.new(200, 0, 260), -- 12: curva sur
	Vector3.new(120, 0, 280), -- 13
	Vector3.new(40, 0, 260), -- 14
	Vector3.new(0, 0, 200), -- 15
})

local ConfiguracionPista = {
	-- Toda la pista se levanta a esta altura. Así, caerse del borde es caer de
	-- verdad (y reaparecer), en vez de aterrizar en el suelo y cortar camino.
	Origen = Vector3.new(0, 100, 0),

	Puntos = Puntos,

	-- Medidas del camino, en studs.
	-- Ancho para 8 mulitas: dos filas de 4 caben con margen para adelantar.
	Ancho = 40,
	Grosor = 2,
	-- Cada tramo se alarga un poco para que no queden rendijas entre tramos.
	Solape = 1,
	-- En las curvas planas ponemos un disco para tapar el hueco entre tramos.
	-- Es un poco más ancho que el camino para cubrir la esquina de afuera.
	FactorDiscoCurva = 1.15,

	-- Muros a los costados: bajos para que se vea la pista, altos para frenar
	-- a una mulita (que mide 4).
	AlturaMuro = 4,
	GrosorMuro = 2,

	-- Checkpoints en orden de carrera. El PRIMERO es la línea de salida y meta.
	-- Hay uno en cada curva y en la colina: así, cortar camino salteándose
	-- una parte de la pista hace que la vuelta no cuente.
	Checkpoints = table.freeze({
		lugar(1, 0.3), -- línea de salida/meta
		lugar(2, 0.5), -- entrada curva norte
		lugar(4, 0.5), -- salida curva norte
		lugar(6, 0.5), -- antes de la rampa
		lugar(8, 0.5), -- meseta
		lugar(10, 0.5), -- después de la bajada
		lugar(12, 0.5), -- curva sur
		lugar(14, 0.5), -- salida curva sur
	}),
	-- Los checkpoints son "paredes invisibles" que hay que cruzar.
	-- Más altas que una mulita en el aire y un poco más anchas que el camino.
	AlturaCheckpoint = 20,
	MargenCheckpoint = 4,
	-- Mientras probamos, se ven como paredes casi transparentes. Pon false para
	-- esconderlos.
	MostrarCheckpoints = true,
	TransparenciaCheckpoint = 0.85,
	-- Grosor (a lo largo del camino) y alto de la franja blanca de la línea de salida.
	GrosorLinea = 3,
	AltoLinea = 0.2,

	-- Parrilla de salida: 8 lugares en dos columnas, detrás de la línea.
	Parrilla = table.freeze({
		Lugares = 8,
		-- Distancia del centro del camino a cada columna.
		SeparacionLateral = 8,
		-- Distancia entre filas (una mulita mide 6 de largo).
		SeparacionFilas = 12,
		-- Distancia de la línea a la primera fila.
		DistanciaPrimeraFila = 8,
		-- Altura sobre el camino a la que aparece (cae suave, sin enterrarse).
		AlturaAparicion = 3,
	}),

	-- Dónde reaparece quien se cae o queda atrapado: un poco después de su último
	-- checkpoint, mirando hacia adelante.
	Reaparicion = table.freeze({
		AdelantoCheckpoint = 6,
		-- Cada lugar de salida reaparece corrido hacia un costado, para que dos
		-- jugadores que caen a la vez no aparezcan uno dentro del otro.
		SeparacionLateral = 4,
		AlturaAparicion = 3,
	}),

	-- Si una mulita baja esta cantidad de studs por debajo del Origen, se cayó.
	AlturaCaida = 25,

	-- Lobby: una plataforma al costado de la pista donde se espera la carrera.
	Lobby = table.freeze({
		-- Centro de la plataforma, relativo al Origen.
		Centro = Vector3.new(-160, 0, 50),
		-- Ancho y largo de la plataforma.
		Ancho = 100,
		Largo = 100,
		-- Lugares de aparición en filas. Más que los 8 de la carrera: con más
		-- jugadores en el servidor, los que esperan también necesitan lugar.
		Lugares = 16,
		Columnas = 4,
		Separacion = 12,
		AlturaAparicion = 3,
	}),

	-- Colores.
	ColorCamino = Color3.fromRGB(90, 90, 95),
	ColorMuro = Color3.fromRGB(200, 60, 50),
	ColorLinea = Color3.fromRGB(255, 255, 255),
	ColorCheckpoint = Color3.fromRGB(80, 160, 255),
	ColorLobby = Color3.fromRGB(110, 150, 80),
}

return table.freeze(ConfiguracionPista)
