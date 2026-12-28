--!strict
-- ConfiguracionPista
-- Las 6 pistas (cada una con su forma y su tema) y lo que comparten: medidas del
-- camino, checkpoints, la parrilla de salida y el lobby.
-- La pista se construye por código (ver ConstruirPista) a partir de estos datos:
-- así, para cambiar una curva, basta con mover un punto aquí.
--
-- Cómo leer los puntos: son el centro del camino, en orden de carrera, y el
-- último se une con el primero (circuito cerrado). X = derecha, Z = atrás
-- (en Roblox "adelante" es -Z) e Y = altura. Entre dos puntos seguidos hay un
-- "segmento": el segmento 1 va del punto 1 al 2, y así.
--
-- Regla para subidas y bajadas: la pendiente solo puede cambiar en una RECTA
-- (el segmento de antes y el de después van en la misma dirección vista desde
-- arriba), y las curvas tienen que ser planas a los dos lados. Si una curva y
-- un cambio de pendiente caen en el mismo punto, queda un agujero en la esquina
-- de afuera (ahí no se puede poner el disco que tapa las curvas: sobresaldría).
-- Además, la curva de arriba de una subida taparía la subida con su disco: las
-- curvas van al pie de las pendientes, no arriba. La prueba de pistas lo revisa.

-- Un lugar dentro de la pista: un segmento y qué fracción de su largo
-- (0 = al principio, 0,5 = a la mitad, 1 = al final).
type LugarEnPista = {
	Segmento: number,
	Fraccion: number,
}

local function lugar(segmento: number, fraccion: number): LugarEnPista
	return table.freeze({ Segmento = segmento, Fraccion = fraccion })
end

-- Una fila de cajas de poderes: en el segmento dado, a esa fracción.
type FilaCajas = {
	Tramo: number,
	Fraccion: number,
}

local function fila(tramo: number, fraccion: number): FilaCajas
	return table.freeze({ Tramo = tramo, Fraccion = fraccion })
end

-- La decoración de cada tema: piezas simples sobre los muros (la pista está en
-- el aire, así que no hay suelo donde ponerlas).
type Decoracion = {
	-- "Arbusto" (bola), "Roca" (bloque torcido) o "Cristal" (cuña alta).
	Tipo: string,
	-- Cada cuántos studs de muro va una pieza.
	Separacion: number,
	-- Tamaño mínimo y máximo (al azar entre los dos, siempre igual: ver Semilla).
	TamanoMinimo: number,
	TamanoMaximo: number,
	Colores: { Color3 },
	-- Material por nombre (como en Enum.Material): "Grass", "Slate", "Ice"…
	Material: string,
}

-- Luz, aire y nubes del tema (se aplican cuando se elige la pista: el lobby ya
-- muestra el ambiente de la próxima carrera).
-- Se usa Atmosphere y no la niebla vieja (FogEnd): con un Atmosphere en
-- Lighting, Roblox ignora FogEnd, y el lugar ya trae uno.
type Ambiente = {
	-- Hora del día (0 a 24): cambia la posición del sol.
	Hora: number,
	ColorAmbiente: Color3,
	-- Fuerza de la luz del sol (Lighting.Brightness).
	Brillo: number,
	Atmosfera: {
		-- Cuánto aire se ve: más alto = el fondo se pierde antes.
		Densidad: number,
		-- Color del aire cerca y en el horizonte.
		Color: Color3,
		Decaimiento: Color3,
		-- Bruma (0 a 10) y brillo alrededor del sol (0 a 10).
		Neblina: number,
		Resplandor: number,
	},
	Nubes: {
		-- Cuánto cielo tapan (0 a 1) y qué tan espesas son (0 a 1).
		Cobertura: number,
		Densidad: number,
		Color: Color3,
	},
}

-- El paisaje de abajo: un suelo lejos debajo de la pista y piezas grandes
-- (árboles, mesetas de roca o hielos) alrededor, nunca encima del camino.
-- Todo es adorno: no choca ni lo ven los rayos.
type Paisaje = {
	-- "Arboles", "Mesetas" o "Hielos".
	Tipo: string,
	-- Cuántas piezas grandes se intentan poner (las que caen sobre el camino o
	-- el lobby se descartan).
	Cantidad: number,
	ColorSuelo: Color3,
	MaterialSuelo: string,
	Colores: { Color3 },
	Material: string,
}

-- Un atajo: un puente angosto, sin muros, que une dos tramos de la pista. En
-- esos dos tramos, el muro del lado del puente tiene un hueco del ancho del
-- puente (lo abre ConstruirPista). Quien se cae del puente reaparece en el
-- último checkpoint: ahorra mucho, pero arriesga más.
-- Entre los dos tramos que une no puede haber checkpoints (si no, quien lo usa
-- se saltearía uno y la vuelta no contaría); la prueba de pistas lo revisa.
type Atajo = {
	-- Los dos extremos del puente (centro del camino de cada tramo).
	Desde: Vector3,
	Hasta: Vector3,
	Ancho: number,
	-- Los tramos que une: el puente sale del tramo TramoSalida y llega al
	-- tramo TramoLlegada (más adelante en la vuelta).
	TramoSalida: number,
	TramoLlegada: number,
	-- Rampa en el medio del puente (opcional): sube "Alto" studs en "Largo"
	-- studs y termina en un hueco de "Hueco" studs. "Centro" es dónde queda la
	-- punta de la rampa, como fracción del puente (0 = Desde, 1 = Hasta).
	-- Quien llega lento no cruza el hueco y se cae: por eso es arriesgado.
	Rampa: { Centro: number, Largo: number, Alto: number, Hueco: number }?,
	-- true = el atajo está cerrado (una puerta en cada punta) y solo se abre
	-- para quien corre la última vuelta (ver ControlAtajoFinal).
	SoloUltimaVuelta: boolean?,
}

-- Un salto: un hueco en el camino (sin piso ni muros) dentro de un tramo
-- plano, entre dos fracciones del tramo. Con Desde = 0 el hueco empieza justo
-- donde termina el tramo anterior: si ese tramo es una rampa, se sale volando.
-- Encima de cada hueco va un viento (ver Viento) que te lleva hasta el otro
-- lado. Quien se cae reaparece en el último checkpoint (antes del salto).
type Salto = {
	Tramo: number,
	Desde: number,
	Hasta: number,
}

