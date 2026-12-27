--!strict
-- ReglasSala
-- Las cuentas de la sala de espera (el lobby), sin nada de Roblox, para
-- probarlas con luau (ver pruebas/ReglasSala.prueba.luau): qué pista gana la
-- votación, cuándo se acorta la cuenta porque todos están listos, cuántas IA
-- hacen falta y qué lugar de la parrilla toma alguien que llega durante la
-- cuenta regresiva. Las usa ServicioSala (y Partida).

local ReglasSala = {}

-- La pista ganadora. "votos" es la pista que votó cada jugador (cualquier
-- clave); "pistas", los nombres en el orden en que rotan; "siguiente", la que
-- tocaría por turno. Gana la más votada. En un empate gana "siguiente" si
-- está entre las empatadas (así, sin votos o con votos parejos, se sigue la
-- rotación de siempre); si no, la primera empatada en el orden de rotación.
-- Un voto a una pista que no existe no cuenta.
function ReglasSala.pistaGanadora(votos: { [any]: string }, pistas: { string }, siguiente: string): string
	local cuenta: { [string]: number } = {}
	for _, pista in votos do
		if table.find(pistas, pista) ~= nil then
			cuenta[pista] = (cuenta[pista] or 0) + 1
		end
	end
	local maximo = 0
	for _, n in cuenta do
		maximo = math.max(maximo, n)
	end
	if maximo == 0 or (cuenta[siguiente] or 0) == maximo then
		return siguiente
	end
	for _, pista in pistas do
		if (cuenta[pista] or 0) == maximo then
			return pista
		end
	end
	return siguiente
end

-- ¿Están todos listos? Hace falta al menos un jugador.
function ReglasSala.todosListos(listos: number, presentes: number): boolean
	return presentes > 0 and listos >= presentes
end

export type ConfigCuenta = {
	TiempoLobby: number,
	TiempoLobbyLleno: number,
	TiempoTodosListos: number,
	MinimoJugadores: number,
	MaximoJugadores: number,
}

-- La hora a la que termina la cuenta del lobby, o nil si no corre (no hay
-- suficientes jugadores). "finActual" es la de la vuelta anterior (nil = no
-- había empezado) y "espera", cuánto dura la cuenta entera (más corta entre
-- carreras de una copa). La cuenta nunca se alarga: se acorta si la sala se
-- llenó o si todos apretaron "Listo".
function ReglasSala.finCuenta(
	ahora: number,
	finActual: number?,
	espera: number,
	presentes: number,
	listos: number,
	cfg: ConfigCuenta
): number?
	if presentes < cfg.MinimoJugadores then
		return nil
	end
	local fin = finActual or (ahora + espera)
	if presentes >= cfg.MaximoJugadores then
		fin = math.min(fin, ahora + cfg.TiempoLobbyLleno)
	end
	if ReglasSala.todosListos(listos, presentes) then
		fin = math.min(fin, ahora + cfg.TiempoTodosListos)
	end
	return fin
end

-- Cuántas IA hacen falta para llenar la parrilla: hasta "llenarHasta"
-- corredores, sin pasar los lugares de la parrilla. Con la sala llena de
-- jugadores, ninguna; sin jugadores, ninguna (no se corre).
function ReglasSala.cantidadIA(jugadores: number, llenarHasta: number, lugares: number): number
	if jugadores <= 0 then
		return 0
	end
	return math.max(math.min(llenarHasta, lugares) - jugadores, 0)
end

-- Alguien entra durante la cuenta regresiva: ¿qué lugar de la parrilla toma?
-- El de la IA que sale más atrás (así nadie que ya estaba cambia de lugar y
-- el recién llegado no le quita la primera fila a nadie). "ocupantes" dice
-- para cada lugar si lo tiene una IA (true) o un jugador (false); un lugar
-- vacío no está. Devuelve nil si no hay ninguna IA para reemplazar (puestos
-- llenos: mira la carrera y corre la siguiente).
function ReglasSala.lugarParaRecienLlegado(ocupantes: { [number]: boolean }): number?
	local elegido: number? = nil
	for lugar, esIA in ocupantes do
		if esIA and (elegido == nil or lugar > elegido) then
			elegido = lugar
		end
	end
	return elegido
end

return ReglasSala
