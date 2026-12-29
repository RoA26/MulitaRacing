--!strict
-- ConfiguracionPersonajesIA
-- Cómo se ve el conductor de cada mulita de la IA: un personaje R15 armado
-- con una descripción (HumanoidDescription), como un avatar de jugador.
--
-- Reglas para elegir la ropa:
--   - Solo artículos del catálogo creados por la cuenta Roblox (creador
--     Id 1). Cada número de aquí se comprobó en Studio con
--     MarketplaceService:GetProductInfoAsync (Creator.Id == 1 y el tipo
--     correcto: 8 sombrero, 41 pelo, 11 camisa, 12 pantalón).
--   - Nada de usuarios reales ni personajes de series.
--   - Cada uno se tiene que reconocer DE ESPALDAS (así los ves corriendo):
--     por eso cada uno tiene una silueta de cabeza distinta (sombrero o
--     peinado) y una camisa de otro color.
-- Los artículos pagos también sirven: se usan para armar un personaje del
-- juego, no se le dan a nadie.

local rgb = Color3.fromRGB

export type Personaje = {
	-- Color de la piel (cabeza, brazos y piernas).
	Piel: Color3,
	-- Camisa del catálogo (0 = sin camisa: remera lisa del color
	-- ColorRemera; Roblox tiene solo 14 camisas clásicas y casi todas son
	-- azules o negras de espaldas).
	Camisa: number,
	ColorRemera: Color3,
	Pantalon: number,
	-- Pelo (0 = sin pelo) y sombrero (0 = sin sombrero).
	Pelo: number,
	Sombrero: number,
}

local function personaje(datos: Personaje): Personaje
	return table.freeze(datos)
end

-- Por nombre de la IA (los de ConfiguracionIA.Nombres).
local personajes: { [string]: Personaje } = {
	-- Sombrero de paja ancho y suéter verde.
	Pocha = personaje({
		Piel = rgb(234, 184, 146),
		Camisa = 382538059, -- Suéter verde
		ColorRemera = rgb(0, 0, 0), -- no se usa (lleva camisa)
		Pantalon = 382537806, -- Vaqueros cortos
		Pelo = 9244097555, -- Coleta - Café
		Sombrero = 116778296, -- Sombrero de paja de ala ancha
	}),
	-- Afro grande y camisa azul con negro.
	Rulo = personaje({
		Piel = rgb(124, 80, 52),
		Camisa = 0, -- remera lisa morada (la de motociclista es negra de espaldas)
		ColorRemera = rgb(120, 60, 170),
		Pantalon = 144076760, -- Jeans verdes oscuro
		Pelo = 7193450455, -- Afro rizado - Negro
		Sombrero = 0,
	}),
	-- Pelo en punta rubio y camiseta roja.
	Chispa = personaje({
		Piel = rgb(245, 205, 172),
		Camisa = 0, -- remera lisa roja (la de pizza es azul de espaldas)
		ColorRemera = rgb(215, 45, 40),
		Pantalon = 398635338, -- Pantalones de patinador rotos
		Pelo = 376524487, -- Pelo pincho rubio
		Sombrero = 0,
	}),
	-- Trenzas coloradas y camiseta verde azulada.
	Canela = personaje({
		Piel = rgb(198, 134, 94),
		Camisa = 382537702, -- Camiseta azul verdosa
		ColorRemera = rgb(0, 0, 0), -- no se usa (lleva camisa)
		Pantalon = 382537569, -- Pantalones vaqueros negros
		Pelo = 3814476174, -- Trenzas coloradas
		Sombrero = 0,
	}),
	-- Sombrero de vaquero marrón y camisa a cuadros azul.
	Tero = personaje({
		Piel = rgb(214, 160, 120),
		Camisa = 398635081, -- Camiseta azul de cuadros
		ColorRemera = rgb(0, 0, 0), -- no se usa (lleva camisa)
		Pantalon = 129458426, -- Pantalones vaqueros
		Pelo = 0,
		Sombrero = 1029597, -- Sombrero de vaquero marrón
	}),
	-- Gorro de colores y rayas grises con chaqueta de jean.
	Bataraz = personaje({
		Piel = rgb(160, 106, 72),
		Camisa = 144076436, -- Camisa de rayas grises con chaqueta de jeans
		ColorRemera = rgb(0, 0, 0), -- no se usa (lleva camisa)
		Pantalon = 398633812, -- Pantalones vaqueros negros con zapatos blancos
		Pelo = 0,
		Sombrero = 27456067, -- Gorro de colores vivos
	}),
	-- Moño alto con corona de flores y chamarra gris pastel.
	["Ñata"] = personaje({
		Piel = rgb(240, 196, 160),
		Camisa = 398634295, -- Top pastel lluvia de estrellas con chamarra gris
		ColorRemera = rgb(0, 0, 0), -- no se usa (lleva camisa)
		Pantalon = 398634487, -- Vaqueros tu hermoso yo
		Pelo = 9174354743, -- Moño alto - Negro
		Sombrero = 100932329, -- Corona de flores rosas
	}),
	-- Bandana y rastas, chamarra negra.
	Pampa = personaje({
		Piel = rgb(92, 60, 40),
		Camisa = 382538295, -- Camiseta de guitarra con chamarra negra
		ColorRemera = rgb(0, 0, 0), -- no se usa (lleva camisa)
		Pantalon = 382538503, -- Pantalones vaqueros negros con zapatos blancos
		Pelo = 9174355709, -- Dreads laterales - Negros
		Sombrero = 22960008, -- Bandana de motorista
	}),
}

return table.freeze({
	Personajes = table.freeze(personajes),
	-- Segundos de espera entre armar un personaje y el siguiente: se arman
	-- de a uno, de fondo, al arrancar el servidor (cada uno pide sus piezas
	-- a Roblox), para no trabar el juego.
	EsperaEntrePersonajes = 0.5,
})