-- Un viento que empuja hacia arriba, en un pedazo de un tramo (entre dos
-- fracciones), del ancho del camino. Lo aplica el manejo (VientosPista): en el
-- aire, mientras estás adentro, sube tu velocidad hacia arriba de a poco.
-- Solo cambia la parte vertical: la validación de velocidad mide lo horizontal.
type Viento = {
	Tramo: number,
	Desde: number,
	Hasta: number,
	-- Desde cuánto debajo del camino y hasta cuánto encima llega (studs).
	Abajo: number,
	Alto: number,
	-- Cuánto empuja hacia arriba (studs/s por segundo; la gravedad es ~196) y
	-- la velocidad de subida máxima (studs/s).
	Empuje: number,
	VelocidadSubida: number,
}

-- Curvas con peralte (inclinadas): solo el Óvalo del Pelero. Las cuentas
-- están en PeraltePista; los arcos, en Curvas.
-- Un arco de curva con peralte (el mismo tipo que PeraltePista.Curva: aquí se
-- repite porque las pruebas cargan este módulo solo, sin los demás).
type CurvaPeralte = {
	CentroX: number,
	CentroZ: number,
	Radio: number,
	Inicio: number,
	Giro: number,
	TramoDesde: number,
	TramoHasta: number,
}

type Peralte = {
	Curvas: { CurvaPeralte },
	-- Altura del borde de afuera en el medio de la curva.
	AlturaMaxima: number,
	-- Ver PeraltePista.Medidas.
	PendienteAbajo: number,
	Transicion: number,
	-- Cuántos pedazos tiene cada arco a lo largo y cuántos a lo ancho
	-- (más = más suave, pero más piezas).
	PasosArco: number,
	ColumnasPerfil: number,
}

-- Lo que rodea al óvalo: tribunas con público, banderas, torres de luz y la
-- pantalla gigante (los arma EstadioPista; el público que salta, la pantalla
-- y los fuegos los anima cada cliente en EstadioCliente).
type Estadio = {
	-- En qué tramos hay tribuna, siempre del lado de afuera (derecha).
	TramosTribuna: { number },
	-- Distancia del borde del muro al primer escalón.
	Separacion: number,
	Escalones: number,
	-- Alto y fondo de cada escalón.
	AltoEscalon: number,
	FondoEscalon: number,
	-- Cada cuántos studs hay una persona en un escalón.
	SeparacionPublico: number,
	ColorTribuna: Color3,
	ColoresPublico: { Color3 },
	ColoresBanderas: { Color3 },
	-- Torres de luz: posiciones (relativas al Origen, en el plano) y alto.
	Torres: { Vector3 },
	AltoTorre: number,
	ColorLuz: Color3,
	-- Pantalla gigante: centro (relativo al Origen), ancho y alto.
	CentroPantalla: Vector3,
	AnchoPantalla: number,
	AltoPantalla: number,
}

-- Todo lo que cambia de una pista a otra.
type Tema = {
	Nombre: string,
	-- Dónde está la pista. Todas a la misma altura (AlturaCaida sirve para todas)
	-- y lejos entre sí para que no se crucen.
	Origen: Vector3,
	-- El centro del camino, en orden de carrera (ver arriba cómo leerlos).
	-- El segmento 1 debe ser una recta larga: ahí van la largada y la parrilla.
	Puntos: { Vector3 },
	-- El primero es la línea de salida y meta. Uno en cada curva y en la colina,
	-- para que cortar camino haga que la vuelta no cuente.
	Checkpoints: { LugarEnPista },
	CajasPoder: { FilaCajas },
	ColorCamino: Color3,
	MaterialCamino: string,
	ColorMuro: Color3,
	MaterialMuro: string,
	Decoracion: Decoracion,
	Ambiente: Ambiente,
	Paisaje: Paisaje,
	-- Número fijo para el azar de la decoración: así la pista se ve igual en
	-- cada servidor.
	Semilla: number,
	-- Atajos (solo algunas pistas los tienen).
	Atajos: { Atajo }?,
	-- Saltos y vientos (solo el Cielo los tiene).
	Saltos: { Salto }?,
	Vientos: { Viento }?,
	-- Curvas inclinadas (solo el Óvalo).
	Peralte: Peralte?,
	-- Tribunas, luces y pantalla (solo el Óvalo).
	Estadio: Estadio?,
	-- Salida lanzada: durante la cuenta regresiva las mulitas ya ruedan hacia
	-- la línea a esta velocidad (studs/s) y aceleran con la bandera verde.
	SalidaLanzada: { Velocidad: number }?,
	-- Líneas de las IA en las curvas: cada IA elige una al entrar a cada curva
	-- (studs desde el centro del camino; negativo = hacia adentro, abajo).
	LineasIA: { number }?,
}

-- ── Pista 1: Pradera ─────────────────────────────────────────────────────────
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
local Pradera: Tema = {
	Nombre = "Pradera",
	Origen = Vector3.new(0, 100, 0),
	Puntos = table.freeze({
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
	}),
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
	CajasPoder = table.freeze({
		fila(1, 0.6), -- recta principal
		fila(4, 0.5), -- curva norte
		fila(8, 0.5), -- meseta de la rampa
		fila(13, 0.5), -- curva sur
	}),
	ColorCamino = Color3.fromRGB(150, 115, 75), -- camino de tierra
	MaterialCamino = "Ground",
	ColorMuro = Color3.fromRGB(150, 100, 60), -- cerco de madera
	MaterialMuro = "WoodPlanks",
	Decoracion = table.freeze({
		Tipo = "Arbusto",
		Separacion = 14,
		TamanoMinimo = 2.5,
		TamanoMaximo = 4.5,
		Colores = table.freeze({
			Color3.fromRGB(70, 140, 60),
			Color3.fromRGB(90, 160, 70),
			Color3.fromRGB(230, 200, 60), -- arbusto con flores amarillas
		}),
		Material = "Grass",
	}),
	Ambiente = table.freeze({
		Hora = 13,
		ColorAmbiente = Color3.fromRGB(130, 130, 130),
		Brillo = 2.5,
		Atmosfera = table.freeze({
			Densidad = 0.28,
			Color = Color3.fromRGB(200, 222, 240),
			Decaimiento = Color3.fromRGB(110, 145, 185),
			Neblina = 0.6,
			Resplandor = 0,
		}),
		Nubes = table.freeze({ Cobertura = 0.55, Densidad = 0.6, Color = Color3.fromRGB(255, 255, 255) }),
	}),
	Paisaje = table.freeze({
		Tipo = "Arboles",
		Cantidad = 70,
		ColorSuelo = Color3.fromRGB(95, 150, 70),
		MaterialSuelo = "Grass",
		Colores = table.freeze({
			Color3.fromRGB(60, 130, 55),
			Color3.fromRGB(80, 150, 60),
			Color3.fromRGB(105, 160, 70),
		}),
		Material = "Grass",
	}),
	Semilla = 1,
}

