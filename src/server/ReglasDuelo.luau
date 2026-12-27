--!strict
-- ReglasDuelo
-- Las reglas del duelo de tiempo, sin nada de Roblox: quién puede unirse, qué
-- tecla vale, cómo se cuentan los aciertos y quién gana. Las usa ControlDuelo
-- (servidor) y las prueba pruebas/ReglasDuelo.prueba.luau.
-- "K" es quien participa: en el juego, un Piloto; en las pruebas, un texto.
-- Todos los tiempos son del reloj del servidor, nunca del cliente.

local ReglasDuelo = {}

export type Config = {
	VentanaUnirse: number,
	TiempoCombinacion: number,
	MargenLag: number,
	LargoCombinacion: number,
	Simbolos: { string },
	ReaccionMinima: number,
	IntervaloMinimo: number,
	ExtraPorAcierto: number,
	MinimoParticipantes: number,
}

-- Cómo le va a cada participante.
export type Participante = {
	-- Aciertos seguidos hasta ahora.
	aciertos: number,
	-- Ya se equivocó: no cuenta nada más.
	fallo: boolean,
	-- Hora de la última tecla que valió (para el intervalo mínimo).
	ultimaTecla: number,
}

export type Duelo<K> = {
	inicio: number,
	-- Hasta acá se puede unir.
	cierraUnion: number,
	-- Desde acá se ve la combinación (igual a cierraUnion).
	revela: number,
	-- Hasta acá se puede apretar (sin contar el margen del lag).
	termina: number,
	secuencia: { string },
	participantes: { [K]: Participante },
	-- Cuántos hay (para no tener que contar la tabla).
	cantidad: number,
	-- Cuántos entraron en total, aunque después se hayan ido (si el rival se
	-- desconecta, el duelo igual existió).
	unidos: number,
}

export type Resultado<K> = {
	-- Quién ganó el turbo (nil si nadie: empate o cero aciertos).
	ganador: K?,
	-- Aciertos del ganador (o de los empatados).
	aciertos: number,
	-- Los que más acertaron empataron: se anula.
	empate: boolean,
	-- Velocidad extra del turbo del ganador (0 si no hay).
	extra: number,
	-- Nadie se unió: no hubo duelo (se anula y se devuelve la estamina).
	solo: boolean,
}

