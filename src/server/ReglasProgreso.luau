--!strict
-- ReglasProgreso
-- Las reglas de las misiones diarias y los récords, sin nada de Roblox: qué
-- misiones tocan hoy, cómo avanza cada una y cuándo un tiempo es récord.
-- Las usa ServicioDatos y las prueba pruebas/ReglasProgreso.prueba.luau.
-- Como ReglasTienda, nunca cambian lo que reciben: devuelven copias.

local ReglasProgreso = {}

export type Mision = {
	Id: string,
	Texto: string,
	Tipo: string,
	Meta: number,
	Premio: number,
	Pista: string?,
}

export type Config = {
	MisionesPorDia: number,
	HoraCambioUTC: number,
	Misiones: { Mision },
	TiempoMinimoValido: number,
}

-- Lo que se guarda de las misiones: de qué día es y cómo va cada una.
export type EstadoMisiones = {
	Dia: number,
	-- Id de la misión → cuántas veces se hizo hoy.
	Progreso: { [string]: number },
	-- Id → true si ya se cobró hoy.
	Cobradas: { [string]: boolean },
}

-- Pista → mejor tiempo en segundos.
export type Records = { [string]: number }

-- ── Días ─────────────────────────────────────────────────────────────────────

-- El número de día (1, 2, 3…) de una hora del mundo (os.time). Todos los
-- servidores usan la misma hora, así que el día es el mismo en todos.
function ReglasProgreso.dia(tiempo: number, cfg: Config): number
	return math.floor((tiempo - cfg.HoraCambioUTC * 3600) / 86400)
end