-- ── Pista 2: Cañón ───────────────────────────────────────────────────────────
-- Rampa más corta y una S cerrada al final, con luz de atardecer.
--
--        3 ── 4 ── 5
--      ╱            ╲
--     2              6
--     ↑              7   ← subida (hasta el 8)
--     │ (largada)    8   ← meseta
--     1              9   ← bajada (hasta el 10)
--     16             10
--     15 ╲           11
--         14       ╱
--          ╲ 13 ─ 12
local Canon: Tema = {
	Nombre = "Cañón",
	Origen = Vector3.new(600, 100, 0),
	Puntos = table.freeze({
		Vector3.new(0, 0, 120), -- 1: recta principal
		Vector3.new(0, 0, -80), -- 2
		Vector3.new(30, 0, -150), -- 3: curva norte
		Vector3.new(100, 0, -180), -- 4
		Vector3.new(170, 0, -150), -- 5
		Vector3.new(200, 0, -100), -- 6: curva (plana, antes de la recta de la rampa)
		Vector3.new(200, 0, -60), -- 7: pie de la rampa
		Vector3.new(200, 10, 0), -- 8: arriba de la rampa (10 de alto)
		Vector3.new(200, 10, 40), -- 9: fin de la meseta
		Vector3.new(200, 0, 120), -- 10: pie de la bajada
		Vector3.new(200, 0, 160), -- 11: curva (plana, después de la bajada)
		Vector3.new(100, 0, 200), -- 12: entrada de la S
		Vector3.new(60, 0, 260), -- 13
		Vector3.new(0, 0, 260), -- 14
		Vector3.new(-30, 0, 200), -- 15
		Vector3.new(0, 0, 160), -- 16
	}),
	Checkpoints = table.freeze({
		lugar(1, 0.3), -- línea de salida/meta
		lugar(2, 0.5), -- entrada curva norte
		lugar(4, 0.5), -- salida curva norte
		lugar(7, 0.5), -- rampa
		lugar(8, 0.5), -- meseta
		lugar(11, 0.5), -- después de la bajada
		lugar(12, 0.5), -- la S
		lugar(14, 0.5), -- salida de la S
	}),
	CajasPoder = table.freeze({
		fila(1, 0.6), -- recta principal
		fila(4, 0.5), -- curva norte
		fila(8, 0.5), -- meseta
		fila(12, 0.5), -- entrada de la S
	}),
	ColorCamino = Color3.fromRGB(215, 170, 110), -- arena
	MaterialCamino = "Sand",
	ColorMuro = Color3.fromRGB(170, 85, 50), -- roca roja
	MaterialMuro = "Slate",
	Decoracion = table.freeze({
		Tipo = "Roca",
		Separacion = 18,
		TamanoMinimo = 2,
		TamanoMaximo = 5,
		Colores = table.freeze({
			Color3.fromRGB(180, 95, 55),
			Color3.fromRGB(205, 120, 70),
			Color3.fromRGB(140, 70, 45),
		}),
		Material = "Slate",
	}),
	Ambiente = table.freeze({
		Hora = 17.6, -- atardecer
		ColorAmbiente = Color3.fromRGB(150, 110, 90),
		Brillo = 2.2,
		Atmosfera = table.freeze({
			Densidad = 0.35,
			Color = Color3.fromRGB(240, 185, 135),
			Decaimiento = Color3.fromRGB(190, 105, 70),
			Neblina = 1.5,
			Resplandor = 0.6,
		}),
		Nubes = table.freeze({ Cobertura = 0.35, Densidad = 0.5, Color = Color3.fromRGB(255, 205, 175) }),
	}),
	Paisaje = table.freeze({
		Tipo = "Mesetas",
		Cantidad = 70,
		ColorSuelo = Color3.fromRGB(200, 150, 95),
		MaterialSuelo = "Sand",
		Colores = table.freeze({
			Color3.fromRGB(185, 95, 55),
			Color3.fromRGB(210, 125, 75),
			Color3.fromRGB(160, 80, 50),
		}),
		Material = "Sandstone",
	}),
	Semilla = 2,
}

-- ── Pista 3: Glaciar ─────────────────────────────────────────────────────────
-- Una subida recta hasta una meseta con curva, arriba de todo.
--
--        3 ──── 4
--      ╱        5   ← subida (hasta el 6)
--     2         6
--     ↑         7   ← meseta
--     │           ╲
--     │ (largada)   8
--     1             9   ← bajada (hasta el 10)
--      ╲            10
--       15          11
--         ╲      ╱
--      14  13 ─ 12
local Glaciar: Tema = {
	Nombre = "Glaciar",
	Origen = Vector3.new(-600, 100, 0),
	Puntos = table.freeze({
		Vector3.new(0, 0, 100), -- 1: recta principal
		Vector3.new(0, 0, -100), -- 2
		Vector3.new(50, 0, -160), -- 3: curva norte
		Vector3.new(160, 0, -160), -- 4: esquina (plana, antes de la recta de la subida)
		Vector3.new(160, 0, -120), -- 5: pie de la subida
		Vector3.new(160, 12, -60), -- 6: arriba (12 de alto)
		Vector3.new(160, 12, -20), -- 7: meseta
		Vector3.new(220, 12, 20), -- 8: curva en la meseta
		Vector3.new(220, 12, 60), -- 9: empieza la bajada
		Vector3.new(220, 0, 130), -- 10: pie de la bajada
		Vector3.new(220, 0, 170), -- 11: curva (plana, después de la bajada)
		Vector3.new(100, 0, 150), -- 12
		Vector3.new(60, 0, 200), -- 13
		Vector3.new(10, 0, 230), -- 14: curva cerrada
		Vector3.new(-20, 0, 170), -- 15
	}),
	Checkpoints = table.freeze({
		lugar(1, 0.3), -- línea de salida/meta
		lugar(2, 0.5), -- entrada curva norte
		lugar(3, 0.5), -- curva norte
		lugar(5, 0.5), -- subida
		lugar(7, 0.5), -- meseta
		lugar(9, 0.5), -- bajada
		lugar(12, 0.5), -- después de la bajada
		lugar(14, 0.5), -- curva cerrada
	}),
	CajasPoder = table.freeze({
		fila(1, 0.6), -- recta principal
		fila(3, 0.5), -- curva norte
		fila(7, 0.5), -- meseta
		fila(12, 0.5), -- después de la bajada
	}),
	ColorCamino = Color3.fromRGB(190, 215, 235), -- hielo
	MaterialCamino = "Glacier",
	ColorMuro = Color3.fromRGB(240, 245, 250), -- nieve
	MaterialMuro = "Snow",
	Decoracion = table.freeze({
		Tipo = "Cristal",
		Separacion = 16,
		TamanoMinimo = 2,
		TamanoMaximo = 6,
		Colores = table.freeze({
			Color3.fromRGB(150, 210, 255),
			Color3.fromRGB(190, 235, 255),
			Color3.fromRGB(120, 180, 240),
		}),
		Material = "Ice",
	}),
	Ambiente = table.freeze({
		Hora = 9,
		ColorAmbiente = Color3.fromRGB(140, 160, 190),
		Brillo = 2.6,
		Atmosfera = table.freeze({
			Densidad = 0.4,
			Color = Color3.fromRGB(215, 230, 250),
			Decaimiento = Color3.fromRGB(150, 180, 220),
			Neblina = 1.2,
			Resplandor = 0.2,
		}),
		Nubes = table.freeze({ Cobertura = 0.7, Densidad = 0.7, Color = Color3.fromRGB(240, 245, 255) }),
	}),
	Paisaje = table.freeze({
		Tipo = "Hielos",
		Cantidad = 60,
		ColorSuelo = Color3.fromRGB(235, 242, 250),
		MaterialSuelo = "Snow",
		Colores = table.freeze({
			Color3.fromRGB(160, 215, 255),
			Color3.fromRGB(200, 235, 255),
			Color3.fromRGB(130, 185, 240),
		}),
		Material = "Ice",
	}),
	Semilla = 3,
}

