--!strict
-- ReglasSala
-- Las cuentas de la sala de espera (el lobby), sin nada de Roblox, para
-- probarlas con luau (ver pruebas/ReglasSala.prueba.luau): quién está en el
-- lobby y quién se apuntó, qué pista gana la votación, cuándo corre y cuándo
-- se acorta la cuenta, cuántas IA hacen falta y qué lugar de la parrilla toma
-- alguien que se apunta durante la cuenta regresiva. Las usa ServicioSala (y
-- Partida).
--
-- Desde la tanda 28, correr se PIDE: cada persona responde "Va" (¡ME APUNTO!)
-- o "NoVa" (ESTA NO), y solo corren los que dijeron "Va". Antes bastaba con
-- estar en el servidor: a los 15 segundos de entrar ya estabas corriendo.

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

-- Una persona, como la ve la sala (lo lee ServicioSala de sus atributos).
export type Persona = {
	-- Dónde está: "Menu" (en el menú de entrada) o "Lobby" (en el corral).
	lugar: string?,
	-- "Va", "NoVa" o nil (todavía no respondió: "PENSANDO").
	respuesta: string?,
	-- La pista que votó (nil = no votó).
	votoPista: string?,
	-- En la práctica de la primera vez.
	enPractica: boolean,
	-- Está corriendo una carrera (la de ahora).
	corriendo: boolean,
	-- Ya terminó de cargar el juego en su dispositivo.
	cargado: boolean,
}

-- ¿Está en el lobby? (No en el menú, ni en la práctica, ni corriendo.)
function ReglasSala.enLobby(p: Persona): boolean
	return p.cargado and not p.enPractica and not p.corriendo and p.lugar == "Lobby"
end

-- ¿Se apuntó a la próxima carrera? Solo cuenta si está en el lobby: quien
-- está en el menú, en la práctica o corriendo nunca entra a una carrera.
function ReglasSala.apuntado(p: Persona): boolean
	return ReglasSala.enLobby(p) and p.respuesta == "Va"
end

-- ¿Puede responder o votar ahora? Solo desde el lobby. Quien corre no puede:
-- su respuesta queda fija desde el 3, 2, 1 hasta que vuelva.
function ReglasSala.puedeResponder(p: Persona): boolean
	return ReglasSala.enLobby(p)
end

export type Resumen = {
	-- Personas en el lobby (las que pueden responder).
	enLobby: number,
	-- Las que dijeron "Va".
	apuntados: number,
	-- Las que ya respondieron algo ("Va" o "NoVa").
	respondieron: number,
	-- De las apuntadas, cuántas votaron pista.
	votaron: number,
}

function ReglasSala.resumir(personas: { Persona }): Resumen
	local r = { enLobby = 0, apuntados = 0, respondieron = 0, votaron = 0 }
	for _, p in personas do
		if ReglasSala.enLobby(p) then
			r.enLobby += 1
			if p.respuesta == "Va" or p.respuesta == "NoVa" then
				r.respondieron += 1
			end
			if p.respuesta == "Va" then
				r.apuntados += 1
				if p.votoPista ~= nil then
					r.votaron += 1
				end
			end
		end
	end
	return r
end

export type ConfigCuenta = {
	TiempoLobby: number,
	TiempoLobbyLleno: number,
	TiempoTodosListos: number,
	MinimoJugadores: number,
	MaximoJugadores: number,
}

-- La hora a la que termina la cuenta del lobby, o nil si no corre.
--   - Empieza cuando se apunta el primero ("espera" segundos: TiempoLobby,
--     o menos entre carreras de una copa).
--   - Si nadie queda apuntado, se cancela (nil).
--   - Se acorta a TiempoLobbyLleno si los apuntados llenan la carrera.
--   - Se acorta a TiempoTodosListos si todos los del lobby ya respondieron y
--     los que van ya votaron pista ("hayVotoPista" = false cuando no se vota,
--     entre carreras de una copa). Quien está en el menú no cuenta como
--     pendiente: no está en el lobby.
-- La cuenta nunca se alarga.
function ReglasSala.finCuenta(
	ahora: number,
	finActual: number?,
	espera: number,
	resumen: Resumen,
	hayVotoPista: boolean,
	cfg: ConfigCuenta
): number?
	if resumen.apuntados < cfg.MinimoJugadores then
		return nil
	end
	local fin = finActual or (ahora + espera)
	if resumen.apuntados >= cfg.MaximoJugadores then
		fin = math.min(fin, ahora + cfg.TiempoLobbyLleno)
	end
	local todosRespondieron = resumen.respondieron >= resumen.enLobby
	local todosVotaron = not hayVotoPista or resumen.votaron >= resumen.apuntados
	if todosRespondieron and todosVotaron then
		fin = math.min(fin, ahora + cfg.TiempoTodosListos)
	end
	return fin
end

-- Una copa entre carreras se cancela si ya no queda nadie apuntado (todos se
-- fueron al menú o dijeron "ESTA NO"): si no, quedaría trabada esperando.
function ReglasSala.copaAbandonada(copaEnCurso: boolean, resumen: Resumen): boolean
	return copaEnCurso and resumen.apuntados == 0
end

-- Al largar: de los apuntados, los que no cupieron (más de 8) siguen
-- apuntados para la siguiente. Devuelve esos.
function ReglasSala.siguenApuntados<T>(apuntados: { T }, elegidos: { T }): { T }
	local quedan: { T } = {}
	for _, p in apuntados do
		if table.find(elegidos, p) == nil then
			table.insert(quedan, p)
		end
	end
	return quedan
end

-- Cuántas IA hacen falta para llenar la parrilla: hasta "llenarHasta"
-- corredores, sin pasar los lugares de la parrilla. "jugadores" son los
-- apuntados. Con la carrera llena de personas, ninguna; sin apuntados,
-- ninguna (no se corre).
function ReglasSala.cantidadIA(jugadores: number, llenarHasta: number, lugares: number): number
	if jugadores <= 0 then
		return 0
	end
	return math.max(math.min(llenarHasta, lugares) - jugadores, 0)
end

-- Alguien se apunta durante la cuenta regresiva: ¿qué lugar de la parrilla toma?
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