-- Las misiones de un día: MisionesPorDia distintas, elegidas con un azar que
-- solo depende del número de día (siempre las mismas para ese día).
function ReglasProgreso.misionesDelDia(dia: number, cfg: Config): { Mision }
	local disponibles = table.clone(cfg.Misiones)
	local elegidas = {}
	-- Un generador de números "al azar" simple: con la misma semilla, la misma
	-- serie. (Random.new no existe fuera de Roblox, y aquí no hace falta más.)
	local semilla = (dia * 7919 + 104729) % 2147483647
	for _ = 1, math.min(cfg.MisionesPorDia, #disponibles) do
		semilla = (semilla * 48271) % 2147483647
		local indice = semilla % #disponibles + 1
		table.insert(elegidas, disponibles[indice])
		table.remove(disponibles, indice)
	end
	return elegidas
end

-- ── Misiones ─────────────────────────────────────────────────────────────────

function ReglasProgreso.nuevasMisiones(dia: number): EstadoMisiones
	return { Dia = dia, Progreso = {}, Cobradas = {} }
end

-- Lo guardado, limpio: solo números enteros y positivos, y solo misiones que
-- existen. Si es de otro día (o está roto), empieza de cero.
function ReglasProgreso.normalizarMisiones(crudo: any, dia: number, cfg: Config): EstadoMisiones
	local estado = ReglasProgreso.nuevasMisiones(dia)
	if typeof(crudo) ~= "table" or crudo.Dia ~= dia then
		return estado
	end
	local existe: { [string]: Mision } = {}
	for _, m in cfg.Misiones do
		existe[m.Id] = m
	end
	if typeof(crudo.Progreso) == "table" then
		for id, n in crudo.Progreso do
			local m = if typeof(id) == "string" then existe[id] else nil
			if m ~= nil and typeof(n) == "number" and n == n then
				estado.Progreso[id] = math.clamp(math.floor(n), 0, m.Meta)
			end
		end
	end
	if typeof(crudo.Cobradas) == "table" then
		for id, si in crudo.Cobradas do
			if typeof(id) == "string" and existe[id] ~= nil and si == true then
				estado.Cobradas[id] = true
			end
		end
	end
	return estado
end

function ReglasProgreso.copiarMisiones(estado: EstadoMisiones): EstadoMisiones
	return { Dia = estado.Dia, Progreso = table.clone(estado.Progreso), Cobradas = table.clone(estado.Cobradas) }
end

-- Algo pasó (tipo, cuántas veces y en qué pista). Devuelve el estado nuevo, las
-- monedas ganadas por misiones que se cumplieron recién, y cuáles fueron.
-- "dia" es el de hoy: si el estado es de otro día, empieza de cero.
function ReglasProgreso.avanzar(
	estado: EstadoMisiones,
	dia: number,
	tipo: string,
	cantidad: number,
	pista: string?,
	cfg: Config
): (EstadoMisiones, number, { Mision })
	local nuevo = if estado.Dia == dia then ReglasProgreso.copiarMisiones(estado) else ReglasProgreso.nuevasMisiones(dia)
	local premio = 0
	local cumplidas: { Mision } = {}
	if cantidad <= 0 or cantidad ~= cantidad then
		return nuevo, 0, cumplidas
	end
	for _, m in ReglasProgreso.misionesDelDia(dia, cfg) do
		if m.Tipo == tipo and (m.Pista == nil or m.Pista == pista) and not nuevo.Cobradas[m.Id] then
			local antes = nuevo.Progreso[m.Id] or 0
			local despues = math.min(antes + math.floor(cantidad), m.Meta)
			nuevo.Progreso[m.Id] = despues
			if despues >= m.Meta then
				nuevo.Cobradas[m.Id] = true
				premio += m.Premio
				table.insert(cumplidas, m)
			end
		end
	end
	return nuevo, premio, cumplidas
end

-- Para mostrar: las misiones de hoy con cómo va cada una.
function ReglasProgreso.resumen(estado: EstadoMisiones, dia: number, cfg: Config): { { Texto: string, Progreso: number, Meta: number, Premio: number, Cumplida: boolean } }
	local vigente = if estado.Dia == dia then estado else ReglasProgreso.nuevasMisiones(dia)
	local lista = {}
	for _, m in ReglasProgreso.misionesDelDia(dia, cfg) do
		table.insert(lista, {
			Texto = m.Texto,
			Progreso = vigente.Progreso[m.Id] or 0,
			Meta = m.Meta,
			Premio = m.Premio,
			Cumplida = vigente.Cobradas[m.Id] == true,
		})
	end
	return lista
end

-- ── Récords ──────────────────────────────────────────────────────────────────

-- ¿Es un tiempo que se puede guardar? Un número normal (no NaN ni infinito) y
-- no imposiblemente rápido.
function ReglasProgreso.tiempoValido(tiempo: any, cfg: Config): boolean
	return typeof(tiempo) == "number" and tiempo == tiempo and tiempo < math.huge and tiempo >= cfg.TiempoMinimoValido
end

-- Lo guardado, limpio: solo pistas que existen y tiempos válidos.
function ReglasProgreso.normalizarRecords(crudo: any, pistas: { string }, cfg: Config): Records
	local records: Records = {}
	if typeof(crudo) ~= "table" then
		return records
	end
	for _, pista in pistas do
		local t = crudo[pista]
		if ReglasProgreso.tiempoValido(t, cfg) then
			records[pista] = t
		end
	end
	return records
end

-- Un tiempo nuevo en una pista: devuelve los récords nuevos y si mejoró.
function ReglasProgreso.registrarTiempo(records: Records, pista: string, tiempo: number, cfg: Config): (Records, boolean)
	if not ReglasProgreso.tiempoValido(tiempo, cfg) then
		return records, false
	end
	local anterior = records[pista]
	if anterior ~= nil and anterior <= tiempo then
		return records, false
	end
	local nuevos = table.clone(records)
	nuevos[pista] = tiempo
	return nuevos, true
end

-- El tiempo en milésimas enteras (para la tabla ordenada), redondeado hacia
-- arriba: así nunca queda mejor de lo que fue.
function ReglasProgreso.milesimas(tiempo: number): number
	return math.ceil(tiempo * 1000 - 1e-6)
end

return ReglasProgreso
