--!strict
-- Nombres
-- Los textos que servidor y clientes usan para entenderse: las fases de la
-- partida y los resultados del galope.
-- ¿Por qué aquí? Antes estaban escritos a mano en cada script. Un error de
-- tipeo ("Carerra") no da error en ningún lado: simplemente la pantalla nunca
-- se entera. Escribiendo Nombres.Fases.Carrera, si te equivocas, --!strict lo
-- marca en rojo.

local Nombres = {
	-- Fases de la partida (atributo "Fase" de ReplicatedStorage.EstadoPartida).
	Fases = table.freeze({
		Lobby = "Lobby",
		CuentaRegresiva = "CuentaRegresiva",
		Carrera = "Carrera",
		Fin = "Fin",
	}),

	-- Resultados del galope que el servidor manda por ResultadoGalope.
	Galope = table.freeze({
		Perfecto = "Perfecto",
		Debil = "Debil",
		Perdido = "Perdido",
		Rechazado = "Rechazado",
	}),

	-- Grupos de choque (PhysicsService) del atajo de la última vuelta: las
	-- puertas del atajo no chocan con las mulitas que corren la última vuelta.
	GruposChoque = table.freeze({
		PuertaAtajo = "PuertaAtajo",
		UltimaVuelta = "UltimaVuelta",
		-- Piezas que solo se ven (el conductor): no chocan con nada. Hace
		-- falta porque el Humanoid del avatar vuelve a prender CanCollide en
		-- el torso aunque lo apaguemos.
		Adornos = "Adornos",
	}),
}

return table.freeze(Nombres)
