--!strict
-- ConfiguracionTienda
-- Monedas, premios y skins. Solo cosméticos: las skins cambian los COLORES de la
-- mulita y nada más. Nada se compra con Robux, no hay cajas sorpresa y nada da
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
	Precio: number,
	Colores: Colores,
}

local function colores(cuerpo: Color3, crin: Color3, patas: Color3, hocico: Color3, manchas: Color3): Colores
	return table.freeze({ Cuerpo = cuerpo, Crin = crin, Patas = patas, Hocico = hocico, Manchas = manchas })
end

local rgb = Color3.fromRGB

local Skins: { [string]: Skin } = {
	Nieve = {
		Nombre = "Nieve",
		Precio = 100,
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
	},
}
for id, skin in Skins do
	Skins[id] = table.freeze(skin)
end

local ConfiguracionTienda = {
	-- Orden en que aparecen en la tienda.
	Orden = table.freeze({ "Nieve", "Menta", "Lavanda", "Brasa", "Medianoche", "Dorada" }),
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
