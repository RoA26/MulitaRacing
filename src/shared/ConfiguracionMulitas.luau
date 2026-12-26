--!strict
-- ConfiguracionMulitas
-- Las 4 mulitas que se pueden elegir. Solo cambia el ASPECTO: todas tienen el
-- mismo tamaño de choque y la misma física (ConfiguracionMulita.Apariencia y
-- .Manejo), así que corren exactamente igual. La prueba lo comprueba: un modelo
-- solo puede tener los campos de aspecto de abajo.
--
-- Cada mulita se arma con piezas simples pegadas a la caja de choque (que es
-- invisible): cuerpo redondo, cuello, cabeza larga, hocico, ojos, orejas, crin,
-- patas con cascos, cola con mechón y una manta del color del modelo, más
-- manchas o un lucero según el modelo. Las piezas no pesan ni chocan.
-- Medidas en studs; la caja de choque mide 3 de ancho, 4 de alto y 6 de largo.

export type Mancha = {
	-- Centro de la mancha respecto del centro de la mulita (-Z = adelante).
	Posicion: Vector3,
	-- Cada mancha es una bola hundida en el cuerpo: lo que asoma por fuera se ve
	-- como una pinta redonda. (Una placa plana no sirve: el cuerpo es redondo y
	-- quedaría flotando.)
	Diametro: number,
}

-- Los colores van por "parte": las skins de la tienda (fase 7) cambian estos
-- mismos nombres.
export type Colores = {
	Cuerpo: Color3,
	Crin: Color3,
	Patas: Color3,
	Hocico: Color3,
	Manchas: Color3,
}

export type Modelo = {
	Nombre: string,
	Colores: Colores,
	-- Color de la manta (sobre el lomo) y del moño de la cola. Es del modelo y no
	-- de la skin: así cada mulita se reconoce de lejos aunque tenga skin, y desde
	-- la cámara de atrás se ve el moño.
	ColorManta: Color3,
	LargoOrejas: number,
	AltoCrin: number,
	LargoCola: number,
	Manchas: { Mancha },
	-- Franja blanca en la frente.
	Lucero: boolean,
}

local function mancha(x: number, y: number, z: number, diametro: number): Mancha
	return table.freeze({ Posicion = Vector3.new(x, y, z), Diametro = diametro })
end

-- La clásica: marrón, de orejas muy largas. Manta roja.
local Parda: Modelo = {
	Nombre = "Mulita parda",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(125, 82, 50),
		Crin = Color3.fromRGB(55, 36, 22),
		Patas = Color3.fromRGB(85, 56, 35),
		Hocico = Color3.fromRGB(200, 170, 140),
		Manchas = Color3.fromRGB(125, 82, 50),
	}),
	ColorManta = Color3.fromRGB(215, 45, 45),
	LargoOrejas = 2.2,
	AltoCrin = 0.45,
	LargoCola = 1.8,
	Manchas = table.freeze({}),
	Lucero = false,
}

-- Gris con pintas oscuras, crin corta. Manta azul.
local Tordilla: Modelo = {
	Nombre = "Mulita tordilla",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(170, 170, 176),
		Crin = Color3.fromRGB(80, 80, 86),
		Patas = Color3.fromRGB(105, 105, 112),
		Hocico = Color3.fromRGB(75, 75, 80),
		Manchas = Color3.fromRGB(100, 100, 108),
	}),
	ColorManta = Color3.fromRGB(35, 110, 230),
	LargoOrejas = 1.7,
	AltoCrin = 0.3,
	LargoCola = 1.6,
	Manchas = table.freeze({
		mancha(0.82, 0.55, 0.95, 0.5),
		mancha(-0.83, 0.45, 0.9, 0.5),
		mancha(0.8, 0.0, 1.5, 0.45),
		mancha(-0.82, 0.05, 1.55, 0.45),
		mancha(0.35, 1.15, 1.6, 0.5),
		mancha(-0.4, 1.15, 2.0, 0.45),
		mancha(0.75, 0.55, -1.4, 0.45),
		mancha(-0.75, 0.6, -1.35, 0.45),
	}),
	Lucero = false,
}

-- Blanca con grandes manchas marrones, cola larga. Manta verde.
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
	LargoOrejas = 2,
	AltoCrin = 0.55,
	LargoCola = 2.3,
	Manchas = table.freeze({
		mancha(0.5, 0.45, 1.3, 1.4),
		mancha(-0.55, 0.3, 1.9, 1.3),
		mancha(0.15, 1.0, 2.1, 1.1),
		mancha(-0.55, 0.5, -1.45, 1.2),
	}),
	Lucero = false,
}

