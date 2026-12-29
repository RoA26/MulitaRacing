--!strict
-- ConfiguracionPractica
-- La práctica corta para quien entra por primera vez, en el corral del lobby.
-- Enseña haciéndolo: manejar (pasar por 3 arcos), un galope perfecto, una
-- caja de poder, el duelo GO BEYOND y cambiar de poder con Q. Se puede saltar en
-- cualquier momento y repetir desde Opciones. No da monedas, ni misiones, ni
-- nada que sirva en la carrera: solo enseña.

local ConfiguracionPractica = {
	-- Los arcos del primer paso, desde el centro del corral (el corral mide
	-- 100 × 100; los lugares de aparición ocupan el medio, por eso los arcos
	-- van cerca de los bordes).
	Arcos = table.freeze({
		Vector3.new(-30, 0, -32),
		Vector3.new(30, 0, -32),
		Vector3.new(30, 0, 32),
	}),
	-- Distancia (studs) al centro del arco para que cuente como pasado.
	RadioArco = 8,
	AnchoArco = 12,
	AltoArco = 9,
	ColorArco = Color3.fromRGB(255, 210, 70),
	-- Los arcos que todavía no tocan se ven casi transparentes.
	TransparenciaArcoSiguiente = 0.8,

	-- La caja de práctica aparece adelante de tu mulita, a esta distancia,
	-- siempre dentro del corral (con este margen a los muros).
	DistanciaCaja = 25,
	MargenCaja = 10,
	-- El poder que da (solo para ver cómo se usa: en la práctica no hace
	-- nada más).
	PoderCaja = "Globo",
	-- Los dos del último paso (el activo y la reserva), para cambiarlos con
	-- Q. Tampoco hacen nada.
	PoderesCambio = table.freeze({ "Rebuzno", "Varilla" }),

	-- Segundos que se ve el "¡Bien!" entre un paso y el siguiente, y el
	-- mensaje final.
	PausaEntrePasos = 1.5,
	DuracionFinal = 4,
	-- Segundos después de llegar al corral (IR A LA PISTA) antes de empezar
	-- sola la primera vez (para que se vea el lobby).
	EsperaInicial = 3,
	-- Pedida desde el menú: cuánto se espera, como mucho, a que el servidor
	-- diga que llegaste al corral.
	EsperaLugar = 5,

	-- Panel arriba al centro (debajo de la hora de la sala).
	Arriba = 110,
	Ancho = 520,
	Alto = 74,
	TamanoTitulo = 16,
	TamanoTexto = 20,
	ColorFondo = Color3.fromRGB(20, 20, 20),
	TransparenciaFondo = 0.3,
	ColorTitulo = Color3.fromRGB(255, 210, 70),
	ColorTexto = Color3.fromRGB(255, 255, 255),
	ColorBien = Color3.fromRGB(120, 230, 120),
}

return table.freeze(ConfiguracionPractica)
