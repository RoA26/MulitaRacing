--!strict
-- ReglasVive200
-- Las cuentas de Vive200, sin nada de Roblox (se prueban con
-- pruebas/ReglasVive200.prueba.luau):
--   - el nivel de la racha: cada perfecto seguido sube uno, hasta el tope;
--     un débil o un perdido lo vuelven a 0 (el poder sigue);
--   - el turbo de cada nivel;
--   - el turbo que queda cuando ya llevabas uno (un débil nunca baja un
--     turbo más fuerte que siga andando);
--   - cuánto se gana (simulación simple, para el equilibrio).

local ReglasVive200 = {}

export type Config = {
	Duracion: number,
	Niveles: { number },
	DuracionTurbo: number,
}

-- El nivel después de un galope ("Perfecto", "Debil" o "Perdido").
function ReglasVive200.nivelSiguiente(nivel: number, resultado: string, config: Config): number
	if resultado == "Perfecto" then
		return math.min(nivel + 1, #config.Niveles)
	end
	return 0
end

-- La velocidad extra del turbo de un nivel (1 = el primer perfecto).
-- El nivel 0 no tiene turbo propio (0).
function ReglasVive200.turboDe(nivel: number, config: Config): number
	if nivel <= 0 then
		return 0
	end
	return config.Niveles[math.min(nivel, #config.Niveles)]
end

-- El turbo que queda: si el anterior sigue andando y es más fuerte, se
-- queda el anterior (con su final); si no, el nuevo.
-- Devuelve (extra, terminaEn).
function ReglasVive200.combinar(extraViejo: number, terminaViejo: number, extraNuevo: number, terminaNuevo: number, ahora: number): (number, number)
	if ahora < terminaViejo and extraViejo > extraNuevo then
		return extraViejo, terminaViejo
	end
	return extraNuevo, terminaNuevo
end

-- ¿Sigue activo el poder? "pausa" son los segundos que quedaban cuando
-- empezó GO BEYOND (nil si no está en pausa): en pausa no cuenta como
-- activo (el galope vuelve a las reglas de siempre), pero no se pierde.
function ReglasVive200.activo(hasta: number, pausa: number?, ahora: number): boolean
	return pausa == nil and ahora < hasta
end

-- Studs que gana una racha frente a no usar el poder: "resultados" es lo
-- que sale en cada anillo (uno por segundo, el primero se abre al
-- activarlo). Cada turbo dura DuracionTurbo, pero el siguiente lo
-- reemplaza al llegar (si no es más débil). Devuelve los studs extra.
function ReglasVive200.studsGanados(resultados: { string }, duracionAnillo: number, config: Config, extraDebil: number, duracionDebil: number): number
	-- Tramos de turbo: { desde, hasta, extra }.
	local tramos: { { number } } = {}
	local nivel = 0
	local extra, termina = 0, 0
	for i, resultado in resultados do
		-- Los anillos se abren mientras dura el poder.
		local abre = (i - 1) * duracionAnillo
		if abre >= config.Duracion then
			break
		end
		local t = abre + duracionAnillo
		nivel = ReglasVive200.nivelSiguiente(nivel, resultado, config)
		local nuevoExtra, nuevaDuracion = 0, 0
		if resultado == "Perfecto" then
			nuevoExtra, nuevaDuracion = ReglasVive200.turboDe(nivel, config), config.DuracionTurbo
		elseif resultado == "Debil" then
			nuevoExtra, nuevaDuracion = extraDebil, duracionDebil
		end
		if nuevoExtra > 0 then
			-- El turbo anterior corre hasta ahora (o hasta su final).
			local e, f = ReglasVive200.combinar(extra, termina, nuevoExtra, t + nuevaDuracion, t)
			if e ~= extra or f ~= termina then
				if termina > t and extra > 0 then
					-- Cortamos el tramo anterior en t.
					tramos[#tramos][2] = t
				end
				table.insert(tramos, { t, f, e })
			end
			extra, termina = e, f
		end
	end
	local total = 0
	for _, tramo in tramos do
		total += (tramo[2] - tramo[1]) * tramo[3]
	end
	return total
end

return ReglasVive200