-- ── Pista 4: Volcán ──────────────────────────────────────────────────────────
-- Basalto negro y lava. Tiene una U larga que baja hacia el sur, y un puente
-- angosto sin muros (═) que corta la U: el atajo arriesgado.
--
--        3 ─────────── 4
--      ╱                 5
--     2                  6   ← subida (hasta el 7)
--     ↑                  7   ← meseta
--     │ (largada)        8
--     │                  9   ← bajada (hasta el 9)
--     1                  10
--       ╲ 21 ─ 20    12 ─ 11
--              19    13
--              18    14
--               ══════    ← el puente (atajo), entre los tramos 14 y 17
--              17    15
--                ╲  ╱
--                 16
local Volcan: Tema = {
	Nombre = "Volcán",
	Origen = Vector3.new(1200, 100, 0),
	Puntos = table.freeze({
		Vector3.new(-180, 0, 140), -- 1: recta principal
		Vector3.new(-180, 0, -120), -- 2
		Vector3.new(-130, 0, -180), -- 3: curva norte
		Vector3.new(100, 0, -180), -- 4: recta de arriba
		Vector3.new(160, 0, -120), -- 5: curva (plana, antes de la subida)
		Vector3.new(160, 0, -80), -- 6: pie de la subida
		Vector3.new(160, 12, -20), -- 7: arriba (12 de alto)
		Vector3.new(160, 12, 20), -- 8: fin de la meseta
		Vector3.new(160, 0, 80), -- 9: pie de la bajada
		Vector3.new(160, 0, 120), -- 10
		Vector3.new(110, 0, 170), -- 11: curva
		Vector3.new(60, 0, 170), -- 12: entrada de la U
		Vector3.new(60, 0, 230), -- 13: brazo que baja
		Vector3.new(60, 0, 270), -- 14 (en este tramo sale el puente)
		Vector3.new(60, 0, 380), -- 15
		Vector3.new(0, 0, 430), -- 16: fondo de la U
		Vector3.new(-60, 0, 380), -- 17: brazo que sube (en este tramo llega el puente)
		Vector3.new(-60, 0, 270), -- 18
		Vector3.new(-60, 0, 230), -- 19
		Vector3.new(-60, 0, 170), -- 20: salida de la U
		Vector3.new(-130, 0, 170), -- 21
	}),
	Checkpoints = table.freeze({
		lugar(1, 0.3), -- línea de salida/meta
		lugar(2, 0.5), -- entrada curva norte
		lugar(4, 0.5), -- recta de arriba
		lugar(6, 0.5), -- subida
		lugar(8, 0.5), -- bajada
		lugar(11, 0.5), -- curva
		lugar(12, 0.5), -- entrada de la U (antes del puente)
		-- Entre el tramo 13 y el 18 no hay checkpoints: es la U que salta el
		-- puente.
		lugar(19, 0.5), -- salida de la U (después del puente)
		lugar(21, 0.5), -- vuelta a la recta
	}),
	CajasPoder = table.freeze({
		fila(1, 0.6), -- recta principal
		fila(4, 0.5), -- recta de arriba
		fila(7, 0.5), -- meseta
		fila(16, 0.5), -- fondo de la U (premio por no arriesgar)
	}),
	ColorCamino = Color3.fromRGB(55, 50, 55), -- basalto
	MaterialCamino = "Basalt",
	ColorMuro = Color3.fromRGB(90, 40, 30), -- roca quemada
	MaterialMuro = "CrackedLava",
	Decoracion = table.freeze({
		Tipo = "Roca",
		Separacion = 20,
		TamanoMinimo = 2,
		TamanoMaximo = 4,
		Colores = table.freeze({
			Color3.fromRGB(40, 35, 38),
			Color3.fromRGB(70, 60, 60),
			Color3.fromRGB(110, 45, 25),
		}),
		Material = "Basalt",
	}),
	Ambiente = table.freeze({
		Hora = 19.2, -- casi de noche: la lava se ve mejor
		ColorAmbiente = Color3.fromRGB(150, 90, 80),
		Brillo = 1.8,
		Atmosfera = table.freeze({
			Densidad = 0.45,
			Color = Color3.fromRGB(200, 110, 80),
			Decaimiento = Color3.fromRGB(120, 50, 40),
			Neblina = 2,
			Resplandor = 0.4,
		}),
		Nubes = table.freeze({ Cobertura = 0.6, Densidad = 0.7, Color = Color3.fromRGB(110, 80, 80) }),
	}),
	Paisaje = table.freeze({
		Tipo = "Mesetas",
		Cantidad = 60,
		-- El suelo es un mar de lava (solo se ve: nadie llega a tocarlo).
		ColorSuelo = Color3.fromRGB(255, 110, 30),
		MaterialSuelo = "CrackedLava",
		Colores = table.freeze({
			Color3.fromRGB(45, 40, 42),
			Color3.fromRGB(65, 55, 55),
			Color3.fromRGB(35, 30, 32),
		}),
		Material = "Basalt",
	}),
	Semilla = 4,
	Atajos = table.freeze({
		table.freeze({
			-- Del tramo 14 (brazo que baja) al tramo 17 (brazo que sube), a 70
			-- studs del fondo de los brazos. Más cerca de la entrada (z = 250)
			-- ahorraba 3,6 s por vuelta: demasiado. Aquí ahorra un poco más de
			-- 1 s si sale bien, y caerse cuesta más que ir por la U.
			Desde = Vector3.new(60, 0, 310),
			Hasta = Vector3.new(-60, 0, 310),
			Ancho = 20,
			TramoSalida = 14,
			TramoLlegada = 17,
		}),
	}),
}

