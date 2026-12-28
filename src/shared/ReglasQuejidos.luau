--!strict
-- ReglasQuejidos
-- Las cuentas de los sonidos chistosos que suelta un corredor cuando le
-- pegan (SonidosCarrera): qué audio toca sin repetir el anterior, cuánto
-- varía el tono y si se puede sonar ahora (espera corta por corredor, una
-- espera mínima entre dos cualesquiera y un máximo a la vez, para que 8
-- corredores no saturen).
-- Sin nada de Roblox para poder probarlo (pruebas/ReglasQuejidos.prueba.luau).

local ReglasQuejidos = {}

export type Config = {
	EsperaPorCorredor: number,
	EsperaEntreTodos: number,
	MaximoALaVez: number,
	VariacionTono: number,
}

export type Estado = {
	-- El último audio que sonó (para no repetirlo).
	ultimo: number?,
	-- Cuándo sonó por última vez cada corredor (por nombre).
	ultimaVez: { [string]: number },
	-- Cuándo sonó el último de todos.
	ultimoDeTodos: number,
}

function ReglasQuejidos.nuevoEstado(): Estado
	return { ultimo = nil, ultimaVez = {}, ultimoDeTodos = -math.huge }
end

-- Elige un audio de la lista sin repetir el anterior (si hay más de uno).
-- "azar(n)" devuelve un entero de 1 a n. Lista vacía: nil (se usa el de
-- siempre).
function ReglasQuejidos.elegir(estado: Estado, lista: { number }, azar: (number) -> number): number?
	local opciones: { number } = {}
	for _, id in lista do
		if id ~= estado.ultimo and id > 0 then
			table.insert(opciones, id)
		end
	end
	if #opciones == 0 then
		-- Solo queda el mismo de antes (lista de uno): se repite.
		for _, id in lista do
			if id > 0 then
				table.insert(opciones, id)
			end
		end
	end
	if #opciones == 0 then
		return nil
	end
	local id = opciones[azar(#opciones)]
	estado.ultimo = id
	return id
end

-- ¿Puede sonar ahora el quejido de "quien"? "sonando" = cuántos suenan ya.
function ReglasQuejidos.puede(estado: Estado, quien: string, ahora: number, sonando: number, cfg: Config): boolean
	if sonando >= cfg.MaximoALaVez then
		return false
	end
	if ahora - estado.ultimoDeTodos < cfg.EsperaEntreTodos then
		return false
	end
	local antes = estado.ultimaVez[quien]
	if antes ~= nil and ahora - antes < cfg.EsperaPorCorredor then
		return false
	end
	return true
end

-- Anota que sonó.
function ReglasQuejidos.anotar(estado: Estado, quien: string, ahora: number)
	estado.ultimaVez[quien] = ahora
	estado.ultimoDeTodos = ahora
end

-- El tono de este uso: la velocidad base movida al azar hasta ±VariacionTono
-- ("u" es un número al azar de 0 a 1).
function ReglasQuejidos.tono(base: number, u: number, cfg: Config): number
	return base * (1 + (u * 2 - 1) * cfg.VariacionTono)
end

-- Qué grupo corresponde a un golpe: tumbado en el último tramo pesa más que
-- todo; si no, según cuánto lo levanta.
function ReglasQuejidos.grupoGolpe(subida: number, enTramoFinal: boolean, umbralVolando: number): string
	if enTramoFinal then
		return "TumbadoFinal"
	end
	return if subida >= umbralVolando then "SalirVolando" else "GolpeLeve"
end

return ReglasQuejidos
