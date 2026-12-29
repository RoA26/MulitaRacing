--!strict
-- ConfiguracionMulitas
-- Las 4 mulitas que se pueden elegir. Solo cambia el ASPECTO: todas tienen el
-- mismo tamaño de choque y la misma física (ConfiguracionMulita.Apariencia y
-- .Manejo), así que corren exactamente igual. La prueba lo comprueba: un modelo
-- solo puede tener los campos de aspecto de abajo.
--
-- La figura sale de la muestra mula.js (docs/referencias/mula.js): cuerpo
-- redondo, cuello con crin en mechones, cabeza grande con hocico claro, fosas,
-- quijada que abre, ojos blancos con pupila y párpado, orejas anchas con
-- punta, patas gruesas con cascos, cola en dos tramos y una manta del color
-- del modelo.
-- Las piezas cuelgan de ARTICULACIONES (Motor6D): cadera y rodilla en cada
-- pata, cuello, cabeza, quijada, orejas, párpados, pupilas y cola. Así cada
-- computadora mueve las patas y la cara por su cuenta (AnimacionMulita).
-- Medidas en studs; la caja de choque mide 3 de ancho, 4 de alto y 6 de largo.
-- Ejes: X = derecha, Y = arriba, -Z = adelante (los mismos de mula.js).

export type Mancha = {
	-- Centro de la mancha respecto del centro de la mulita (-Z = adelante).
	Posicion: Vector3,
	-- Cada mancha es una bola hundida en el cuerpo: lo que asoma por fuera se ve
	-- como una pinta redonda.
	Diametro: number,
}

-- Los colores van por "parte": las skins de la tienda cambian estos mismos
-- nombres.
export type Colores = {
	Cuerpo: Color3,
	Crin: Color3,
	Patas: Color3,
	Hocico: Color3,
	Manchas: Color3,
}

-- Lo que cambia la SILUETA de cada mulita (no solo el color): así se
-- reconocen de lejos, aunque lleven la misma skin.
export type Silueta = {
	-- Orejas: Escala sobre las de mula.js (nunca más de 1: ninguna más larga),
	-- Apertura = grados hacia afuera, Atras = grados extra hacia atrás
	-- (negativo = más paradas).
	Orejas: { Escala: number, Apertura: number, Atras: number },
	-- Crin: cuántos mechones por la nuca y su alto (1 = el de mula.js).
	Crin: { Mechones: number, Alto: number },
	-- Cola: largo del primer tramo (studs) y tamaño del mechón del final.
	Cola: { Largo: number, Punta: number },
	-- Proporciones: tamaño de la cabeza, largo del cuello y grosor de patas.
	Cabeza: number,
	Cuello: number,
	GrosorPatas: number,
}

export type Modelo = {
	Nombre: string,
	Colores: Colores,
	-- Color de la manta (sobre el lomo) y del moño de la cola. Es del modelo y no
	-- de la skin: así cada mulita se reconoce de lejos aunque tenga skin.
	ColorManta: Color3,
	Silueta: Silueta,
	Manchas: { Mancha },
	-- Franja blanca en la frente.
	Lucero: boolean,
}

local function mancha(x: number, y: number, z: number, diametro: number): Mancha
	return table.freeze({ Posicion = Vector3.new(x, y, z), Diametro = diametro })
end

local function silueta(s: Silueta): Silueta
	table.freeze(s.Orejas)
	table.freeze(s.Crin)
	table.freeze(s.Cola)
	return table.freeze(s)
end

-- La clásica: marrón, orejas grandes de mula.js, crin pareja. Manta roja.
local Parda: Modelo = {
	Nombre = "Mulita parda",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(154, 95, 52),
		Crin = Color3.fromRGB(46, 27, 20),
		Patas = Color3.fromRGB(107, 63, 36),
		Hocico = Color3.fromRGB(240, 207, 166),
		Manchas = Color3.fromRGB(154, 95, 52),
	}),
	ColorManta = Color3.fromRGB(215, 45, 45),
	Silueta = silueta({
		Orejas = { Escala = 1, Apertura = 20, Atras = 0 },
		Crin = { Mechones = 3, Alto = 1 },
		Cola = { Largo = 1.0, Punta = 1 },
		Cabeza = 1,
		Cuello = 1,
		GrosorPatas = 1,
	}),
	Manchas = table.freeze({}),
	Lucero = false,
}

-- Gris con pintas: orejas cortas abiertas a los lados, crin corta como
-- cepillo, cuello largo, cola corta con mechón grande. Manta azul.
local Tordilla: Modelo = {
	Nombre = "Mulita tordilla",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(170, 170, 176),
		Crin = Color3.fromRGB(80, 80, 86),
		Patas = Color3.fromRGB(105, 105, 112),
		Hocico = Color3.fromRGB(215, 212, 205),
		Manchas = Color3.fromRGB(100, 100, 108),
	}),
	ColorManta = Color3.fromRGB(35, 110, 230),
	Silueta = silueta({
		Orejas = { Escala = 0.8, Apertura = 40, Atras = -6 },
		Crin = { Mechones = 3, Alto = 0.6 },
		Cola = { Largo = 0.75, Punta = 1.3 },
		Cabeza = 0.92,
		Cuello = 1.12,
		GrosorPatas = 0.9,
	}),
	Manchas = table.freeze({
		mancha(0.85, 0.55, 0.95, 0.55),
		mancha(-0.86, 0.45, 0.9, 0.55),
		mancha(0.35, 1.15, 1.6, 0.55),
		mancha(-0.78, 0.6, -1.35, 0.5),
	}),
	Lucero = false,
}