-- Una combinación al azar. "aleatorio" devuelve un número entre 0 y 1 (en el
-- juego, Random; en las pruebas, uno fijo para poder repetirlas).
function ReglasDuelo.secuencia(aleatorio: () -> number, cfg: Config): { string }
	local lista = {}
	for i = 1, cfg.LargoCombinacion do
		local indice = math.clamp(math.floor(aleatorio() * #cfg.Simbolos) + 1, 1, #cfg.Simbolos)
		lista[i] = cfg.Simbolos[indice]
	end
	return lista
end

-- Empieza un duelo a la hora "ahora", con quien lo pidió adentro.
function ReglasDuelo.nuevo<K>(quien: K, ahora: number, secuencia: { string }, cfg: Config): Duelo<K>
	local duelo: Duelo<K> = {
		inicio = ahora,
		cierraUnion = ahora + cfg.VentanaUnirse,
		revela = ahora + cfg.VentanaUnirse,
		termina = ahora + cfg.VentanaUnirse + cfg.TiempoCombinacion,
		secuencia = secuencia,
		participantes = {},
		cantidad = 0,
		unidos = 0,
	}
	ReglasDuelo.unir(duelo, quien, ahora)
	return duelo
end

-- Hora hasta la que dura la cámara lenta.
function ReglasDuelo.finLento<K>(duelo: Duelo<K>): number
	return duelo.termina
end

-- ¿Puede unirse ahora? Solo en la ventana y una vez.
function ReglasDuelo.puedeUnirse<K>(duelo: Duelo<K>, quien: K, ahora: number): boolean
	return ahora <= duelo.cierraUnion and duelo.participantes[quien] == nil
end

-- Lo suma al duelo si puede. Devuelve si se unió.
function ReglasDuelo.unir<K>(duelo: Duelo<K>, quien: K, ahora: number): boolean
	if not ReglasDuelo.puedeUnirse(duelo, quien, ahora) then
		return false
	end
	duelo.participantes[quien] = { aciertos = 0, fallo = false, ultimaTecla = -math.huge }
	duelo.cantidad += 1
	duelo.unidos += 1
	return true
end

-- Lo saca del duelo (se fue del juego, se cayó…). Sus aciertos no cuentan.
function ReglasDuelo.quitar<K>(duelo: Duelo<K>, quien: K)
	if duelo.participantes[quien] ~= nil then
		duelo.participantes[quien] = nil
		duelo.cantidad -= 1
	end
end

-- Una tecla que mandó un participante, recibida a la hora "ahora" (del
-- servidor). Devuelve un texto que dice qué pasó (para las pruebas y para
-- avisar al jugador): "acierto", "error", o por qué se ignoró.
function ReglasDuelo.tecla<K>(duelo: Duelo<K>, quien: K, simbolo: any, ahora: number, cfg: Config): string
	local p = duelo.participantes[quien]
	if p == nil then
		return "no participa"
	end
	if typeof(simbolo) ~= "string" or not table.find(cfg.Simbolos, simbolo) then
		return "simbolo invalido"
	end
	-- Antes de mostrar la combinación (o demasiado pronto para un humano): no
	-- vale. No cuenta como error: así un mensaje viejo no le arruina el duelo.
	if ahora < duelo.revela + cfg.ReaccionMinima then
		return "temprano"
	end
	-- Después del final (con el margen del lag): ya no vale.
	if ahora > duelo.termina + cfg.MargenLag then
		return "tarde"
	end
	if p.fallo or p.aciertos >= #duelo.secuencia then
		return "terminado"
	end
	-- Dos teclas demasiado juntas: con mal internet, los mensajes llegan
	-- amontonados aunque la persona las apretó separadas. Antes la segunda se
	-- ignoraba, y la siguiente se comparaba con la flecha equivocada: un error
	-- por culpa de la conexión. Ahora cuenta, en orden, como si hubiera llegado
	-- IntervaloMinimo más tarde (si eso pasa del final, ya no vale).
	local momento = math.max(ahora, p.ultimaTecla + cfg.IntervaloMinimo)
	if momento > duelo.termina + cfg.MargenLag then
		return "tarde"
	end
	p.ultimaTecla = momento
	if simbolo == duelo.secuencia[p.aciertos + 1] then
		p.aciertos += 1
		return "acierto"
	end
	p.fallo = true
	return "error"
end

-- ¿Ya se puede cerrar? Al pasar el final más el margen del lag.
function ReglasDuelo.terminado<K>(duelo: Duelo<K>, ahora: number, cfg: Config): boolean
	return ahora > duelo.termina + cfg.MargenLag
end

-- Quién ganó: el que tiene más aciertos. Si dos o más empatan arriba, nadie.
-- Con cero aciertos tampoco gana nadie.
function ReglasDuelo.resultado<K>(duelo: Duelo<K>, cfg: Config): Resultado<K>
	local mejor = 0
	local ganador: K? = nil
	local empate = false
	for quien, p in duelo.participantes do
		if p.aciertos > mejor then
			mejor = p.aciertos
			ganador = quien
			empate = false
		elseif p.aciertos == mejor and mejor > 0 then
			empate = true
		end
	end
	if duelo.unidos < cfg.MinimoParticipantes then
		return { ganador = nil, aciertos = mejor, empate = false, extra = 0, solo = true }
	end
	if empate or mejor == 0 then
		return { ganador = nil, aciertos = mejor, empate = empate, extra = 0, solo = false }
	end
	return { ganador = ganador, aciertos = mejor, empate = false, extra = mejor * cfg.ExtraPorAcierto, solo = false }
end

-- Los aciertos y las horas de cada tecla de una IA: acierta cada flecha con
-- probabilidad "acierto" y para al primer error. Devuelve la lista de
-- (segundos desde que se revela, acierta) para que ControlDuelo las "apriete"
-- a su hora con las mismas reglas que un jugador.
function ReglasDuelo.planIA(
	largo: number,
	acierto: number,
	tiempoMinimo: number,
	tiempoMaximo: number,
	aleatorio: () -> number
): { { espera: number, acierta: boolean } }
	local plan = {}
	local t = 0
	for _ = 1, largo do
		t += tiempoMinimo + aleatorio() * math.max(tiempoMaximo - tiempoMinimo, 0)
		local acierta = aleatorio() < acierto
		table.insert(plan, { espera = t, acierta = acierta })
		if not acierta then
			break
		end
	end
	return plan
end

return ReglasDuelo
