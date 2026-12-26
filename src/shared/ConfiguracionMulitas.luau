--!strict
-- ConfiguracionMulitas
-- Las 4 mulitas que se pueden elegir. Solo cambia el ASPECTO: todas tienen el
-- mismo tamaño de choque y la misma física (ConfiguracionMulita.Apariencia y
-- .Manejo), así que corren exactamente igual. La prueba lo comprueba: un modelo
-- solo puede tener los campos de aspecto de abajo.
--
-- Cada mulita se arma con piezas simples pegadas a la caja de choque (que es
-- invisible): cuerpo, cuello, cabeza, hocico, orejas, crin, patas y cola, más
-- manchas o un lucero según el modelo. Las piezas no pesan ni chocan.
-- Medidas en studs; la caja de choque mide 3 de ancho, 4 de alto y 6 de largo.

export type Mancha = {
	-- Centro de la mancha respecto del centro de la mulita (-Z = adelante).
	Posicion: Vector3,
	Tamano: Vector3,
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
	LargoOrejas: number,
	AltoCrin: number,
	LargoCola: number,
	Manchas: { Mancha },
	-- Franja blanca en la frente.
	Lucero: boolean,
}

local function mancha(x: number, y: number, z: number, ancho: number, alto: number, largo: number): Mancha
	return table.freeze({ Posicion = Vector3.new(x, y, z), Tamano = Vector3.new(ancho, alto, largo) })
end

-- La clásica: marrón, de orejas muy largas.
local Parda: Modelo = {
	Nombre = "Mulita parda",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(120, 80, 50),
		Crin = Color3.fromRGB(60, 40, 25),
		Patas = Color3.fromRGB(80, 55, 35),
		Hocico = Color3.fromRGB(190, 160, 130),
		Manchas = Color3.fromRGB(120, 80, 50),
	}),
	LargoOrejas = 2.4,
	AltoCrin = 0.5,
	LargoCola = 2,
	Manchas = table.freeze({}),
	Lucero = false,
}

-- Gris con pintas oscuras, crin corta.
local Tordilla: Modelo = {
	Nombre = "Mulita tordilla",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(165, 165, 170),
		Crin = Color3.fromRGB(90, 90, 95),
		Patas = Color3.fromRGB(110, 110, 115),
		Hocico = Color3.fromRGB(70, 70, 75),
		Manchas = Color3.fromRGB(95, 95, 100),
	}),
	LargoOrejas = 1.8,
	AltoCrin = 0.35,
	LargoCola = 1.8,
	Manchas = table.freeze({
		mancha(1.31, 0.6, -0.4, 0.05, 0.5, 0.5),
		mancha(1.31, 0.1, 1.2, 0.05, 0.6, 0.6),
		mancha(-1.31, 0.5, 0.2, 0.05, 0.6, 0.5),
		mancha(-1.31, 0.0, 1.6, 0.05, 0.4, 0.5),
		mancha(0.5, 1.31, 0.8, 0.5, 0.05, 0.6),
		mancha(-0.4, 1.31, -0.6, 0.5, 0.05, 0.5),
	}),
	Lucero = false,
}

-- Blanca con grandes manchas marrones, cola larga.
local Overa: Modelo = {
	Nombre = "Mulita overa",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(240, 235, 225),
		Crin = Color3.fromRGB(110, 70, 40),
		Patas = Color3.fromRGB(240, 235, 225),
		Hocico = Color3.fromRGB(230, 190, 180),
		Manchas = Color3.fromRGB(140, 85, 45),
	}),
	LargoOrejas = 2.1,
	AltoCrin = 0.6,
	LargoCola = 2.6,
	Manchas = table.freeze({
		mancha(1.31, 0.4, 0.6, 0.05, 1.3, 1.8),
		mancha(-1.31, 0.2, -0.6, 0.05, 1.2, 1.5),
		mancha(0, 1.31, 1.4, 1.8, 0.05, 1.2),
	}),
	Lucero = false,
}

-- Negra con un lucero blanco y crin alta.
local Mora: Modelo = {
	Nombre = "Mulita mora",
	Colores = table.freeze({
		Cuerpo = Color3.fromRGB(35, 30, 30),
		Crin = Color3.fromRGB(15, 15, 15),
		Patas = Color3.fromRGB(25, 22, 22),
		Hocico = Color3.fromRGB(60, 55, 55),
		Manchas = Color3.fromRGB(245, 245, 245),
	}),
	LargoOrejas = 2,
	AltoCrin = 0.9,
	LargoCola = 2.3,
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

	-- Medidas de las piezas comunes a todos los modelos (posición respecto del
	-- centro de la caja de choque y tamaño). Las patas llegan justo al piso de la
	-- caja, así la mulita "pisa" donde de verdad choca.
	Piezas = table.freeze({
		Cuerpo = table.freeze({ Posicion = Vector3.new(0, 0.4, 0.4), Tamano = Vector3.new(2.6, 1.8, 4.2) }),
		Cuello = table.freeze({ Posicion = Vector3.new(0, 1.3, -1.6), Tamano = Vector3.new(1, 1.8, 1) }),
		Cabeza = table.freeze({ Posicion = Vector3.new(0, 1.7, -2.3), Tamano = Vector3.new(1.1, 1, 1.6) }),
		Hocico = table.freeze({ Posicion = Vector3.new(0, 1.45, -3), Tamano = Vector3.new(0.9, 0.7, 0.5) }),
		-- Una oreja (la otra es su espejo en X).
		Oreja = table.freeze({ Posicion = Vector3.new(0.35, 2.1, -2), Ancho = 0.3 }),
		Crin = table.freeze({ Posicion = Vector3.new(0, 1.9, -1.4), Ancho = 0.3, Largo = 1.6 }),
		-- Una pata (las otras tres, espejadas en X y en Z).
		Pata = table.freeze({ Posicion = Vector3.new(0.8, -1.2, 1.6), Tamano = Vector3.new(0.5, 1.6, 0.5) }),
		Cola = table.freeze({ Posicion = Vector3.new(0, 0.9, 2.5), Grosor = 0.3 }),
		Lucero = table.freeze({ Posicion = Vector3.new(0, 2.21, -2.4), Tamano = Vector3.new(0.3, 0.05, 1.2) }),
		-- Grados que se inclinan el cuello (hacia adelante) y la cola (hacia abajo).
		InclinacionCuello = 25,
		InclinacionCola = 35,
	}),
}

return table.freeze(ConfiguracionMulitas)
