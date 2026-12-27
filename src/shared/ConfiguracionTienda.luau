--!strict
-- ConfiguracionTienda
-- Monedas, premios y skins. Solo cosméticos: las skins cambian los COLORES de la
-- mulita y, si quieren, el estilo de partes de la carreta (Partes), y nada más. Nada se compra con Robux, no hay cajas sorpresa y nada da
-- ventaja en la carrera (la prueba lo comprueba).

export type Colores = {
	Cuerpo: Color3,
	Crin: Color3,
	Patas: Color3,
	Hocico: Color3,
	Manchas: Color3,
}

export type Skin = {
	Nombre: string,
	-- Monedas. Las exclusivas tienen precio 0: no se venden.
	Precio: number,
	Colores: Colores,
	-- Skins por partes: el estilo de cada parte de la carreta que cambia, por
	-- ejemplo { Ruedas = "Dorada" } (los estilos están en
	-- ConfiguracionCarreta). Las partes que no nombra quedan como siempre.
	-- Nunca cambia el tamaño ni los choques: la carreta no choca.
	Partes: { [string]: string }?,
	-- Solo las exclusivas: cómo se consigue (se muestra en la tienda en vez
	-- del precio). Una exclusiva no se puede comprar.
	Exclusiva: string?,
}

local function colores(cuerpo: Color3, crin: Color3, patas: Color3, hocico: Color3, manchas: Color3): Colores
	return table.freeze({ Cuerpo = cuerpo, Crin = crin, Patas = patas, Hocico = hocico, Manchas = manchas })
end

local rgb = Color3.fromRGB

local Skins: { [string]: Skin } = {
	-- La primera skin se consigue en unas 3 carreras llegando a mitad de
	-- tabla (ver la prueba de la tienda): así el primer premio llega pronto.
	Nieve = {
		Nombre = "Nieve",
		Precio = 60,
		Colores = colores(rgb(245, 248, 255), rgb(200, 220, 240), rgb(225, 232, 245), rgb(255, 210, 215), rgb(170, 200, 235)),
	},
	Menta = {
		Nombre = "Menta",
		Precio = 150,
		Colores = colores(rgb(150, 225, 190), rgb(60, 150, 120), rgb(110, 190, 160), rgb(235, 250, 240), rgb(60, 150, 120)),
	},
	Lavanda = {
		Nombre = "Lavanda",
		Precio = 150,
		Colores = colores(rgb(190, 165, 230), rgb(110, 80, 160), rgb(150, 125, 200), rgb(240, 225, 250), rgb(110, 80, 160)),
	},
	Brasa = {
		Nombre = "Brasa",
		Precio = 200,
		Colores = colores(rgb(200, 70, 40), rgb(255, 170, 40), rgb(120, 40, 25), rgb(255, 210, 120), rgb(255, 170, 40)),
	},
	Medianoche = {
		Nombre = "Medianoche",
		Precio = 250,
		Colores = colores(rgb(30, 35, 75), rgb(150, 190, 255), rgb(20, 25, 55), rgb(90, 100, 160), rgb(220, 230, 255)),
	},
	Dorada = {
		Nombre = "Dorada",
		Precio = 300,
		Colores = colores(rgb(225, 180, 60), rgb(255, 235, 150), rgb(180, 135, 40), rgb(255, 240, 200), rgb(255, 235, 150)),
		-- La primera skin por partes: también dora el centro de las ruedas.
		Partes = table.freeze({ Ruedas = "Dorada" }),
	},
	-- Las 8 de la quinta tanda: también solo con monedas del juego.
	DulceDeLeche = {
		Nombre = "Dulce de leche",
		Precio = 150,
		Colores = colores(rgb(190, 130, 70), rgb(240, 215, 170), rgb(150, 95, 50), rgb(250, 235, 210), rgb(240, 215, 170)),
	},
	Yerba = {
		Nombre = "Yerba",
		Precio = 200,
		Colores = colores(rgb(110, 140, 60), rgb(200, 190, 110), rgb(75, 100, 40), rgb(225, 215, 150), rgb(200, 190, 110)),
	},
	Sandia = {
		Nombre = "Sandía",
		Precio = 200,
		Colores = colores(rgb(235, 80, 90), rgb(60, 150, 70), rgb(40, 110, 50), rgb(255, 190, 190), rgb(30, 30, 30)),
	},
	Cebra = {
		Nombre = "Cebra",
		Precio = 250,
		Colores = colores(rgb(240, 240, 240), rgb(25, 25, 25), rgb(40, 40, 40), rgb(200, 200, 200), rgb(25, 25, 25)),
	},
	Atardecer = {
		Nombre = "Atardecer",
		Precio = 250,
		Colores = colores(rgb(250, 140, 80), rgb(160, 70, 140), rgb(200, 90, 90), rgb(255, 210, 150), rgb(160, 70, 140)),
	},
	Tormenta = {
		Nombre = "Tormenta",
		Precio = 300,
		Colores = colores(rgb(90, 100, 115), rgb(240, 230, 120), rgb(55, 60, 75), rgb(170, 180, 190), rgb(240, 230, 120)),
	},
	Chicle = {
		Nombre = "Chicle",
		Precio = 350,
		Colores = colores(rgb(255, 150, 200), rgb(130, 210, 255), rgb(230, 110, 170), rgb(255, 225, 240), rgb(130, 210, 255)),
	},
	Lava = {
		Nombre = "Lava",
		Precio = 380,
		Colores = colores(rgb(45, 30, 30), rgb(255, 110, 20), rgb(30, 20, 20), rgb(120, 60, 40), rgb(255, 160, 40)),
	},
	-- Exclusiva: el premio de ganar una copa (ConfiguracionCopa.SkinGanador).
	-- Crema con crin violeta y cascos dorados: distinta de la Dorada, que se
	-- compra.
	Copa = {
		Nombre = "Campeona",
		Precio = 0,
		Colores = colores(rgb(250, 235, 185), rgb(150, 45, 200), rgb(225, 175, 40), rgb(255, 250, 235), rgb(150, 45, 200)),
		Exclusiva = "Gana una copa",
	},
}
for id, skin in Skins do
	Skins[id] = table.freeze(skin)
