--!strict
-- ReglasDuelo
-- Las reglas de los duelos de flechas (el evento "GO BEYOND" y
-- el poder "¡PIQUE!"), sin nada de Roblox: cuándo sale cada flecha, qué
-- respuesta vale, cómo se cuentan los aciertos, quién gana y qué premio toca.
-- Las usa ControlDuelo (servidor) y las prueba pruebas/ReglasDuelo.prueba.luau.
-- "K" es quien participa: en el juego, un Piloto; en las pruebas, un texto.
-- Todos los tiempos son del reloj del servidor, nunca del cliente.

local ReglasDuelo = {}

export type Config = {
	Simbolos: { string },
	Flechas: number,
	TiempoPrimera: number,
	TiempoUltima: number,
	PausaEntreFlechas: number,
	ReaccionMinima: number,
	MargenLagMinimo: number,
	MargenLagMaximo: number,
}

-- Una flecha del duelo: cuál es, cuándo sale y hasta cuándo se puede responder
-- (sin contar el margen del lag).
export type Flecha = {
	simbolo: string,
	abre: number,
	cierra: number,
}

export type Participante = {
	aciertos: number,
	-- Qué respondió en cada flecha: "acierto" o "fallo". Una flecha sin
	-- respuesta no está. Solo vale la primera respuesta de cada flecha.
	respuestas: { [number]: string },
}

export type Duelo<K> = {
	inicio: number,
	-- Cuándo sale la primera flecha (al terminar el aviso).
	revela: number,
	-- Cuándo se cierra la última (sin contar el margen del lag).
	termina: number,
	flechas: { Flecha },
	participantes: { [K]: Participante },
	cantidad: number,
}

-- Un puesto en la tabla del duelo.
export type Puesto<K> = {
	quien: K,
	aciertos: number,
	-- 1, 2, 3…; los empatados comparten puesto y el siguiente salta (dos
	-- primeros y después un tercero), como en cualquier deporte.
	puesto: number,
}

-- Segundos para responder cada flecha: de TiempoPrimera a TiempoUltima,
-- bajando cada vez el mismo porcentaje (así las últimas se sienten cada vez
-- más rápidas, no de golpe).
function ReglasDuelo.tiempos(cfg: Config): { number }
	local lista = {}
	local n = cfg.Flechas
	for i = 1, n do
		local fraccion = if n > 1 then (i - 1) / (n - 1) else 0
		lista[i] = cfg.TiempoPrimera * (cfg.TiempoUltima / cfg.TiempoPrimera) ^ fraccion
	end
	return lista
end

