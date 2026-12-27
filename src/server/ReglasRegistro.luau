--!strict
-- ReglasRegistro
-- Las cuentas del registro de la validación de velocidad, sin nada de Roblox,
-- para poder probarlas con luau (ver pruebas/ReglasRegistro.prueba.luau).
-- El registro guarda, de cada jugador, lo último que le pasó (golpes, poderes,
-- saltos, reapariciones, toques de IA, turbos) y, cuando la validación ve algo
-- sospechoso, arma un informe de una línea con todo eso.

local ReglasRegistro = {}

export type Evento = {
	tiempo: number,
	texto: string,
}

-- Lo que se sabe del momento sospechoso.
export type Sospecha = {
	nombre: string,
	pista: string,
	motivo: string,
	x: number,
	y: number,
	z: number,
	-- Velocidad horizontal y vertical que reportaba la mulita.
	rapidez: number,
	vertical: number,
	-- Velocidad permitida en ese momento (con autorizaciones y margen).
	limite: number,
	-- true = se la castigó; false = solo se anotó (modo "solo registrar").
	castigada: boolean,
	-- Estado del momento, ya en texto ("turbo", "sin control"…).
	estado: { string },
	-- Sospechas que saltaron desde el informe anterior y no se escribieron
	-- (ver ReglasRegistro.tocaInforme).
	omitidas: number,
}

-- ¿Hay que castigar en este modo? Solo "SoloRegistrar" deja de castigar: un
-- texto mal escrito en la configuración cuenta como "Castigar", porque es
-- más seguro castigar de más en una prueba que dejar pasar una trampa en el
-- juego publicado.
function ReglasRegistro.debeCastigar(modo: string): boolean
	return modo ~= "SoloRegistrar"
end

-- ¿Se escribe el informe ahora? Solo si pasaron "espera" segundos desde el
-- último de este jugador (nil = nunca hubo): una trampa sostenida salta en
-- cada ventana de medición y llenaría la consola.
function ReglasRegistro.tocaInforme(ultimo: number?, ahora: number, espera: number): boolean
	return ultimo == nil or ahora - ultimo >= espera
end

-- Anota un evento al final de la lista. Si pasa de "maximo", se olvida el
-- más viejo (así la lista nunca crece sin fin).
function ReglasRegistro.anotar(lista: { Evento }, ahora: number, texto: string, maximo: number)
	table.insert(lista, { tiempo = ahora, texto = texto })
	while #lista > maximo do
		table.remove(lista, 1)
	end
end

-- Los eventos de los últimos "ventana" segundos, del más viejo al más nuevo.
function ReglasRegistro.recientes(lista: { Evento }, ahora: number, ventana: number): { Evento }
	local resultado: { Evento } = {}
	for _, evento in lista do
		if ahora - evento.tiempo <= ventana then
			table.insert(resultado, evento)
		end
	end
	return resultado
end

-- El informe, en una línea: quién, dónde, por qué, a cuánto iba, el límite,
-- y lo que le pasó antes ("-1,2 s golpe de Herradura"). Lo lee una persona en
-- la consola del servidor.
function ReglasRegistro.informe(s: Sospecha, eventos: { Evento }, ahora: number): string
	local partes: { string } = {}
	for _, evento in eventos do
		table.insert(partes, string.format("-%.1f s %s", ahora - evento.tiempo, evento.texto))
	end
	local antes = if #partes > 0 then table.concat(partes, "; ") else "nada anotado"
	local estado = if #s.estado > 0 then table.concat(s.estado, ", ") else "normal"
	local omitidas = if s.omitidas > 0 then string.format(" | y %d sospechas más sin informe desde el anterior", s.omitidas) else ""
	return string.format(
		"[Velocidad] %s %s | %s | %s | posición (%.0f, %.0f, %.0f) | velocidad %.0f (vertical %.0f), límite %.0f | estado: %s | antes: %s%s",
		if s.castigada then "CASTIGADO" else "SOSPECHA (solo registrar)",
		s.nombre,
		s.pista,
		s.motivo,
		s.x,
		s.y,
		s.z,
		s.rapidez,
		s.vertical,
		s.limite,
		estado,
		antes,
		omitidas
	)
end

return ReglasRegistro
