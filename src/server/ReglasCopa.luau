--!strict
-- ReglasCopa
-- Las cuentas de la copa, sin nada de Roblox, para probarlas con luau (ver
-- pruebas/ReglasCopa.prueba.luau). Las usa ServicioCopa.
--
-- Cada corredor tiene una "clave" que no cambia entre carreras: "J" + el
-- número de usuario para los jugadores, "IA:" + el nombre para las IA (en la
-- copa las IA son siempre las mismas, ver alineacion).

local ReglasCopa = {}

-- Lo que hace falta de la configuración (ConfiguracionCopa).
export type Config = {
	Carreras: number,
	PuntosPorPuesto: { number },
	PuntosNoTermino: number,
	PremioMonedas: { number },
	SkinGanador: string,
}

-- Una fila de la tabla de la copa.
export type Fila = {
	clave: string,
	nombre: string,
	esJugador: boolean,
	puntos: number,
	-- Cuántas veces llegó en cada puesto: puestos[1] = victorias, puestos[2] =
	-- segundos… Sirve para desempatar.
	puestos: { number },
	-- Puesto en la última carrera que corrió (nil = todavía ninguna) y en cuál
	-- de las carreras de la copa fue.
	ultimoPuesto: number?,
	ultimaCarrera: number,
	-- Puntos que sumó en la última carrera de la copa (0 si no la corrió).
	ultimosPuntos: number,
	-- false = el jugador se fue del juego (sus puntos quedan en la tabla, pero
	-- no recibe premios).
	presente: boolean,
}

-- Cómo llegó un corredor en una carrera.
export type Llegada = {
	clave: string,
	nombre: string,
	esJugador: boolean,
	puesto: number,
	termino: boolean,
}

-- Una IA de la copa: siempre el mismo nombre y la misma dificultad.
export type EntradaIA = {
	nombre: string,
	dificultad: string,
}

export type Copa = {
	-- Carreras ya corridas (0 al empezar).
	carrera: number,
	total: number,
	filas: { [string]: Fila },
	-- Las IA de la copa, en orden. Si sobran lugares se usan las primeras.
	alineacion: { EntradaIA },
	-- Las pistas de la copa, en orden (ver ReglasCopa.sortearPistas). Vacía =
	-- sigue la rotación de siempre.
	pistas: { string },
}

-- Lo que se le da a un jugador al terminar la copa.
export type Premio = {
	clave: string,
	puesto: number,
	monedas: number,
	-- La skin exclusiva (solo el ganador, si es un jugador).
	skin: string?,
}

-- Claves de cada corredor.
function ReglasCopa.claveJugador(idUsuario: number): string
	return "J" .. tostring(idUsuario)
end

function ReglasCopa.claveIA(nombre: string): string
	return "IA:" .. nombre
end

function ReglasCopa.nueva(cfg: Config, alineacion: { EntradaIA }): Copa
	return { carrera = 0, total = cfg.Carreras, filas = {}, alineacion = table.clone(alineacion), pistas = {} }
end

