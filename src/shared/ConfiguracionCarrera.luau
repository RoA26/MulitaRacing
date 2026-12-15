--!strict
-- ConfiguracionCarrera
-- Los números de las reglas de la carrera: vueltas, tiempos, cuentas regresivas.
-- Está en "shared" porque el servidor los usa para las reglas y el cliente para
-- mostrarlos (por ejemplo, "Vuelta 2/3").

local ConfiguracionCarrera = {
	-- Vueltas para terminar la carrera.
	Vueltas = 3,

	-- Si una mulita avanza más que esto (en studs) entre dos revisiones, no
	-- cuenta como cruce de checkpoint: fue un teletransporte (al reaparecer) o
	-- una trampa. A toda velocidad una mulita avanza unos 2 studs por cuadro;
	-- dejamos mucho margen porque al servidor las posiciones le llegan "a saltos".
	MaximoAvancePorCuadro = 25,
}

return table.freeze(ConfiguracionCarrera)