-- ── Pista 5: Cielo ───────────────────────────────────────────────────────────
-- Entre las nubes: rampas gigantes, dos saltos larguísimos con viento hacia
-- arriba e islas flotantes alrededor. Piezas simples: el diseño final se hará
-- después. Vista desde arriba:
--
--   15 ──────── 14 ── 13 ── 12   ← bajada (14-13) y curva
--  ╱                          ╲
-- 16                           11   ← aterrizaje del salto 2
--  1                           ┊    ← salto 2 (hueco con viento, tramo 10)
--  │ (largada)                 10   ← rampa chica (9-10)
--  │                           9
--  │                           ┃    ← bajada larga (8-9)
--  2                           8
--   ╲                         7
--    3 ── 4 ━━ 5 ┄┄┄┄┄┄┄ 6 ──╯      ← rampa gigante (4-5) y salto 1 (tramo 5)
local Cielo: Tema = {
	Nombre = "Cielo",
	Origen = Vector3.new(-1300, 100, 0),
	Puntos = table.freeze({
		Vector3.new(-220, 0, 200), -- 1: recta principal
		Vector3.new(-220, 0, -180), -- 2
		Vector3.new(-160, 0, -260), -- 3: curva
		Vector3.new(-80, 0, -260), -- 4: pie de la rampa gigante
		Vector3.new(80, 40, -260), -- 5: arriba (40 de alto): empieza el salto 1
		Vector3.new(300, 40, -260), -- 6: fin del aterrizaje
		Vector3.new(360, 40, -200), -- 7: curva arriba
		Vector3.new(360, 40, -100), -- 8: empieza la bajada larga
		Vector3.new(360, 0, 60), -- 9: abajo: empieza la rampa chica
		Vector3.new(360, 20, 140), -- 10: arriba (20): empieza el salto 2
		Vector3.new(360, 20, 320), -- 11: fin del aterrizaje
		Vector3.new(300, 20, 380), -- 12: curva
		Vector3.new(200, 20, 380), -- 13: empieza la bajada
		Vector3.new(120, 0, 380), -- 14: abajo
		Vector3.new(-160, 0, 380), -- 15: curva
		Vector3.new(-220, 0, 320), -- 16: curva hacia la recta
	}),
	Checkpoints = table.freeze({
		lugar(1, 0.3), -- línea de salida/meta
		lugar(2, 0.5),
		lugar(4, 0.4), -- antes de la rampa: quien cae en el salto 1 vuelve aquí
		lugar(6, 0.5), -- después del salto 1
		lugar(7, 0.5),
		lugar(8, 0.9), -- al pie de la bajada: quien cae en el salto 2 vuelve aquí
		lugar(11, 0.5), -- después del salto 2
		lugar(13, 0.5),
		lugar(15, 0.5),
	}),
	CajasPoder = table.freeze({
		fila(1, 0.6),
		fila(7, 0.5),
		fila(12, 0.5),
		fila(15, 0.5),
	}),
	ColorCamino = Color3.fromRGB(235, 238, 248), -- mármol claro
	MaterialCamino = "Marble",
	ColorMuro = Color3.fromRGB(150, 190, 255), -- celeste
	MaterialMuro = "SmoothPlastic",
	Decoracion = table.freeze({
		-- Nubecitas sobre los muros (bolas blancas).
		Tipo = "Arbusto",
		Separacion = 24,
		TamanoMinimo = 3,
		TamanoMaximo = 5,
		Colores = table.freeze({
			Color3.fromRGB(255, 255, 255),
			Color3.fromRGB(235, 242, 255),
		}),
		Material = "SmoothPlastic",
	}),
	Ambiente = table.freeze({
		Hora = 13.5,
		ColorAmbiente = Color3.fromRGB(170, 190, 230),
		Brillo = 2.6,
		Atmosfera = table.freeze({
			Densidad = 0.28,
			Color = Color3.fromRGB(200, 225, 255),
			Decaimiento = Color3.fromRGB(150, 185, 245),
			Neblina = 0.5,
			Resplandor = 0.6,
		}),
		Nubes = table.freeze({ Cobertura = 0.75, Densidad = 0.45, Color = Color3.fromRGB(255, 255, 255) }),
	}),
	Paisaje = table.freeze({
		Tipo = "Islas",
		Cantidad = 45,
		-- Abajo, un mar de nubes (solo se ve: nadie llega a tocarlo).
		ColorSuelo = Color3.fromRGB(250, 252, 255),
		MaterialSuelo = "SmoothPlastic",
		Colores = table.freeze({
			Color3.fromRGB(110, 170, 80),
			Color3.fromRGB(90, 150, 70),
		}),
		Material = "Grass",
	}),
	Semilla = 5,
	Saltos = table.freeze({
		-- Salto 1: sale volando de la rampa gigante; 121 studs de hueco.
		table.freeze({ Tramo = 5, Desde = 0, Hasta = 0.55 }),
		-- Salto 2: sale de la rampa chica; 99 studs de hueco.
		table.freeze({ Tramo = 10, Desde = 0, Hasta = 0.55 }),
	}),
	Vientos = table.freeze({
		table.freeze({ Tramo = 5, Desde = 0, Hasta = 0.6, Abajo = 30, Alto = 16, Empuje = 240, VelocidadSubida = 14 }),
		table.freeze({ Tramo = 10, Desde = 0, Hasta = 0.6, Abajo = 30, Alto = 16, Empuje = 240, VelocidadSubida = 14 }),
	}),
}