-- Blanca con manchas marrones, robusta: patas gruesas, orejas caídas hacia
-- atrás, crin larga y cola larga. Manta verde.
local Overa: Modelo = {
	Nombre = "Mulita overa",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(240, 235, 225),
		Crin = Color3.fromRGB(110, 70, 40),
		Patas = Color3.fromRGB(235, 228, 215),
		Hocico = Color3.fromRGB(230, 185, 175),
		Manchas = Color3.fromRGB(140, 85, 45),
	}),
	ColorManta = Color3.fromRGB(40, 165, 75),
	Silueta = silueta({
		Orejas = { Escala = 0.9, Apertura = 28, Atras = 16 },
		Crin = { Mechones = 4, Alto = 1.15 },
		Cola = { Largo = 1.1, Punta = 1.1 },
		Cabeza = 1,
		Cuello = 0.95,
		GrosorPatas = 1.15,
	}),
	Manchas = table.freeze({
		mancha(0.5, 0.45, 1.3, 1.4),
		mancha(-0.55, 0.3, 1.9, 1.3),
		mancha(-0.55, 0.5, -1.45, 1.2),
	}),
	Lucero = false,
}

-- Negra con lucero: cabeza grande, orejas rectas y juntas, cresta alta de
-- crin. Manta amarilla.
local Mora: Modelo = {
	Nombre = "Mulita mora",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(40, 34, 34),
		Crin = Color3.fromRGB(15, 15, 15),
		Patas = Color3.fromRGB(28, 24, 24),
		Hocico = Color3.fromRGB(95, 84, 84),
		Manchas = Color3.fromRGB(245, 245, 245),
	}),
	ColorManta = Color3.fromRGB(250, 190, 30),
	Silueta = silueta({
		Orejas = { Escala = 0.9, Apertura = 8, Atras = -10 },
		Crin = { Mechones = 4, Alto = 1.6 },
		Cola = { Largo = 0.95, Punta = 0.9 },
		Cabeza = 1.1,
		Cuello = 1,
		GrosorPatas = 1,
	}),
	Manchas = table.freeze({}),
	Lucero = true,
}