-- Negra con un lucero blanco y crin alta. Manta amarilla.
local Mora: Modelo = {
	Nombre = "Mulita mora",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(40, 34, 34),
		Crin = Color3.fromRGB(15, 15, 15),
		Patas = Color3.fromRGB(28, 24, 24),
		Hocico = Color3.fromRGB(75, 66, 66),
		Manchas = Color3.fromRGB(245, 245, 245),
	}),
	ColorManta = Color3.fromRGB(250, 190, 30),
	LargoOrejas = 1.9,
	AltoCrin = 0.8,
	LargoCola = 2,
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

	-- Medidas de las piezas comunes a todos los modelos. Posiciones respecto del
	-- centro de la caja de choque (X = derecha, Y = arriba, -Z = adelante). La
	-- caja va de -2 a 2 en Y: los cascos apoyan justo en el piso de la caja, así
	-- la mulita "pisa" donde de verdad choca.
	-- Las piezas de la cabeza (hocico, ojos, orejas, lucero) se miden desde el
	-- centro de la cabeza y se inclinan con ella.
	Piezas = table.freeze({
		-- El cuerpo es un cilindro acostado (el barril) con una bola adelante (el
		-- pecho) y otra atrás (el anca): así queda redondo como el de una mula.
		Barril = table.freeze({ Posicion = Vector3.new(0, 0.3, 0.2), Largo = 3.2, Diametro = 1.9 }),
		Pecho = table.freeze({ Posicion = Vector3.new(0, 0.35, -1.35), Diametro = 1.95 }),
		Anca = table.freeze({ Posicion = Vector3.new(0, 0.45, 1.75), Diametro = 2 }),
		Cuello = table.freeze({ Posicion = Vector3.new(0, 1.25, -1.85), Tamano = Vector3.new(0.85, 2, 1) }),
		-- La cabeza de una mula es larga y va con la nariz hacia abajo.
		Cabeza = table.freeze({ Posicion = Vector3.new(0, 2, -2.7), Tamano = Vector3.new(0.9, 0.9, 1.7) }),
		Hocico = table.freeze({ Posicion = Vector3.new(0, -0.05, -0.7), Tamano = Vector3.new(0.95, 0.8, 0.5) }),
		-- Un ojo (el otro es su espejo en X).
		Ojo = table.freeze({ Posicion = Vector3.new(0.45, 0.2, -0.1), Diametro = 0.26 }),
		-- Una oreja (la otra es su espejo en X): la base sobre la cabeza, hacia atrás.
		Oreja = table.freeze({ Posicion = Vector3.new(0.27, 0.4, 0.55), Ancho = 0.34, Grosor = 0.14, Apertura = 15, Atras = 45 }),
		Lucero = table.freeze({ Posicion = Vector3.new(0, 0.46, -0.3), Tamano = Vector3.new(0.3, 0.05, 1) }),
		-- La crin va por la nuca (detrás del cuello) y un mechón entre las orejas.
		Crin = table.freeze({ Ancho = 0.26, Largo = 1.9 }),
		Mechon = table.freeze({ Posicion = Vector3.new(0, 0.5, 0.35), Tamano = Vector3.new(0.3, 0.3, 0.45) }),
		-- Una pata (las otras tres, espejadas): muslo, caña y casco.
		Pata = table.freeze({
			X = 0.62,
			ZAdelante = -1.3,
			ZAtras = 1.7,
			Muslo = table.freeze({ Y = -0.5, Tamano = Vector3.new(0.6, 0.9, 0.65) }),
			Cana = table.freeze({ Y = -1.25, Tamano = Vector3.new(0.42, 0.9, 0.42) }),
			Casco = table.freeze({ Y = -1.85, Tamano = Vector3.new(0.52, 0.3, 0.58) }),
		}),
		ColorCasco = Color3.fromRGB(45, 38, 32),
		ColorOjo = Color3.fromRGB(20, 18, 18),
		-- La cola sale de arriba del anca, inclinada hacia abajo, con un mechón al
		-- final (las mulas tienen la cola como la de un burro).
		Cola = table.freeze({ Posicion = Vector3.new(0, 1.0, 2.6), Grosor = 0.28, DiametroPunta = 0.6 }),
		-- La manta: una tela sobre el lomo que cae por los dos costados, con un
		-- ribete blanco abajo. Y un moño en la base de la cola.
		Manta = table.freeze({ Z = -0.2, Largo = 1.6, AnchoArriba = 2.1, AltoCostado = 1.0, Grosor = 0.12 }),
		ColorRibete = Color3.fromRGB(250, 250, 245),
		Mono = table.freeze({ Posicion = Vector3.new(0, 1.1, 2.55), Diametro = 0.55 }),
		-- Grados que se inclinan el cuello (hacia adelante), la cabeza (nariz
		-- abajo) y la cola (hacia abajo).
		InclinacionCuello = 30,
		InclinacionCabeza = 30,
		InclinacionCola = 35,
	}),
}

return table.freeze(ConfiguracionMulitas)