-- ── Pista 6: Óvalo del Pelero ────────────────────────────────────────────────
-- Un óvalo de estadio: dos rectas largas y dos curvas de media vuelta muy
-- inclinadas (peralte), donde se puede ir a fondo. Vueltas cortas (son más
-- que en las otras pistas: ConfiguracionCarrera.VueltasPorPista).
-- Los puntos de las curvas son las puntas de 6 cuerdas sobre el arco (la IA y
-- los checkpoints las usan); el camino inclinado lo arma ConstruirPeralte
-- siguiendo el arco de verdad. Vista desde arriba:
--
--        16
--   15 ╱    ╲ 17          ← curva 2 (tramos 13 a 18)
--  14            18
--  13              1      ← largada en el tramo 1 (salida lanzada)
--  │                │
--  12              2
--  │   pantalla     │
--  11              3
--  │ ═══ atajo ════ │     ← atajo con rampa, solo en la última vuelta
--  10              4
--   9             5
--    8 ╲      ╱ 6         ← curva 1 (tramos 4 a 9)
--         7
local RADIO_OVALO = 85 -- radio del centro del camino en las curvas
local MEDIA_RECTA = 195 -- media recta (las rectas miden 390)

-- Un punto del arco de la curva con centro (0, cz), a "grados" desde el eje X.
local function puntoArco(cz: number, grados: number): Vector3
	local a = math.rad(grados)
	return Vector3.new(RADIO_OVALO * math.cos(a), 0, cz + RADIO_OVALO * math.sin(a))
end

local puntosOvalo: { Vector3 } = {
	Vector3.new(RADIO_OVALO, 0, MEDIA_RECTA), -- 1: recta principal (hacia -Z)
	Vector3.new(RADIO_OVALO, 0, MEDIA_RECTA / 3), -- 2
	Vector3.new(RADIO_OVALO, 0, -MEDIA_RECTA / 3), -- 3: sale el atajo
	Vector3.new(RADIO_OVALO, 0, -MEDIA_RECTA), -- 4: empieza la curva 1
}
-- Curva 1: de 0° a -180° alrededor de (0, -MEDIA_RECTA), en cuerdas de 30°.
for k = 1, 5 do
	table.insert(puntosOvalo, puntoArco(-MEDIA_RECTA, -30 * k)) -- 5 a 9
end
table.insert(puntosOvalo, Vector3.new(-RADIO_OVALO, 0, -MEDIA_RECTA)) -- 10: recta de enfrente (hacia +Z)
table.insert(puntosOvalo, Vector3.new(-RADIO_OVALO, 0, -MEDIA_RECTA / 3)) -- 11: llega el atajo
table.insert(puntosOvalo, Vector3.new(-RADIO_OVALO, 0, MEDIA_RECTA / 3)) -- 12
table.insert(puntosOvalo, Vector3.new(-RADIO_OVALO, 0, MEDIA_RECTA)) -- 13: empieza la curva 2
-- Curva 2: de 180° a 0° alrededor de (0, MEDIA_RECTA).
for k = 1, 5 do
	table.insert(puntosOvalo, puntoArco(MEDIA_RECTA, 180 - 30 * k)) -- 14 a 18
end

local Ovalo: Tema = {
	Nombre = "Óvalo del Pelero",
	Origen = Vector3.new(1800, 100, 0),
	Puntos = table.freeze(puntosOvalo),
	-- Entre los tramos 3 y 10 no hay checkpoints: el atajo los saltea (ver
	-- la regla de los atajos). La curva 1 queda sin checkpoint, pero el único
	-- camino más corto es el atajo, y ese lo vigila ControlAtajoFinal.
	Checkpoints = table.freeze({
		lugar(1, 0.95), -- línea de salida/meta, casi al final de la primera recta
		lugar(2, 0.5),
		lugar(11, 0.5),
		lugar(12, 0.5),
		lugar(14, 0.5),
		lugar(16, 0.5),
		lugar(18, 0.5),
	}),
	-- Cajas solo en las rectas (en las curvas quedarían enterradas en el
	-- peralte).
	CajasPoder = table.freeze({
		fila(2, 0.6),
		fila(11, 0.3),
		fila(12, 0.7),
	}),
	ColorCamino = Color3.fromRGB(70, 72, 78), -- asfalto
	MaterialCamino = "Asphalt",
	ColorMuro = Color3.fromRGB(225, 225, 230), -- hormigón pintado
	MaterialMuro = "Concrete",
	Decoracion = table.freeze({
		-- Bolitas rojas y blancas sobre el muro, como boyas de carrera.
		Tipo = "Arbusto",
		Separacion = 26,
		TamanoMinimo = 1.6,
		TamanoMaximo = 2,
		Colores = table.freeze({
			Color3.fromRGB(220, 40, 40),
			Color3.fromRGB(245, 245, 245),
		}),
		Material = "SmoothPlastic",
	}),
	Ambiente = table.freeze({
		-- Atardecer: así se lucen las torres de luz.
		Hora = 18.6,
		ColorAmbiente = Color3.fromRGB(150, 130, 150),
		Brillo = 1.8,
		Atmosfera = table.freeze({
			Densidad = 0.3,
			Color = Color3.fromRGB(255, 190, 150),
			Decaimiento = Color3.fromRGB(120, 90, 140),
			Neblina = 0.4,
			Resplandor = 1.2,
		}),
		Nubes = table.freeze({ Cobertura = 0.45, Densidad = 0.35, Color = Color3.fromRGB(255, 200, 180) }),
	}),
	Paisaje = table.freeze({
		Tipo = "Arboles",
		Cantidad = 30,
		-- Abajo, pasto: desde arriba parece la cancha del estadio.
		ColorSuelo = Color3.fromRGB(80, 140, 70),
		MaterialSuelo = "Grass",
		Colores = table.freeze({
			Color3.fromRGB(60, 120, 55),
			Color3.fromRGB(85, 140, 60),
		}),
		Material = "Grass",
	}),
	Semilla = 6,
	Atajos = table.freeze({
		table.freeze({
			-- Cruza el medio del óvalo, del tramo 3 (antes de la curva 1) al
			-- tramo 11 (después). Se salta toda la curva 1.
			Desde = Vector3.new(RADIO_OVALO, 0, -130),
			Hasta = Vector3.new(-RADIO_OVALO, 0, -130),
			Ancho = 12,
			TramoSalida = 3,
			TramoLlegada = 10,
			-- Rampa en el medio: sube 4 en 20 y deja un hueco de 9. A fondo
			-- (más de ~40 studs/s) se cruza; lento, se cae al vacío.
			Rampa = table.freeze({ Centro = 0.5, Largo = 20, Alto = 4, Hueco = 9 }),
			SoloUltimaVuelta = true,
		}),
	}),
	Peralte = table.freeze({
		Curvas = table.freeze({
			table.freeze({
				CentroX = 0,
				CentroZ = -MEDIA_RECTA,
				Radio = RADIO_OVALO,
				Inicio = 0,
				Giro = -math.pi,
				TramoDesde = 4,
				TramoHasta = 9,
			}),
			table.freeze({
				CentroX = 0,
				CentroZ = MEDIA_RECTA,
				Radio = RADIO_OVALO,
				Inicio = math.pi,
				Giro = -math.pi,
				TramoDesde = 13,
				TramoHasta = 18,
			}),
		}),
		-- El borde de afuera sube 16 studs: abajo la inclinación es de ~9° y
		-- arriba de ~33°.
		AlturaMaxima = 16,
		PendienteAbajo = 0.4,
		Transicion = 0.22,
		PasosArco = 36,
		ColumnasPerfil = 8,
	}),
	Estadio = table.freeze({
		TramosTribuna = table.freeze({ 1, 2, 11, 12 }),
		Separacion = 4,
		Escalones = 4,
		AltoEscalon = 2.5,
		FondoEscalon = 4,
		SeparacionPublico = 4,
		ColorTribuna = Color3.fromRGB(150, 155, 165),
		ColoresPublico = table.freeze({
			Color3.fromRGB(220, 60, 60),
			Color3.fromRGB(60, 120, 220),
			Color3.fromRGB(250, 200, 40),
			Color3.fromRGB(70, 180, 90),
			Color3.fromRGB(240, 240, 240),
			Color3.fromRGB(230, 120, 40),
			Color3.fromRGB(160, 80, 190),
		}),
		ColoresBanderas = table.freeze({
			Color3.fromRGB(215, 45, 45),
			Color3.fromRGB(35, 110, 230),
			Color3.fromRGB(40, 165, 75),
			Color3.fromRGB(250, 190, 30),
		}),
		-- Una torre afuera de cada curva y dos en el medio de las rectas.
		Torres = table.freeze({
			Vector3.new(0, 0, -MEDIA_RECTA - RADIO_OVALO - 45),
			Vector3.new(0, 0, MEDIA_RECTA + RADIO_OVALO + 45),
			Vector3.new(RADIO_OVALO + 75, 0, -MEDIA_RECTA),
			Vector3.new(-RADIO_OVALO - 75, 0, MEDIA_RECTA),
		}),
		AltoTorre = 60,
		ColorLuz = Color3.fromRGB(255, 240, 210),
		-- En el medio del óvalo, de cara a las dos rectas.
		CentroPantalla = Vector3.new(0, 34, 40),
		AnchoPantalla = 70,
		AltoPantalla = 40,
	}),
	SalidaLanzada = table.freeze({ Velocidad = 20 }),
	-- Abajo (más corta), al medio y arriba (más inclinada, más rápida).
	-- La de abajo no va más pegada: la IA apunta de punto a punto y la cuerda
	-- se mete ~2,5 studs hacia adentro; con -12, más el azar y la carreta,
	-- raspaba el muro de adentro (visto en Studio).
	LineasIA = table.freeze({ -8, 0, 11 }),
}