local ConfiguracionMulitas = {
	-- Orden en que aparecen para elegir (y en que se reparten entre las IA).
	Orden = table.freeze({ "Parda", "Tordilla", "Overa", "Mora" }),
	PorDefecto = "Parda",
	Modelos = table.freeze({
		Parda = table.freeze(Parda),
		Tordilla = table.freeze(Tordilla),
		Overa = table.freeze(Overa),
		Mora = table.freeze(Mora),
	}),

	-- Límite de piezas por mulita (decisión 121): 45, y hasta 55 solo si los
	-- cuadros por segundo no bajan más de 1. La prueba cuenta las de cada modelo.
	PiezasMeta = 45,
	PiezasMaximo = 55,

	-- Medidas comunes a todos los modelos, las de mula.js. Posiciones respecto
	-- del centro de la caja de choque (o de la articulación que se indica). La
	-- caja va de -2 a 2 en Y: los cascos apoyan justo en el piso de la caja.
	Piezas = table.freeze({
		-- Cuerpo: un cilindro acostado (el barril) con una bola adelante (el
		-- pecho) y otra atrás (el anca). Las bolas de Roblox son redondas
		-- parejas: usan el diámetro de mula.js promediado.
		Barril = table.freeze({ Posicion = Vector3.new(0, 0.3, 0.2), Largo = 3.2, Diametro = 1.9 }),
		Pecho = table.freeze({ Posicion = Vector3.new(0, 0.35, -1.35), Diametro = 2.08 }),
		Anca = table.freeze({ Posicion = Vector3.new(0, 0.45, 1.75), Diametro = 2.12 }),

		-- Cuello: la articulación está en la base, inclinada hacia adelante.
		-- Las medidas de Alto y Centro se multiplican por el "Cuello" del modelo.
		Cuello = table.freeze({
			Base = Vector3.new(0, 0.6, -1.5),
			Inclinacion = -30,
			Tamano = Vector3.new(0.95, 2.1, 1.1),
			CentroY = 0.85,
			-- Mechones de crin: cuñas por la nuca, la primera a esta altura y
			-- cada una "Paso" más arriba, inclinadas hacia atrás.
			Mechon = table.freeze({ Tamano = Vector3.new(0.34, 0.75, 0.62), Y = 0.15, Paso = 0.5, Z = 0.62, Giro = 62 }),
		}),

		-- Cabeza: la articulación está arriba del cuello. Todo lo de la cabeza se
		-- mide desde ahí y se multiplica por la "Cabeza" del modelo.
		Cabeza = table.freeze({
			Arriba = Vector3.new(0, 1.75, -0.1),
			Inclinacion = -6,
			Craneo = table.freeze({ Tamano = Vector3.new(1.15, 1.15, 1.35), Posicion = Vector3.new(0, 0.1, -0.45) }),
			Hocico = table.freeze({ Tamano = Vector3.new(1.05, 0.72, 0.95), Posicion = Vector3.new(0, 0.02, -1.4) }),
			-- Quijada: su articulación y la pieza respecto de ella.
			Quijada = table.freeze({ Junta = Vector3.new(0, -0.3, -0.75), Tamano = Vector3.new(0.9, 0.26, 1.15), Posicion = Vector3.new(0, -0.13, -0.5) }),
			-- Los dientes asoman de la quijada: con la boca cerrada quedan dentro del
			-- hocico; al abrirla (turbo) se ven.
			Dientes = table.freeze({ Tamano = Vector3.new(0.72, 0.2, 0.14), Posicion = Vector3.new(0, 0.12, -1.0) }),
			-- Mechón de la frente (cuña inclinada hacia adelante).
			Mechon = table.freeze({ Tamano = Vector3.new(0.55, 0.8, 0.5), Posicion = Vector3.new(0, 0.75, -0.55), Giro = -48 }),
			-- Una fosa, un ojo y una oreja (el otro lado es su espejo en X).
			Fosa = table.freeze({ Diametro = 0.17, Posicion = Vector3.new(0.28, 0.18, -1.86) }),
			-- El ojo es un disco blanco mirando al costado, con la pupila negra
			-- un poco hacia afuera y el párpado (del color del cuerpo) encima.
			Ojo = table.freeze({
				Posicion = Vector3.new(0.58, 0.28, -0.62),
				Diametro = 0.6,
				Grosor = 0.22,
				Pupila = table.freeze({ Diametro = 0.3, Grosor = 0.12, Afuera = 0.1, Adelante = -0.08 }),
				Parpado = table.freeze({ Tamano = Vector3.new(0.34, 0.3, 0.66), Arriba = 0.32 }),
			}),
			-- Oreja de mula.js ya recortada (26 % más corta): la base es un bloque
			-- y la punta una cuña. Alto total = (Base + Punta) × Escala del modelo.
			Oreja = table.freeze({
				Posicion = Vector3.new(0.36, 0.6, 0.02),
				Ancho = 0.52,
				Grosor = 0.2,
				Base = 0.85,
				Punta = 0.78,
				-- Hacia atrás en reposo (grados).
				Atras = 28,
			}),
			Lucero = table.freeze({ Tamano = Vector3.new(0.34, 0.06, 0.9), Posicion = Vector3.new(0, 0.68, -0.6) }),
			-- Donde se atan las riendas: a los lados de la boca.
			Riendas = Vector3.new(0.54, -0.2, -1.5),
		}),

		-- Una pata (las otras tres, espejadas): cadera, muslo, rodilla, caña y
		-- casco. Las posiciones del muslo son desde la cadera; las de la caña,
		-- desde la rodilla. Casco.Y es la altura del centro del casco desde el
		-- centro de la caja (la usan otros scripts para saber dónde está el piso).
		Pata = table.freeze({
			X = 0.62,
			ZAdelante = -1.3,
			ZAtras = 1.7,
			CaderaY = -0.1,
			Muslo = table.freeze({ Y = -0.4, Tamano = Vector3.new(0.72, 1, 0.82) }),
			RodillaY = -0.85,
			Cana = table.freeze({ Y = -0.38, Tamano = Vector3.new(0.48, 0.85, 0.5) }),
			Casco = table.freeze({ Y = -1.82, DesdeRodilla = -0.87, Tamano = Vector3.new(0.66, 0.36, 0.74) }),
		}),
		ColorCasco = Color3.fromRGB(45, 38, 32),
		ColorOjo = Color3.fromRGB(255, 255, 255),
		ColorPupila = Color3.fromRGB(20, 18, 20),
		ColorDientes = Color3.fromRGB(255, 255, 255),

		-- Cola: sale de arriba del anca, inclinada hacia abajo; segundo tramo
		-- con el mechón (una cuña que se abre hacia la punta).
		Cola = table.freeze({ Base = Vector3.new(0, 1.0, 2.6), Inclinacion = 55, Grosor = 0.28, Mechon = Vector3.new(0.5, 0.75, 0.45) }),

		-- La manta: una tela sobre el lomo que cae por los dos costados. Y un moño
		-- en la base de la cola (desde la cámara de atrás se ve).
		Manta = table.freeze({ Z = -0.2, Largo = 1.6, AnchoArriba = 2.15, AltoCostado = 1.0, Grosor = 0.14, Y = 1.3 }),
		Mono = table.freeze({ Posicion = Vector3.new(0, 1.1, 2.5), Diametro = 0.55 }),
	}),
}

return table.freeze(ConfiguracionMulitas)
