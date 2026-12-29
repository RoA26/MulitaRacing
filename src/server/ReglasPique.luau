--!strict
-- ReglasPique
-- Las cuentas del pique: una pasiva que se carga galopando. Lógica pura (sin
-- Roblox), probada en pruebas/ReglasPique.prueba.luau. La usa ControlGalope,
-- que es donde el servidor ya decide si el galope salió perfecto o débil.
--
--   - Cada galope perfecto suma PorPerfecto, cada débil PorDebil; uno perdido
--     no suma ni resta.
--   - Al llegar a Maxima se activa solo, sin apretar nada, por Duracion
--     segundos. Mientras está activo no se carga; al activarse la carga
--     vuelve a 0, así que al terminar empieza otra vez desde 0.
--   - "Pelero": si todos los galopes que lo cargaron fueron perfectos.
--   - No se pierde por golpes, caídas ni por reaparecer (nadie la toca).

local ReglasPique = {}

-- Los números de ConfiguracionMulita.Pique.
export type Config = {
	Maxima: number,
	PorPerfecto: number,
	PorDebil: number,
	Duracion: number,
	FactorEspera: number,
	FactorRecarga: number,
}

export type Estado = {
	carga: number,
	-- Hasta qué hora está activo (0 = nunca se activó).
	hasta: number,
	-- ¿Todos los galopes que sumaron desde la última activación fueron
	-- perfectos? (Empieza en true: todavía no hubo ninguno débil.)
	soloPerfectos: boolean,
}

-- Estado del comienzo de cada carrera.
function ReglasPique.nuevo(): Estado
	return { carga = 0, hasta = 0, soloPerfectos = true }
end

function ReglasPique.activo(estado: Estado, ahora: number): boolean
	return ahora < estado.hasta
end

-- Suma un galope ("Perfecto", "Debil" o "Perdido"). Devuelve el estado nuevo
-- y, si con este galope se activó, true y si fue "pelero".
function ReglasPique.sumar(estado: Estado, resultado: string, ahora: number, config: Config): (Estado, boolean, boolean)
	if ReglasPique.activo(estado, ahora) then
		return estado, false, false
	end
	local suma = if resultado == "Perfecto" then config.PorPerfecto elseif resultado == "Debil" then config.PorDebil else 0
	if suma <= 0 then
		return estado, false, false
	end
	local soloPerfectos = estado.soloPerfectos and resultado == "Perfecto"
	local carga = estado.carga + suma
	if carga < config.Maxima then
		return { carga = carga, hasta = estado.hasta, soloPerfectos = soloPerfectos }, false, false
	end
	-- Se llenó: se activa y la carga vuelve a 0 (lo que sobra no se guarda).
	return { carga = 0, hasta = ahora + config.Duracion, soloPerfectos = true }, true, soloPerfectos
end

-- La espera entre galopes, con el pique activo o no.
function ReglasPique.espera(base: number, activo: boolean, config: Config): number
	return if activo then base * config.FactorEspera else base
end

-- Cuánto se multiplica la recarga de estamina.
function ReglasPique.factorRecarga(activo: boolean, config: Config): number
	return if activo then config.FactorRecarga else 1
end

return ReglasPique