local ConfiguracionPista = {
	-- Las pistas, en el orden en que se corren (después de la última, vuelve a
	-- la primera).
	-- ¡Cuidado! La tabla de mejores tiempos guarda cada pista según su número
	-- (ServicioTiempos): una pista nueva va AL FINAL. Si se cambia el orden, las
	-- tablas de tiempos quedarían mezcladas entre pistas.
	Pistas = table.freeze({
		table.freeze(Pradera),
		table.freeze(Canon),
		table.freeze(Glaciar),
		table.freeze(Volcan),
		table.freeze(Cielo),
		table.freeze(Ovalo),
	}),

	-- Todo se levanta a esta altura (el lobby y las pistas). Así, caerse del borde
	-- es caer de verdad (y reaparecer), en vez de aterrizar en el suelo y cortar
	-- camino.
	Origen = Vector3.new(0, 100, 0),

	-- Roce del camino, igual en las tres pistas (el material de Roblox, como el
	-- hielo, cambiaría el manejo). Son los valores del plástico liso.
	FisicaCamino = table.freeze({
		Densidad = 0.7,
		Friccion = 0.3,
		Elasticidad = 0.5,
	}),

	-- Medidas del camino, en studs.
	-- Ancho para 8 mulitas: dos filas de 4 caben con margen para adelantar.
	Ancho = 40,
	Grosor = 2,
	-- Cada tramo se alarga un poco para que no queden rendijas entre tramos
	-- (menos en la punta donde cambia la pendiente: ver ConstruirPista).
	Solape = 1,
	-- En las curvas planas ponemos un disco para tapar el hueco entre tramos.
	-- Es un poco más ancho que el camino para cubrir la esquina de afuera.
	FactorDiscoCurva = 1.15,

	-- Muros a los costados: bajos para que se vea la pista, altos para frenar
	-- a una mulita (que mide 4).
	AlturaMuro = 4,
	GrosorMuro = 2,
	-- Encima de cada muro hay una barrera invisible que llega hasta esta altura
	-- (sobre el camino). Visto en Studio: el salto del globo (~9 studs) pasaba
	-- por encima de los muros bajos en las curvas y la mulita se caía de la
	-- pista. Tiene que ser más alta que cualquier salto de un poder más el alto
	-- de la mulita (ReglasPoderes.prueba lo comprueba) y más baja que los
	-- checkpoints.
	AlturaBarrera = 14,

	-- Los vientos de los saltos (solo se ven: el empuje está en VientosPista).
	-- Una columna que brilla (Neon casi transparente) y rayitas celestes que
	-- suben. (Con ForceField casi no se veía contra el cielo claro.)
	ColorViento = Color3.fromRGB(120, 190, 255),
	TransparenciaViento = 0.82,
	RayitasViento = 150,
	-- Cuánto se pasa el viento del borde del camino, a cada lado (studs).
	MargenLadoViento = 6,
	-- El viento lleva suave hacia el centro del camino: busca una velocidad de
	-- costado de Fuerza × (studs fuera del centro), y se acerca a ella a esta
	-- Rapidez (por segundo). Nunca hace más rápida a la mulita.
	CentradoViento = table.freeze({ Fuerza = 1.2, Rapidez = 2.5 }),
	-- Y empuja hacia adelante a quien va lento, hasta VelocidadMinima (con
	-- esta Aceleracion, en studs/s por segundo). Quien llega lento al tope de
	-- la rampa tardaría el doble en cruzar; así los saltos no separan tanto a
	-- los corredores. Es menos que la velocidad máxima normal: nunca castiga.
	ImpulsoViento = table.freeze({ VelocidadMinima = 40, Aceleracion = 35 }),

	-- Franjas de lava a los bordes de los atajos (solo avisan: no chocan).
	AnchoBordeAtajo = 1.5,
	ColorBordeAtajo = Color3.fromRGB(255, 120, 30),
	-- Puertas del atajo de la última vuelta: cerradas, rojas; abiertas (solo
	-- en la pantalla de quien corre la última vuelta), verdes y casi
	-- invisibles.
	ColorPuertaAtajo = Color3.fromRGB(230, 50, 50),
	ColorPuertaAbierta = Color3.fromRGB(60, 230, 90),
	TransparenciaPuertaAbierta = 0.75,

	-- Los checkpoints son "paredes invisibles" que hay que cruzar.
	-- Más altas que una mulita en el aire y un poco más anchas que el camino.
	AlturaCheckpoint = 20,
	MargenCheckpoint = 4,
	-- Con true se ven como paredes casi transparentes (sirve para probar). En el
	-- juego van escondidos: las paredes azules hacían ver la pista sin terminar.
	MostrarCheckpoints = false,
	TransparenciaCheckpoint = 0.85,
	-- Grosor (a lo largo del camino) y alto de la franja blanca de la línea de salida.
	GrosorLinea = 3,
	AltoLinea = 0.2,
	-- La línea va a cuadros, en dos filas, con tantos cuadros a lo ancho.
	CuadrosLinea = 16,

	-- Arco de salida y meta: dos pilares a los costados (afuera de los muros) y
	-- un cartel a cuadros arriba, con el nombre de la pista. Es adorno: no choca.
	-- El cartel va más alto que la barrera invisible, así nada lo toca.
	Arco = table.freeze({
		AltoPilar = 22,
		AnchoPilar = 3,
		-- Alto de las dos filas de cuadros del cartel, y cuántos cuadros a lo ancho.
		AltoCuadros = 3,
		Cuadros = 16,
		-- Cartel con el nombre, encima de los cuadros.
		AltoCartel = 5,
		ColorPilar = Color3.fromRGB(235, 235, 240),
		ColorCartel = Color3.fromRGB(200, 40, 40),
		ColorTexto = Color3.fromRGB(255, 255, 255),
		ColorCuadroOscuro = Color3.fromRGB(25, 25, 30),
	}),

	-- Parrilla de salida: 8 lugares en dos columnas, detrás de la línea.
	Parrilla = table.freeze({
		Lugares = 8,
		-- Distancia del centro del camino a cada columna.
		SeparacionLateral = 8,
		-- Distancia entre filas. Un carromula mide unos 12,5 de largo (la
		-- mulita 6 y la carreta atrás): con 16 no se pisan. (Más no entra en
		-- la recta de salida de las pistas: ver la prueba de las pistas.)
		SeparacionFilas = 16,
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
	-- (Todas las pistas están a la altura del Origen.)
	AlturaCaida = 25,

	-- Lobby: una plataforma al costado de la pista donde se espera la carrera.
	Lobby = table.freeze({
		-- Centro de la plataforma, relativo al Origen (lejos de las tres pistas).
		Centro = Vector3.new(-160, 0, 50),
		-- Ancho y largo de la plataforma.
		Ancho = 100,
		Largo = 100,
		-- Lugares de aparición en filas. Más que los 8 de la carrera: con más
		-- jugadores en el servidor, los que esperan también necesitan lugar.
		Lugares = 16,
		Columnas = 4,
		-- Entre lugares: un carromula mide unos 12,5 de largo.
		Separacion = 16,
		AlturaAparicion = 3,
		-- Aspecto de corral: todo esto es adorno (los muros chocan igual que antes).
		-- Ruedo de tierra en el centro, debajo de los lugares de aparición.
		DiametroRuedo = 64,
		ColorRuedo = Color3.fromRGB(190, 150, 100),
		-- Cerco: postes cada tanto sobre el muro y un travesaño arriba.
		SeparacionPostes = 10,
		AltoPostes = 2,
		ColorPostes = Color3.fromRGB(110, 75, 45),
		-- Cartel con el título, del lado al que miran las mulitas al aparecer.
		Titulo = "Mulita Racing",
		Subtitulo = "Elige tu mulita y espera la largada",
		AnchoCartel = 44,
		AltoCartel = 10,
		AltoPatasCartel = 6,
		ColorCartel = Color3.fromRGB(245, 225, 170),
		ColorTextoCartel = Color3.fromRGB(110, 45, 30),
		-- Fardos de pasto en las esquinas (estos sí chocan: son parte del corral).
		ColorFardo = Color3.fromRGB(225, 195, 95),
		-- Banderas en las esquinas, con los colores de las mantas de las mulitas.
		AltoMastil = 16,
		ColoresBanderas = table.freeze({
			Color3.fromRGB(215, 45, 45),
			Color3.fromRGB(35, 110, 230),
			Color3.fromRGB(40, 165, 75),
			Color3.fromRGB(250, 190, 30),
		}),
	}),

	-- Segundos que tarda en cambiar la luz al pasar de una pista a otra. Lento a
	-- propósito: un cambio brusco de luz molesta a la vista.
	TiempoCambioAmbiente = 3,

	-- Medidas comunes del paisaje de abajo (ver el tipo Paisaje).
	Paisaje = table.freeze({
		-- Altura del suelo respecto del Origen: muy por debajo de la altura de
		-- caída, así nadie llega a tocarlo (y no choca igual).
		AlturaSuelo = -70,
		-- Cada pista tiene su suelo de este tamaño, centrado en su Origen. Las
		-- pistas están a 600 studs: los suelos se tocan sin encimarse.
		AnchoSuelo = 600,
		LargoSuelo = 2000,
		-- Las piezas grandes se ponen dentro de este cuadrado alrededor del Origen.
		RadioPiezas = 280,
		-- Distancia mínima (en el plano) entre una pieza grande y el centro del
		-- camino, o el borde del lobby.
		DistanciaCamino = 45,
	}),

	-- Colores comunes (los del camino y los muros son de cada tema).
	ColorMuroLobby = Color3.fromRGB(150, 100, 60), -- cerco de madera
	ColorLinea = Color3.fromRGB(255, 255, 255),
	ColorCheckpoint = Color3.fromRGB(80, 160, 255),
	ColorLobby = Color3.fromRGB(110, 150, 80),
}

return table.freeze(ConfiguracionPista)