end

local ConfiguracionTienda = {
	-- Orden en que aparecen en la tienda.
	Orden = table.freeze({
		"Nieve",
		"Menta",
		"Lavanda",
		"DulceDeLeche",
		"Brasa",
		"Yerba",
		"Sandia",
		"Medianoche",
		"Cebra",
		"Atardecer",
		"Dorada",
		"Tormenta",
		"Chicle",
		"Lava",
		"Copa",
	}),
	Skins = table.freeze(Skins),

	-- Monedas por carrera, según el puesto de llegada (1º, 2º, …). Del 8º para
	-- abajo, el último valor. Quien no termina (se acabó el tiempo) recibe
	-- NoTermino. Solo los jugadores reciben monedas.
	Premios = table.freeze({
		PorPosicion = table.freeze({ 50, 40, 32, 26, 22, 18, 15, 12 }),
		NoTermino = 5,
	}),

	-- Tope de monedas guardadas (por si un error las inflara).
	MaximoMonedas = 1000000,

	-- ── Guardado (DataStore) ──
	NombreAlmacen = "MulitaRacing_Datos_v1",
	-- Versión del formato de los datos guardados (por si cambia en el futuro).
	VersionDatos = 1,
	-- Reintentos: si guardar o cargar falla (Roblox a veces está ocupado), se
	-- reintenta esperando cada vez el doble, hasta EsperaMaxima.
	Intentos = 5,
	EsperaInicial = 1,
	EsperaMaxima = 16,
	-- Cada cuántos segundos se guarda por las dudas (si hubo cambios).
	AutoguardadoCada = 120,

	-- ── Bloqueo de sesión (ReglasSesion) ──
	-- Cuánto dura la marca "estos datos los usa este servidor" si nadie la
	-- renueva. Cada autoguardado la renueva, así que tiene que ser bastante más
	-- larga que AutoguardadoCada (aquí, 3 veces). Si un servidor se cae sin
	-- soltarla, el jugador espera como mucho esto para que sus datos se guarden
	-- en otro servidor (mientras tanto juega igual, sin guardar).
	DuracionSesion = 360,
	-- Si al entrar la sesión la tiene otro servidor (normalmente el que acaba de
	-- dejar, que está guardando), se reintenta cada EsperaSesionOcupada segundos,
	-- hasta IntentosSesionOcupada veces (unos 30 s en total).
	EsperaSesionOcupada = 5,
	IntentosSesionOcupada = 7,
}

return table.freeze(ConfiguracionTienda)