-- Las pistas de una copa: la primera es la que ya se eligió en el lobby (ya se
-- ve su ambiente y la votaron); las demás, al azar entre las otras, sin
-- repetir. Con 5 pistas y 4 carreras, cada copa deja afuera una distinta.
-- Si hay menos pistas que carreras, se repiten en el mismo orden sorteado.
function ReglasCopa.sortearPistas(primera: string, todas: { string }, cantidad: number, aleatorio: () -> number): { string }
	local otras: { string } = {}
	for _, nombre in todas do
		if nombre ~= primera then
			table.insert(otras, nombre)
		end
	end
	-- Mezcla de Fisher-Yates: cada orden tiene la misma probabilidad.
	for i = #otras, 2, -1 do
		local j = math.floor(aleatorio() * i) + 1
		otras[i], otras[j] = otras[j], otras[i]
	end
	local lista = { primera }
	local k = 0
	while #lista < cantidad and #otras > 0 do
		k += 1
		table.insert(lista, otras[((k - 1) % #otras) + 1])
	end
	return lista
end

-- La pista de la carrera que viene en la copa (nil = la rotación de siempre).
function ReglasCopa.proximaPista(copa: Copa): string?
	return copa.pistas[copa.carrera + 1]
end

-- Puntos por llegar en "puesto". Del último valor de la lista para abajo, el
-- último valor.
function ReglasCopa.puntosDe(puesto: number, termino: boolean, cfg: Config): number
	if not termino then
		return cfg.PuntosNoTermino
	end
	local lista = cfg.PuntosPorPuesto
	return lista[math.clamp(puesto, 1, #lista)]
end

local function filaDe(copa: Copa, clave: string, nombre: string, esJugador: boolean): Fila
	local fila = copa.filas[clave]
	if fila == nil then
		-- Alguien que entra a mitad de copa empieza con 0 puntos.
		fila = {
			clave = clave,
			nombre = nombre,
			esJugador = esJugador,
			puntos = 0,
			puestos = {},
			ultimoPuesto = nil,
			ultimaCarrera = 0,
			ultimosPuntos = 0,
			presente = true,
		}
		copa.filas[clave] = fila
	end
	return fila
end

-- Anota que alguien está en la copa aunque todavía no haya corrido (por
-- ejemplo, un jugador que entra a mitad: así ya aparece en la tabla).
function ReglasCopa.anotar(copa: Copa, clave: string, nombre: string, esJugador: boolean)
	local fila = filaDe(copa, clave, nombre, esJugador)
	fila.presente = true
end

-- Suma una carrera. "llegadas" son todos los que la corrieron (con su
-- puesto). Quien no la corrió conserva sus puntos.
function ReglasCopa.sumarCarrera(copa: Copa, llegadas: { Llegada }, cfg: Config)
	copa.carrera += 1
	for _, fila in copa.filas do
		fila.ultimosPuntos = 0
	end
	for _, llegada in llegadas do
		local fila = filaDe(copa, llegada.clave, llegada.nombre, llegada.esJugador)
		-- El nombre puede cambiar (un jugador cambia su nombre visible): se usa
		-- el último.
		fila.nombre = llegada.nombre
		local puntos = ReglasCopa.puntosDe(llegada.puesto, llegada.termino, cfg)
		fila.puntos += puntos
		fila.ultimosPuntos = puntos
		if llegada.termino then
			fila.puestos[llegada.puesto] = (fila.puestos[llegada.puesto] or 0) + 1
		end
		fila.ultimoPuesto = llegada.puesto
		fila.ultimaCarrera = copa.carrera
	end
end

-- Un jugador se fue: sus puntos quedan, pero ya no cuenta para los premios.
function ReglasCopa.marcarAusente(copa: Copa, clave: string)
	local fila = copa.filas[clave]
	if fila ~= nil then
		fila.presente = false
	end
end

function ReglasCopa.terminada(copa: Copa): boolean
	return copa.carrera >= copa.total
end

-- ¿"a" va antes que "b" en la tabla? Desempates, en orden:
--   1. más puntos;
--   2. más victorias, después más segundos puestos, y así;
--   3. mejor puesto en la última carrera que corrieron los dos (si uno corrió
--      una carrera más tarde, gana el que corrió la más reciente);
--   4. el nombre, en orden alfabético (para que el orden nunca sea al azar).
local function vaAntes(a: Fila, b: Fila, puestosMaximos: number): boolean
	if a.puntos ~= b.puntos then
		return a.puntos > b.puntos
	end
	for puesto = 1, puestosMaximos do
		local va, vb = a.puestos[puesto] or 0, b.puestos[puesto] or 0
		if va ~= vb then
			return va > vb
		end
	end
	if a.ultimaCarrera ~= b.ultimaCarrera then
		return a.ultimaCarrera > b.ultimaCarrera
	end
	local pa, pb = a.ultimoPuesto or math.huge, b.ultimoPuesto or math.huge
	if pa ~= pb then
		return pa < pb
	end
	if a.nombre ~= b.nombre then
		return a.nombre < b.nombre
	end
	return a.clave < b.clave
end

-- La tabla ordenada, del primero al último.
function ReglasCopa.tabla(copa: Copa): { Fila }
	local lista: { Fila } = {}
	local puestosMaximos = 0
	for _, fila in copa.filas do
		table.insert(lista, fila)
		for puesto in fila.puestos do
			puestosMaximos = math.max(puestosMaximos, puesto)
		end
	end
	table.sort(lista, function(a: Fila, b: Fila): boolean
		return vaAntes(a, b, puestosMaximos)
	end)
	return lista
end

-- Los premios del final: monedas según el puesto en la tabla, para los
-- jugadores que siguen en el juego, y la skin para el primero de la tabla si
-- es un jugador presente. (Si el primero es una IA o se fue, la skin no es
-- para nadie: hay que ganar la copa para tenerla.)
function ReglasCopa.premios(copa: Copa, cfg: Config): { Premio }
	local premios: { Premio } = {}
	for puesto, fila in ReglasCopa.tabla(copa) do
		if not fila.esJugador or not fila.presente then
			continue
		end
		local lista = cfg.PremioMonedas
		table.insert(premios, {
			clave = fila.clave,
			puesto = puesto,
			monedas = lista[math.clamp(puesto, 1, #lista)],
			skin = if puesto == 1 then cfg.SkinGanador else nil,
		})
	end
	return premios
end

-- ¿Se juega una copa? Solo si tiene más votos que la carrera suelta.
function ReglasCopa.ganaCopa(votosCopa: number, votosCarrera: number): boolean
	return votosCopa > votosCarrera
end

-- Las IA de la próxima carrera de la copa: las primeras "cantidad" de la
-- alineación. Si hacen falta más (se fue un jugador), se agregan IA nuevas
-- con nombres que la alineación todavía no usa, y quedan en ella para las
-- carreras siguientes. Si hacen falta menos (entró un jugador), las últimas
-- de la alineación descansan: sus puntos quedan en la tabla.
-- "nombres" son los nombres posibles (ya mezclados) y "dificultades" el
-- ciclo de dificultades (como en las carreras sueltas).
function ReglasCopa.alineacionPara(copa: Copa, cantidad: number, nombres: { string }, dificultades: { string }): { EntradaIA }
	local usados: { [string]: boolean } = {}
	for _, entrada in copa.alineacion do
		usados[entrada.nombre] = true
	end
	for _, nombre in nombres do
		if #copa.alineacion >= cantidad then
			break
		end
		if not usados[nombre] then
			usados[nombre] = true
			local numero = #copa.alineacion + 1
			table.insert(copa.alineacion, { nombre = nombre, dificultad = dificultades[((numero - 1) % #dificultades) + 1] })
		end
	end
	local elegidas: { EntradaIA } = {}
	for i = 1, math.min(cantidad, #copa.alineacion) do
		table.insert(elegidas, copa.alineacion[i])
	end
	return elegidas
end

-- La alineación de una carrera suelta (o del principio de una copa): los
-- nombres en el orden dado y las dificultades en ciclo.
function ReglasCopa.alineacionNueva(cantidad: number, nombres: { string }, dificultades: { string }): { EntradaIA }
	local lista: { EntradaIA } = {}
	for numero = 1, cantidad do
		table.insert(lista, {
			nombre = nombres[((numero - 1) % #nombres) + 1],
			dificultad = dificultades[((numero - 1) % #dificultades) + 1],
		})
	end
	return lista
end

return ReglasCopa
