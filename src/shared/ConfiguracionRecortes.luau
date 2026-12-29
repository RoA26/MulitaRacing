--!strict
-- ConfiguracionRecortes
-- El estilo "papel recortado" de la interfaz: colores, letras, inclinaciones,
-- bordes, sombras y tiempos de las animaciones. Lo usan las piezas de
-- EstiloRecortes (cliente) y todo lo que se arma con ellas: GO BEYOND, el menú
-- y los velocímetros.
--
-- La idea: recortes de papel rojo, negro y blanco pegados con fuerza, cada
-- uno un poco torcido, con un borde blanco grueso y una sombra negra sólida
-- (sin difuminar). El amarillo se guarda para los premios y los puntos
-- máximos: si estuviera en todos lados, dejaría de llamar la atención.

local ConfiguracionRecortes = {
	-- ── Colores ──
	Negro = Color3.fromRGB(11, 10, 12), -- #0B0A0C
	Blanco = Color3.fromRGB(255, 255, 255), -- #FFFFFF
	Rojo = Color3.fromRGB(227, 6, 27), -- #E3061B
	RojoOscuro = Color3.fromRGB(161, 0, 20), -- #A10014
	Amarillo = Color3.fromRGB(255, 214, 10), -- #FFD60A (solo premios y máximos)
	-- Gris de una flecha fallada o sin responder.
	Gris = Color3.fromRGB(120, 116, 122),

	-- ── Letras (incluidas en Roblox: no hay que subir nada) ──
	-- Oswald en negrita es la base: angosta, entra mucho texto en poco lugar.
	-- Bangers, de historieta, solo en algunas letras de los títulos.
	FuenteBase = "rbxasset://fonts/families/Oswald.json",
	FuenteGrito = "rbxasset://fonts/families/Bangers.json",

	-- ── Forma ──
	-- Todo va torcido entre estos grados (a un lado o al otro).
	GiroMinimo = 2,
	GiroMaximo = 8,
	-- Borde blanco y sombra negra (en puntos de pantalla).
	Borde = 4,
	BordeChico = 2,
	Sombra = 6,
	-- Borde negro de las letras sin caja (UIStroke con esquinas en punta).
	BordeLetra = 3,

	-- ── Títulos de letras recortadas ──
	Titulo = table.freeze({
		-- Cada letra varía su tamaño entre estas proporciones del alto pedido.
		TamanoMinimo = 0.86,
		TamanoMaximo = 1.08,
		-- Probabilidad de que una letra lleve caja (si no, va suelta con borde
		-- negro) y de que use Bangers en vez de Oswald.
		ConCaja = 0.6,
		ConGrito = 0.3,
		-- Ancho de cada letra como proporción de su alto: Oswald es angosta.
		-- Las letras finas y las anchas tienen el suyo (ver EstiloRecortes).
		Ancho = 0.66,
		AnchoFina = 0.42,
		AnchoAncha = 0.86,
		AnchoEspacio = 0.32,
		-- Separación entre letras (negativa: se pisan un poco, como pegadas
		-- a mano).
		Separacion = -2,
		-- Caída: cada letra entra cada EntreLetras segundos, desde
		-- EscalaCaida veces su tamaño, en DuracionCaida segundos.
		EntreLetras = 0.045,
		EscalaCaida = 2.2,
		DuracionCaida = 0.25,
	}),

	-- ── Movimiento ──
	-- Entradas cortas que se pasan un poco y vuelven (Back, Out).
	EntradaRapida = 0.15,
	EntradaNormal = 0.25,
	EntradaLenta = 0.35,
	-- Sacudida de la interfaz al caer algo grande (nunca de la cámara):
	-- cuántos puntos se mueve y cuánto dura.
	SacudidaFuerza = 7,
	SacudidaDuracion = 0.18,

	-- ── Transición entre pantallas: una mancha negra que cubre y descubre ──
	Transicion = table.freeze({
		Cubrir = 0.3,
		Quieta = 0.08,
		Descubrir = 0.32,
		-- Con efectos reducidos: aparece y desaparece, sin moverse.
		Reducida = 0.15,
	}),
}

return table.freeze(ConfiguracionRecortes)