-- Flechas al azar. "aleatorio" devuelve un número entre 0 y 1 (en el juego,
-- Random; en las pruebas, uno fijo para poder repetirlas).
function ReglasDuelo.secuencia(aleatorio: () -> number, cfg: Config): { string }
	local lista = {}
	for i = 1, cfg.Flechas do
		local indice = math.clamp(math.floor(aleatorio() * #cfg.Simbolos) + 1, 1, #cfg.Simbolos)
		lista[i] = cfg.Simbolos[indice]
	end
	return lista
end

-- Un duelo nuevo con estos participantes. Empieza a la hora "inicio" con un
-- aviso de "aviso" segundos; después salen las flechas de "simbolos".
function ReglasDuelo.nuevo<K>(quienes: { K }, inicio: number, aviso: number, simbolos: { string }, cfg: Config): Duelo<K>
	local flechas: { Flecha } = {}
	local tiempos = ReglasDuelo.tiempos(cfg)
	local t = inicio + aviso
	for i, simbolo in simbolos do
		local tiempo = tiempos[i] or cfg.TiempoUltima
		table.insert(flechas, { simbolo = simbolo, abre = t, cierra = t + tiempo })
		t += tiempo + cfg.PausaEntreFlechas
	end
	local duelo: Duelo<K> = {
		inicio = inicio,
		revela = inicio + aviso,
		termina = if #flechas > 0 then flechas[#flechas].cierra else inicio + aviso,
		flechas = flechas,
		participantes = {},
		cantidad = 0,
	}
	for _, quien in quienes do
		if duelo.participantes[quien] == nil then
			duelo.participantes[quien] = { aciertos = 0, respuestas = {} }
			duelo.cantidad += 1
		end
	end
	return duelo
end

-- La flecha que está abierta ahora (su número), o nil si no hay ninguna
-- (aviso, pausa entre flechas o ya terminó).
function ReglasDuelo.flechaAbierta<K>(duelo: Duelo<K>, ahora: number): number?
	for i, flecha in duelo.flechas do
		if ahora >= flecha.abre and ahora <= flecha.cierra then
			return i
		end
	end
	return nil
end

-- El margen por lag de un jugador: su ping, entre los dos topes. Una IA (sin
-- ping) no necesita margen: usa MargenLagMinimo.
function ReglasDuelo.margen(ping: number?, cfg: Config): number
	local p = if typeof(ping) == "number" and ping == ping then ping else 0
	return math.clamp(p, cfg.MargenLagMinimo, cfg.MargenLagMaximo)
end

-- Una respuesta: "quien" dice que en la flecha número "indice" apretó
-- "simbolo", y llegó a la hora "ahora" (del servidor). "margen" es cuánto
-- tarde se le acepta (ver margen). Devuelve qué pasó: "acierto" o "fallo"
-- (cuentan), o por qué se ignoró: "no participa", "invalida", "temprano",
-- "tarde" o "ya respondio". Ignorar nunca cuenta como fallo: un mensaje raro
-- o viejo no le arruina el duelo a nadie.
function ReglasDuelo.responder<K>(duelo: Duelo<K>, quien: K, indice: any, simbolo: any, ahora: number, margen: number, cfg: Config): string
	local p = duelo.participantes[quien]
	if p == nil then
		return "no participa"
	end
	if typeof(indice) ~= "number" or indice ~= math.floor(indice) or typeof(simbolo) ~= "string" then
		return "invalida"
	end
	local flecha = duelo.flechas[indice]
	if flecha == nil or table.find(cfg.Simbolos, simbolo) == nil then
		return "invalida"
	end
	-- Antes de que salga, o tan rápido que solo un programa podría: no vale.
	if ahora < flecha.abre + cfg.ReaccionMinima then
		return "temprano"
	end
	-- El margen nunca pasa del tope, aunque quien llama pida más.
	if ahora > flecha.cierra + math.min(margen, cfg.MargenLagMaximo) then
		return "tarde"
	end
	if p.respuestas[indice] ~= nil then
		return "ya respondio"
	end
	local que = if simbolo == flecha.simbolo then "acierto" else "fallo"
	p.respuestas[indice] = que
	if que == "acierto" then
		p.aciertos += 1
	end
	return que
end

-- ¿Ya no se puede responder la flecha "indice"? (Pasó su cierre más el margen
-- más grande posible.) Entonces se puede avisar el resultado de esa flecha.
function ReglasDuelo.flechaCerrada<K>(duelo: Duelo<K>, indice: number, ahora: number, cfg: Config): boolean
	local flecha = duelo.flechas[indice]
	return flecha == nil or ahora > flecha.cierra + cfg.MargenLagMaximo
end

-- ¿Terminó todo? Al pasar el cierre de la última más el margen.
function ReglasDuelo.terminado<K>(duelo: Duelo<K>, ahora: number, cfg: Config): boolean
	return ahora > duelo.termina + cfg.MargenLagMaximo
end

-- Lo saca del duelo (se fue del juego, terminó la carrera…). No cuenta para
-- nada: ni premio ni puesto.
function ReglasDuelo.quitar<K>(duelo: Duelo<K>, quien: K)
	if duelo.participantes[quien] ~= nil then
		duelo.participantes[quien] = nil
		duelo.cantidad -= 1
	end
end

-- La tabla: de más aciertos a menos. La velocidad NO desempata: los que
-- tienen los mismos aciertos comparten puesto.
function ReglasDuelo.puestos<K>(duelo: Duelo<K>): { Puesto<K> }
	local lista: { Puesto<K> } = {}
	for quien, p in duelo.participantes do
		table.insert(lista, { quien = quien, aciertos = p.aciertos, puesto = 0 })
	end
	table.sort(lista, function(a: Puesto<K>, b: Puesto<K>): boolean
		return a.aciertos > b.aciertos
	end)
	for i, fila in lista do
		local anterior = lista[i - 1]
		fila.puesto = if anterior ~= nil and anterior.aciertos == fila.aciertos then anterior.puesto else i
	end
	return lista
end

-- Evento: qué premio le toca a cada uno (el número del premio: 1 = el mejor).
-- Solo los puestos 1 a #premios con al menos un acierto; los empatados se
-- llevan el mismo.
function ReglasDuelo.premiosEvento<K>(duelo: Duelo<K>, cantidadPremios: number): { [K]: number }
	local premios: { [K]: number } = {}
	for _, fila in ReglasDuelo.puestos(duelo) do
		if fila.aciertos > 0 and fila.puesto <= cantidadPremios then
			premios[fila.quien] = fila.puesto
		end
	end
	return premios
end

-- Pique: los ganadores (los que más acertaron, todos si empatan; ninguno con
-- cero aciertos) y si fue perfecto (acertaron todas).
function ReglasDuelo.ganadoresPique<K>(duelo: Duelo<K>): ({ K }, number, boolean)
	local mejor = 0
	for _, p in duelo.participantes do
		mejor = math.max(mejor, p.aciertos)
	end
	local ganadores: { K } = {}
	if mejor == 0 then
		return ganadores, 0, false
	end
	for quien, p in duelo.participantes do
		if p.aciertos == mejor then
			table.insert(ganadores, quien)
		end
	end
	return ganadores, mejor, mejor >= #duelo.flechas
end

-- Las respuestas que va a dar una IA: para cada flecha, tarda en reaccionar
-- entre ReaccionMinima y ReaccionMaxima; si no le da el tiempo de la flecha,
-- no responde. Si responde, acierta con una probabilidad que baja de
-- AciertoPrimera a AciertoUltima. Devuelve { indice, espera (desde que sale
-- la flecha), acierta } para que ControlDuelo las responda a su hora con las
-- mismas reglas que un jugador.
export type DueloIA = {
	AciertoPrimera: number,
	AciertoUltima: number,
	ReaccionMinima: number,
	ReaccionMaxima: number,
}
function ReglasDuelo.planIA(
	tiempos: { number },
	ia: DueloIA,
	aleatorio: () -> number
): { { indice: number, espera: number, acierta: boolean } }
	local plan = {}
	local n = #tiempos
	for i, tiempo in tiempos do
		local reaccion = ia.ReaccionMinima + aleatorio() * math.max(ia.ReaccionMaxima - ia.ReaccionMinima, 0)
		local fraccion = if n > 1 then (i - 1) / (n - 1) else 0
		local probabilidad = ia.AciertoPrimera + (ia.AciertoUltima - ia.AciertoPrimera) * fraccion
		local acierta = aleatorio() < probabilidad
		if reaccion <= tiempo then
			table.insert(plan, { indice = i, espera = reaccion, acierta = acierta })
		end
	end
	return plan
end

-- Evento: en qué fracción de la carrera ocurre (al azar entre "desde" y
-- "hasta").
function ReglasDuelo.momentoEvento(desde: number, hasta: number, aleatorio: () -> number): number
	return desde + aleatorio() * math.max(hasta - desde, 0)
end

-- ── Tramo despejado (para no empezar un pique en mal lugar) ─────────────────
-- Un pique tapa la pantalla un instante y frena a todos con la cámara lenta.
-- No debe empezar justo antes de un salto, una curva cerrada o la meta: se
-- espera a un tramo despejado. Estas cuentas trabajan con la línea central
-- de la pista (los mismos puntos que sigue la IA), como números sueltos.

-- Un punto de la línea central (x, y, z).
export type Punto = { x: number, y: number, z: number }

export type Ruta = {
	puntos: { Punto },
	-- Largo de cada tramo (del punto i al i+1; el último vuelve al primero)
	-- y dónde empieza, medido a lo largo de la pista desde el punto 1.
	largos: { number },
	inicios: { number },
	total: number,
	-- ¿El tramo es peligroso? (un salto o una rampa empinada)
	peligro: { boolean },
	-- Radio de la curva en cada punto (en el punto i, entre el tramo i-1 y
	-- el i): cuanto más chico, más cerrada. math.huge = recto.
	radios: { number },
}

-- Arma la ruta. "saltos" son los números de tramo con un hueco; un tramo que
-- sube o baja más que "pendienteMaxima" (alto / largo) es una rampa.
function ReglasDuelo.armarRuta(puntos: { Punto }, saltos: { number }, pendienteMaxima: number): Ruta
	local n = #puntos
	local largos, inicios, peligro, radios = {}, {}, {}, {}
	local total = 0
	for i = 1, n do
		local a, b = puntos[i], puntos[i % n + 1]
		local plano = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
		local largo = math.sqrt(plano ^ 2 + (b.y - a.y) ^ 2)
		largos[i] = largo
		inicios[i] = total
		total += largo
		peligro[i] = plano > 0 and math.abs(b.y - a.y) / plano > pendienteMaxima
	end
	for _, tramo in saltos do
		if tramo >= 1 and tramo <= n then
			peligro[tramo] = true
		end
	end
	for i = 1, n do
		-- El giro entre el tramo anterior y este, en el plano.
		local anterior = (i - 2) % n + 1
		local a, b, c = puntos[anterior], puntos[i], puntos[i % n + 1]
		local angulo1 = math.atan2(b.z - a.z, b.x - a.x)
		local angulo2 = math.atan2(c.z - b.z, c.x - b.x)
		local giro = math.abs((angulo2 - angulo1 + math.pi) % (2 * math.pi) - math.pi)
		-- Un arco de radio R hecho con cuerdas de largo L gira L / R en cada
		-- punto: R = L / giro. Se usa el más corto de los dos tramos: una
		-- esquina entre dos rectas largas es cerrada aunque las rectas lo sean.
		radios[i] = if giro < 1e-4 then math.huge else math.min(largos[anterior], largos[i]) / giro
	end
	return { puntos = puntos, largos = largos, inicios = inicios, total = total, peligro = peligro, radios = radios }
end

-- Dónde está (x, y, z) a lo largo de la ruta: busca el tramo más cercano y
-- proyecta el punto sobre él. Devuelve la distancia desde el punto 1.
function ReglasDuelo.lugarEnRuta(ruta: Ruta, x: number, y: number, z: number): number
	local n = #ruta.puntos
	local mejor, lugar = math.huge, 0
	for i = 1, n do
		local a, b = ruta.puntos[i], ruta.puntos[i % n + 1]
		local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
		local largo2 = dx * dx + dy * dy + dz * dz
		local t = if largo2 > 0 then math.clamp(((x - a.x) * dx + (y - a.y) * dy + (z - a.z) * dz) / largo2, 0, 1) else 0
		local px, py, pz = a.x + dx * t - x, a.y + dy * t - y, a.z + dz * t - z
		local distancia2 = px * px + py * py + pz * pz
		if distancia2 < mejor then
			mejor = distancia2
			lugar = ruta.inicios[i] + ruta.largos[i] * t
		end
	end
	return lugar
end

-- El lugar de un punto dado como tramo y fracción (así vienen los
-- checkpoints en ConfiguracionPista; el 1 es la meta).
function ReglasDuelo.lugarDeTramo(ruta: Ruta, tramo: number, fraccion: number): number
	local i = (tramo - 1) % #ruta.puntos + 1
	return ruta.inicios[i] + ruta.largos[i] * fraccion
end

-- Cuánto falta, a lo largo de la pista, para llegar de "desde" a "hasta"
-- (siempre hacia adelante, dando la vuelta si hace falta).
function ReglasDuelo.distanciaAdelante(ruta: Ruta, desde: number, hasta: number): number
	return (hasta - desde) % ruta.total
end

-- ¿Los próximos "distancia" studs desde "lugar" están despejados? Ni un
-- tramo peligroso ni una curva de radio menor que "radioMinimo".
function ReglasDuelo.despejado(ruta: Ruta, lugar: number, distancia: number, radioMinimo: number): boolean
	local n = #ruta.puntos
	local inicio = lugar % ruta.total
	-- El tramo donde está.
	local tramo = n
	for i = 1, n do
		if inicio < ruta.inicios[i] + ruta.largos[i] then
			tramo = i
			break
		end
	end
	local recorrido = -(inicio - ruta.inicios[tramo])
	-- Recorre los tramos que toca la ventana (como mucho, una vuelta).
	for _ = 1, n + 1 do
		if ruta.peligro[tramo] then
			return false
		end
		recorrido += ruta.largos[tramo]
		if recorrido >= distancia then
			return true
		end
		-- El punto donde empieza el siguiente queda dentro de la ventana.
		tramo = tramo % n + 1
		if ruta.radios[tramo] < radioMinimo then
			return false
		end
	end
	return true
end

-- El primer lugar despejado desde "lugar", mirando hasta "limite" studs más
-- adelante (la ventana entera tiene que caber antes del límite: en la
-- última vuelta, el límite es la meta). Avanza de a "paso" studs. Devuelve
-- cuántos studs más adelante está, o nil si no hay ninguno.
function ReglasDuelo.buscarDespejado(ruta: Ruta, lugar: number, limite: number, distancia: number, radioMinimo: number, paso: number): number?
	local adelante = 0
	while adelante + distancia <= limite do
		if ReglasDuelo.despejado(ruta, lugar + adelante, distancia, radioMinimo) then
			return adelante
		end
		adelante += paso
	end
	return nil
end

-- ¿Sigue tapada la pantalla de los que están en el pique? Las franjas grandes
-- la tapan entera un instante y después se encogen a una banda; mientras
-- tanto, la ayuda de dirección maneja y nadie del duelo recibe golpes.
function ReglasDuelo.tapado<K>(duelo: Duelo<K>, ahora: number, segundosTapado: number): boolean
	return ahora >= duelo.inicio and ahora < duelo.inicio + segundosTapado
end

return ReglasDuelo
