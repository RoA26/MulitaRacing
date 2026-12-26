--!strict
-- EventosProgreso
-- Un "tablero de avisos" para las misiones diarias: cuando pasa algo que
-- cuenta (un galope perfecto, un poder usado, un duelo ganado, una carrera
-- terminada), quien lo ve lo avisa aquí, y ServicioDatos lo anota.
-- ¿Por qué un módulo aparte? ControlGalope, ControlPoderes y ControlDuelo
-- avisan, y ServicioDatos escucha. Si se requirieran directamente, podrían
-- quedar en un círculo (A requiere a B que requiere a A) y Roblox no lo
-- permite. Este módulo no requiere a nadie.
-- Solo el servidor avisa: el cliente nunca puede sumar progreso.

local EventosProgreso = {}

-- Quién avisa: el jugador (nunca las IA, que no tienen misiones), qué pasó
-- (los tipos de ConfiguracionProgreso), cuántas veces y en qué pista.
type Escucha = (jugador: Player, tipo: string, cantidad: number, pista: string?) -> ()

local escuchas: { Escucha } = {}

function EventosProgreso.escuchar(funcion: Escucha)
	table.insert(escuchas, funcion)
end

-- "jugador" puede ser nil (una IA): entonces no pasa nada.
function EventosProgreso.avisar(jugador: Player?, tipo: string, cantidad: number?, pista: string?)
	if jugador == nil then
		return
	end
	for _, funcion in escuchas do
		-- task.spawn: si una escucha falla, no rompe al que avisó (por ejemplo,
		-- el galope sigue funcionando aunque guardar el progreso falle).
		task.spawn(funcion, jugador, tipo, cantidad or 1, pista)
	end
end

return EventosProgreso
