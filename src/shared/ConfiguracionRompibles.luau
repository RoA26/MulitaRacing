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

-- Cómo se ve un objeto.
export type Apariencia = {
	-- Lo que es, para leer el código ("Fardo de pasto").
	Nombre: string,
	-- "Block", "Ball" o "Cylinder". Los cilindros van parados: su alto es
	-- Tamano.X y su diámetro, Tamano.Y (así es un cilindro de Roblox).
	Forma: string,
	-- Ancho, alto y largo, en studs (ver arriba para los cilindros).
	Tamano: Vector3,
	Color: Color3,
	-- Nombre del material de Roblox ("Grass", "Slate"…).
	Material: string,
}

export type TipoRompible = {
	Nombre: string,
	Forma: string,
	Tamano: Vector3,
	Color: Color3,
	Material: string,
	-- En qué tramos de la pista hay uno (el tramo N va del punto N al N+1 de
	-- ConfiguracionPista). Se alternan: el primero a la derecha, el segundo a
	-- la izquierda, y así.
	Tramos: { number },
	-- (Opcional) A qué distancia del centro del camino va cada uno, con signo
	-- (+ = derecha), en vez de alternar a Lateral. Uno por tramo.
	Laterales: { number }?,
	-- (Opcional) Otras apariencias: los objetos van tomando, por turno, la de
	-- arriba y estas (barril, llanta, cono, barril…).
	Apariencias: { Apariencia }?,
	-- (Opcional) true = al chocarlo no se rompe en pedazos: sale volando
	-- entero, dando vueltas (ver Vuelo).
	Vuela: boolean?,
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

	-- Los que vuelan enteros (en cada cliente, sin física: no traban a nadie).
	-- Salen en la dirección de la mulita que los chocó: Velocidad hacia
	-- adelante, Subida hacia arriba (studs/s), girando Giro vueltas por
	-- segundo. Duran Duracion segundos y se desvanecen al final.
	Vuelo = table.freeze({
		Velocidad = 40,
		Subida = 45,
		Giro = 2,
		Duracion = 1.4,
		Gravedad = 90,
	}),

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
		-- En el Óvalo: barriles, llantas y conos, que salen volando. Nada en
		-- los tramos del atajo (3 y 10) ni en la parrilla (1). En las curvas
		-- van por abajo (-12, la línea corta) o al medio-arriba (8): ahí no
		-- hay cajas. En las rectas, contra el muro (±17), lejos de las cajas.
		["Óvalo del Pelero"] = tipo({
			Nombre = "Barril",
			Forma = "Cylinder",
			Tamano = Vector3.new(3.4, 3, 3),
			Color = Color3.fromRGB(40, 90, 200),
			Material = "Metal",
			Tramos = table.freeze({ 2, 5, 6, 7, 8, 11, 12, 14, 15, 16, 17, 18 }),
			Laterales = table.freeze({ 17, -12, -12, 8, -12, -17, 17, -12, -12, 8, -12, -12 }),
			Apariencias = table.freeze({
				table.freeze({
					Nombre = "Llanta",
					Forma = "Cylinder",
					Tamano = Vector3.new(1.4, 3.2, 3.2),
					Color = Color3.fromRGB(30, 30, 32),
					Material = "Rubber",
				}),
				table.freeze({
					Nombre = "Cono",
					Forma = "Cylinder",
					Tamano = Vector3.new(3, 1.4, 1.4),
					Color = Color3.fromRGB(255, 120, 20),
					Material = "SmoothPlastic",
				}),
			}),
			Vuela = true,
		}),
	} :: { [string]: TipoRompible }),
}

return table.freeze(ConfiguracionRompibles)
