--!strict
-- ConfiguracionRompibles
-- Objetos del escenario que se rompen cuando una mulita pasa por encima: un
-- tipo por pista (fardos de pasto, vasijas, muñecos de nieve y rocas de piedra
-- pómez). Son solo de adorno:
--   - no chocan ni frenan a nadie (CanCollide apagado): romperlos no da
--     ventaja ni la quita, y nadie puede usarlos para trabarse o cortar camino;
--   - no dan premio;
--   - el servidor decide cuándo se rompen (mide la distancia, como con las cajas
--     de poderes) y los vuelve a poner un rato después;
--   - los pedazos que vuelan los dibuja cada cliente en su computadora, así el
--     servidor no tiene que mover piezas.

export type TipoRompible = {
	-- Lo que es, para leer el código ("Fardo de pasto").
	Nombre: string,
	-- "Block", "Ball" o "Cylinder" (los cilindros van parados).
	Forma: string,
	-- Ancho, alto y largo, en studs.
	Tamano: Vector3,
	Color: Color3,
	-- Nombre del material de Roblox ("Grass", "Slate"…).
	Material: string,
	-- En qué tramos de la pista hay uno (el tramo N va del punto N al N+1 de
	-- ConfiguracionPista). Se alternan: el primero a la derecha, el segundo a
	-- la izquierda, y así.
	Tramos: { number },
}

local function tipo(datos: TipoRompible): TipoRompible
	return table.freeze(datos)
end

local ConfiguracionRompibles = {
	-- Interruptor general: false = no hay objetos rompibles.
	Activados = true,

	-- Dónde van dentro de su tramo: en la mitad (0,5) y a esta distancia del
	-- centro del camino, hacia un costado (el camino mide 40: quedan cerca del
	-- muro, para romperlos a propósito y no por estar en el medio).
	Fraccion = 0.5,
	Lateral = 17,

	-- Se rompe si el centro de una mulita pasa a menos de esto del borde del
	-- objeto (studs): un roce también lo rompe.
	DistanciaRomper = 2.5,
	-- Segundos hasta que vuelve a aparecer.
	TiempoReaparicion = 8,

	-- Los pedazos (en cada cliente).
	Pedazos = 7,
	-- Cada pedazo mide esta fracción del objeto.
	TamanoPedazo = 0.35,
	-- Hasta dónde vuelan (studs) y cuánto tardan en desaparecer (segundos).
	DistanciaPedazos = 7,
	DuracionPedazos = 0.9,

	PorPista = table.freeze({
		Pradera = tipo({
			Nombre = "Fardo de pasto",
			Forma = "Block",
			Tamano = Vector3.new(4, 3, 3),
			Color = Color3.fromRGB(225, 195, 100),
			Material = "Grass",
			Tramos = table.freeze({ 2, 3, 5, 7, 9, 11, 13, 14 }),
		}),
		["Cañón"] = tipo({
			Nombre = "Vasija de barro",
			Forma = "Cylinder",
			Tamano = Vector3.new(3, 3.5, 3),
			Color = Color3.fromRGB(190, 100, 60),
			Material = "Slate",
			Tramos = table.freeze({ 2, 3, 5, 7, 9, 11, 12, 15 }),
		}),
		Glaciar = tipo({
			Nombre = "Muñeco de nieve",
			Forma = "Ball",
			Tamano = Vector3.new(3.5, 3.5, 3.5),
			Color = Color3.fromRGB(240, 248, 255),
			Material = "Snow",
			Tramos = table.freeze({ 2, 3, 5, 7, 9, 11, 13, 14 }),
		}),
		-- En el Volcán no hay ninguno en los tramos del puente (14 y 17), para
		-- no tapar la entrada del atajo.
		["Volcán"] = tipo({
			Nombre = "Roca de piedra pómez",
			Forma = "Ball",
			Tamano = Vector3.new(3, 3, 3),
			Color = Color3.fromRGB(95, 85, 80),
			Material = "Basalt",
			Tramos = table.freeze({ 2, 4, 6, 9, 11, 13, 15, 19, 20 }),
		}),
		-- En el Cielo, ninguno en los saltos ni en las rampas que llevan a
		-- ellos (4 y 9): un choque ahí te dejaría sin velocidad para saltar.
		Cielo = tipo({
			Nombre = "Nube de algodón",
			Forma = "Ball",
			Tamano = Vector3.new(3.5, 3.5, 3.5),
			Color = Color3.fromRGB(255, 235, 245),
			Material = "SmoothPlastic",
			Tramos = table.freeze({ 2, 3, 7, 12, 13, 15, 16 }),
		}),
	} :: { [string]: TipoRompible }),
}

return table.freeze(ConfiguracionRompibles)
