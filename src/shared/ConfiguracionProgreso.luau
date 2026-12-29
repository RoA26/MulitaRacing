--!strict
-- ConfiguracionProgreso
-- Misiones diarias, récords personales y la tabla de mejores tiempos.
-- Todo se gana jugando: nada se compra y ninguna misión pide pagar.
-- Lo cuenta el servidor (ServicioDatos, ServicioTiempos); el cliente solo lo
-- muestra.

-- Qué cuenta cada misión. Lo avisa el servidor cuando pasa (EventosProgreso).
--   Carreras:  terminar una carrera (si la misión tiene Pista, solo en esa)
--   Podio:     terminar 1º, 2º o 3º
--   Ganar:     terminar 1º
--   Perfectos: un galope perfecto
--   Poderes:   usar un poder
--   Pique:     meter el pique (llenar la carga galopando)
export type TipoMision = "Carreras" | "Podio" | "Ganar" | "Perfectos" | "Poderes" | "Pique"

export type Mision = {
	Id: string,
	Texto: string,
	Tipo: TipoMision,
	-- Cuántas veces hay que hacerlo.
	Meta: number,
	-- Monedas al cumplirla (se cobran solas).
	Premio: number,
	-- Solo para "Carreras": la pista donde hay que correr (nil = cualquiera).
	Pista: string?,
}

local function mision(id: string, texto: string, tipo: TipoMision, meta: number, premio: number, pista: string?): Mision
	return table.freeze({ Id = id, Texto = texto, Tipo = tipo, Meta = meta, Premio = premio, Pista = pista })
end

local ConfiguracionProgreso = {
	-- ── Misiones diarias ──
	-- Cuántas hay cada día (las mismas para todos los jugadores ese día).
	MisionesPorDia = 3,
	-- El día cambia a esta hora UTC (0 = medianoche de Londres; 3 = medianoche
	-- de Argentina y Uruguay).
	HoraCambioUTC = 3,
	-- Las misiones posibles. Cada día se eligen MisionesPorDia distintas al azar
	-- (un azar que depende solo de la fecha: todos los servidores eligen igual).
	-- Si se cambia esta lista, las del día pueden cambiar: el progreso de una
	-- misión que ya no está se pierde (es solo de hoy).
	Misiones = table.freeze({
		mision("Carreras3", "Termina 3 carreras", "Carreras", 3, 60),
		mision("Carreras5", "Termina 5 carreras", "Carreras", 5, 100),
		mision("Podio1", "Termina en el podio", "Podio", 1, 60),
		mision("Podio3", "Termina 3 veces en el podio", "Podio", 3, 120),
		mision("Ganar1", "Gana una carrera", "Ganar", 1, 80),
		mision("Perfectos10", "Haz 10 galopes perfectos", "Perfectos", 10, 50),
		mision("Perfectos25", "Haz 25 galopes perfectos", "Perfectos", 25, 90),
		mision("Poderes5", "Usa 5 poderes", "Poderes", 5, 50),
		-- Los Id siguen siendo los de cuando eran duelos: así no se rompe lo
		-- guardado de nadie.
		mision("Duelos1", "Mete el pique", "Pique", 1, 60),
		mision("Duelos3", "Mete el pique 5 veces", "Pique", 5, 110),
		mision("Pradera2", "Termina 2 carreras en la Pradera", "Carreras", 2, 70, "Pradera"),
		mision("Canon2", "Termina 2 carreras en el Cañón", "Carreras", 2, 70, "Cañón"),
		mision("Glaciar2", "Termina 2 carreras en el Glaciar", "Carreras", 2, 70, "Glaciar"),
		mision("Volcan2", "Termina 2 carreras en el Volcán", "Carreras", 2, 70, "Volcán"),
	} :: { Mision }),

	-- ── Récords y tabla de mejores tiempos ──
	-- Ningún tiempo por debajo de esto (segundos) se guarda: es imposible
	-- correr 3 vueltas tan rápido, así que sería un error o una trampa que se
	-- escapó. Las IA más rápidas tardan unos 60 s en la pista más corta.
	TiempoMinimoValido = 30,
	-- Los tiempos se guardan en milésimas (la tabla ordenada solo guarda
	-- números enteros).
	-- Un almacén ordenado por pista: NombreTabla .. "_" .. número de pista.
	-- (Se usa el número y no el nombre porque "Cañón" lleva ñ y tilde.)
	NombreTabla = "MulitaRacing_Tiempos_v1",
	-- Cuántos tiempos muestra la tabla (más no entran en el panel de un celular).
	TamanoTabla = 8,
	-- Cada cuántos segundos se vuelve a leer la tabla (leer cuesta: Roblox
	-- limita cuántas lecturas por minuto hace un servidor).
	RefrescoTabla = 60,
}

return table.freeze(ConfiguracionProgreso)
