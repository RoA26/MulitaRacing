--!strict
-- ReglasPoderes
-- Las decisiones de los poderes, como cuentas puras (sin Roblox), para
-- probarlas en pruebas/ReglasPoderes.prueba.luau: qué poder toca según la
-- posición, a quién golpea cada uno y con qué velocidad. Las usa ControlPoderes.

local ReglasPoderes = {}

-- Pesos de un grupo: nombre del poder → peso.
export type Pesos = { [string]: number }
export type ConfigPesos = {
	Adelante: Pesos,
	Medio: Pesos,
	Atras: Pesos,
}

-- En qué grupo está una posición: primer tercio, medio o último tercio.
-- Corriendo solo, cuenta como del medio.
function ReglasPoderes.grupo(posicion: number, total: number): string
	if total <= 1 then
		return "Medio"
	end
	-- 0 = primero, 1 = último.
	local fraccion = (posicion - 1) / (total - 1)
	if fraccion < 1 / 3 then
		return "Adelante"
	elseif fraccion > 2 / 3 then
		return "Atras"
	end
	return "Medio"
end

-- Los pesos de un grupo, ajustados a lo que ya llevas en la otra casilla:
--   - el poder que ya llevas no sale (pesa 0): nunca dos iguales;
--   - si lo que llevas es fuerte, los fuertes pesan "factorFuertes" (la
--     mitad): con dos casillas, si no, habría el doble de golpes.
function ReglasPoderes.pesosAjustados(grupo: Pesos, llevado: string?, fuertes: { string }, factorFuertes: number): Pesos
	local ajustados: Pesos = table.clone(grupo)
	if llevado == nil then
		return ajustados
	end
	ajustados[llevado] = 0
	if table.find(fuertes, llevado) ~= nil then
		for _, nombre in fuertes do
			if ajustados[nombre] ~= nil then
				ajustados[nombre] *= factorFuertes
			end
		end
	end
	return ajustados
end

-- Elige un poder al azar según los pesos del grupo de esta posición.
-- "lista" da el orden en que se recorren los poderes (así, con la misma
-- secuencia de azar, sale siempre lo mismo: las tablas de Luau no tienen orden).
-- "llevado" es el poder de la otra casilla (nil si está vacía): ver
-- pesosAjustados.
function ReglasPoderes.elegir(
	posicion: number,
	total: number,
	lista: { string },
	pesos: ConfigPesos,
	aleatorio: () -> number,
	llevado: string?,
	fuertes: { string }?,
	factorFuertes: number?,
	excluidos: { [string]: boolean }?
): string
	local grupo = ReglasPoderes.pesosAjustados((pesos :: any)[ReglasPoderes.grupo(posicion, total)] :: Pesos, llevado, fuertes or {}, factorFuertes or 1)
	-- Los que no pueden salir ahora (el Doom, si ya salió uno en la carrera).
	if excluidos ~= nil then
		for nombre in excluidos do
			grupo[nombre] = 0
		end
	end
	local suma = 0
	for _, nombre in lista do
		suma += grupo[nombre] or 0
	end
	local tiro = aleatorio() * suma
	for _, nombre in lista do
		tiro -= grupo[nombre] or 0
		if tiro < 0 then
			return nombre
		end
	end
	-- Solo por redondeo (tiro justo en el borde): el último con peso.
	for i = #lista, 1, -1 do
		if (grupo[lista[i]] or 0) > 0 then
			return lista[i]
		end
	end
	return lista[1]
end

-- A quién persigue el bate del batazo: al que va justo adelante
-- (posición - 1). Si vas primero no hay nadie adelante: nil (no se gasta).
function ReglasPoderes.objetivoBatazo(posicion: number): number?
	if posicion <= 1 then
		return nil
	end
	return posicion - 1
end

-- ¿Puede salir un Doom de una caja? Solo uno por carrera: no si ya se usó
-- uno, ni si alguien lo lleva guardado (en cualquiera de sus casillas).
function ReglasPoderes.doomDisponible(usado: boolean, casillasDeTodos: { Casillas }): boolean
	if usado then
		return false
	end
	for _, c in casillasDeTodos do
		if c.activo == "Doom" or c.reserva == "Doom" then
			return false
		end
	end
	return true
end

-- Doom: ¿le pega a este rival? "lateral" es su distancia de costado a la
-- línea central al caer el láser y "fijo" la del círculo fijado. Con lag,
-- la duda favorece a quien esquiva: se le pega solo si está claramente
-- adentro (radio menos el margen).
function ReglasPoderes.doomPega(lateral: number, fijo: number, radio: number, margenLag: number): boolean
	return math.abs(lateral - fijo) < radio - margenLag
end

-- Doom: dónde queda el círculo fijado. Si el rival iba pegado al muro, se
-- corre hacia adentro para que siempre haya por dónde salir: entre el borde
-- del círculo y el muro queda al menos "salida" studs.
function ReglasPoderes.doomFijar(lateral: number, anchoPista: number, radio: number, salida: number): number
	local limite = math.max(anchoPista / 2 - radio - salida, 0)
	return math.clamp(lateral, -limite, limite)
end

-- A quién va Johnatan: al que va justo adelante; si vas primero, al que va
-- justo detrás (el más cercano detrás). Solo, nil.
function ReglasPoderes.objetivoJohnatan(posicion: number, total: number): number?
	if total < 2 then
		return nil
	end
	return if posicion > 1 then posicion - 1 else 2
end

-- El número de la cuenta de Johnatan (3, 2, 1) cuando faltan "hasta - ahora"
-- segundos; nil si ya terminó. Nunca pasa de "cuenta" ni baja de 1.
function ReglasPoderes.numeroCuenta(hasta: number, ahora: number, cuenta: number): number?
	if ahora >= hasta then
		return nil
	end
	return math.clamp(math.ceil(hasta - ahora - 1e-6), 1, cuenta)
end

-- Qué pasa cuando cae el rayo de Johnatan en el instante "t":
--   "Deshecho"  la mulita no está (cayó del mapa, reapareciendo): no hay rayo;
--   "Escapa"    lleva un turbo de al menos "minimo" (el rayo cae detrás);
--   "Bloqueado" la gorra, el caldero o la protección tras un golpe lo paran;
--   "Golpe"     lo tumba.
-- Escapar va antes que bloquear: quien escapa no gasta el caldero.
export type EstadoJohnatan = {
	cayo: boolean,
	turboExtra: number,
	turboHasta: number,
	protegida: boolean,
	caldero: boolean,
}
function ReglasPoderes.resultadoJohnatan(e: EstadoJohnatan, t: number, minimo: number): string
	if e.cayo then
		return "Deshecho"
	end
	if t < e.turboHasta and e.turboExtra >= minimo then
		return "Escapa"
	end
	if e.protegida or e.caldero then
		return "Bloqueado"
	end
	return "Golpe"
end

-- A quién persiguen las pulgas: el primero; si el primero eres tú, el segundo.
function ReglasPoderes.objetivoPulgas(posicion: number, total: number): number?
	if total < 2 then
		return nil
	end
	return if posicion == 1 then 2 else 1
end

-- Empujón del rebuzno para una mulita que está a (dx, dz) del que rebuzna:
-- hacia afuera, con la fuerza dada, y un poco hacia arriba. Si está justo
-- encima (sin dirección), la empuja hacia +X.
-- Devuelve la velocidad (vx, vy, vz), o nil si está fuera del radio.
function ReglasPoderes.empujeRebuzno(dx: number, dz: number, radio: number, fuerza: number, arriba: number): (number?, number, number)
	local distancia = math.sqrt(dx * dx + dz * dz)
	if distancia > radio then
		return nil, 0, 0
	end
	if distancia < 0.01 then
		return fuerza, arriba, 0
	end
	return dx / distancia * fuerza, arriba, dz / distancia * fuerza
end

-- ¿Está a (dx, dz) dentro del radio? (El bostezo contagia a quien lo está.)
function ReglasPoderes.dentroDelRadio(dx: number, dz: number, radio: number): boolean
	return dx * dx + dz * dz <= radio * radio
end

-- Un golpe que manda a volar a una mulita que va a (vx, vz): sale hacia
-- arriba y pierde parte de su velocidad horizontal (nunca la empuja hacia
-- atrás ni hacia adelante: así no la saca de la pista ni le da ventaja).
-- Lo usan el peñón, el batazo, la varilla, el rayo de Johnatan y la tapa de olla.
function ReglasPoderes.golpe(vx: number, vz: number, frenado: number, arriba: number): (number, number, number)
	local f = math.clamp(frenado, 0, 1)
	return -vx * f, arriba, -vz * f
end

-- Salto del globo para una mulita que mira hacia (ax, az) (dirección de largo 1).
function ReglasPoderes.saltoGlobo(ax: number, az: number, adelante: number, arriba: number): (number, number, number)
	return ax * adelante, arriba, az * adelante
end

-- Altura máxima de un salto que sale hacia arriba a "velocidad" studs/s con
-- esa gravedad (fórmula de tiro vertical: v² / 2g).
function ReglasPoderes.alturaSalto(velocidad: number, gravedad: number): number
	return velocidad * velocidad / (2 * gravedad)
end

-- Distancia en el plano del punto (px, pz) al segmento que va de (ax, az) a
-- (bx, bz). La varilla es un segmento: choca quien pasa cerca de cualquier
-- parte de ella, no solo del centro.
function ReglasPoderes.distanciaASegmento(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local largo2 = dx * dx + dz * dz
	local f = if largo2 > 0 then math.clamp(((px - ax) * dx + (pz - az) * dz) / largo2, 0, 1) else 0
	local cx, cz = ax + dx * f, az + dz * f
	return math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
end

-- ¿Choca la varilla a una mulita? Si pasa cerca en el plano y no va por
-- encima saltando ("altura" = cuánto más alta que la varilla está la mulita).
function ReglasPoderes.chocaVarilla(distancia: number, altura: number, radio: number, alturaSalto: number): boolean
	return distancia <= radio and altura <= alturaSalto
end

-- A quiénes toca la tapa de olla, en orden. "puntos" son las posiciones (x, z)
-- de los corredores en orden de carrera (1 = primero) y "posicion" la de quien
-- la lanza. El primero es el de adelante (o, si vas primero, el de atrás) si
-- está al alcance; después salta cada vez al rival más cercano que todavía no
-- tocó, si está al alcance del rebote. Nunca a quien la lanzó.
function ReglasPoderes.objetivosTapa(
	puntos: { { x: number, z: number } },
	posicion: number,
	rebotes: number,
	alcance: number,
	alcanceRebote: number
): { number }
	local lista: { number } = {}
	local total = #puntos
	if total < 2 or rebotes < 1 or puntos[posicion] == nil then
		return lista
	end
	local primero = if posicion > 1 then posicion - 1 else 2
	local function distancia(a: number, b: number): number
		local pa, pb = puntos[a], puntos[b]
		return math.sqrt((pa.x - pb.x) ^ 2 + (pa.z - pb.z) ^ 2)
	end
	if distancia(posicion, primero) > alcance then
		return lista
	end
	table.insert(lista, primero)
	local tocado: { [number]: boolean } = { [posicion] = true, [primero] = true }
	while #lista < rebotes do
		local desde = lista[#lista]
		local mejor, mejorDistancia = nil, alcanceRebote
		for i = 1, total do
			if not tocado[i] then
				local d = distancia(desde, i)
				if d <= mejorDistancia then
					mejor, mejorDistancia = i, d
				end
			end
		end
		if mejor == nil then
			break
		end
		table.insert(lista, mejor)
		tocado[mejor] = true
	end
	return lista
end

-- ¿Esquivó el batazo? "horaCliente" es cuándo dice el jugador que apretó (con
-- el reloj compartido); "golpe" es la hora del tercer golpe. Vale si apretó
-- dentro de la ventana alrededor del golpe. Como en el duelo, no se le cree
-- del todo: una hora más vieja que "ahora - margen" (el margen por su ping) o
-- del futuro se recorta.
function ReglasPoderes.esquivaBatazo(horaCliente: any, ahora: number, golpe: number, antes: number, despues: number, margen: number): boolean
	local hora = if typeof(horaCliente) == "number" and horaCliente == horaCliente then horaCliente else ahora
	hora = math.clamp(hora, ahora - margen, ahora)
	return hora >= golpe - antes and hora <= golpe + despues
end

-- ── Varilla: cuántas quedan en la pista ──
-- "duenos" son los dueños de las varillas que hay en la pista, de la más
-- vieja a la más nueva. Devuelve qué posiciones de esa lista hay que quitar
-- (de menor a mayor) para que nadie tenga más de "porJugador" y no haya más
-- de "total": siempre se van las más viejas.
function ReglasPoderes.varillasSobrantes(duenos: { string }, porJugador: number, total: number): { number }
	local quedan: { [number]: boolean } = {}
	local cuentaDe: { [string]: number } = {}
	local quedanTotal = 0
	-- De la más nueva a la más vieja: se quedan mientras haya lugar.
	for i = #duenos, 1, -1 do
		local dueno = duenos[i]
		local suyas = cuentaDe[dueno] or 0
		if suyas < porJugador and quedanTotal < total then
			quedan[i] = true
			cuentaDe[dueno] = suyas + 1
			quedanTotal += 1
		end
	end
	local quitar: { number } = {}
	for i = 1, #duenos do
		if not quedan[i] then
			table.insert(quitar, i)
		end
	end
	return quitar
end

-- ── Peñón y tapa: hacia dónde van ──
-- Gira la dirección (dx, dz) hacia (hx, hz), como mucho "giroMaximo"
-- radianes por segundo. Las dos de largo 1; devuelve otra de largo 1.
function ReglasPoderes.girarHacia(dx: number, dz: number, hx: number, hz: number, giroMaximo: number, dt: number): (number, number)
	local actual = math.atan2(dz, dx)
	local deseado = math.atan2(hz, hx)
	local diferencia = (deseado - actual + math.pi) % (2 * math.pi) - math.pi
	local paso = giroMaximo * dt
	local nuevo = actual + math.clamp(diferencia, -paso, paso)
	return math.cos(nuevo), math.sin(nuevo)
end

-- Mezcla la dirección de la pista (tx, tz) con la que va hacia un rival
-- (rx, rz), con "peso" para el rival (0 = solo la pista). Sin rival (nil),
-- la de la pista. Devuelve una dirección de largo 1.
function ReglasPoderes.mezclarRumbo(tx: number, tz: number, rx: number?, rz: number?, peso: number): (number, number)
	local x, z = tx, tz
	if rx ~= nil and rz ~= nil then
		x = tx * (1 - peso) + rx * peso
		z = tz * (1 - peso) + rz * peso
	end
	local largo = math.sqrt(x * x + z * z)
	if largo < 1e-6 then
		return tx, tz
	end
	return x / largo, z / largo
end

-- El punto más cercano a (px, pz) que está adelante (dentro del cono: el
-- coseno del ángulo con (dx, dz) es al menos "cono") y a menos de "radio".
-- Devuelve su posición en la lista, o nil.
function ReglasPoderes.masCercanoAdelante(
	px: number,
	pz: number,
	dx: number,
	dz: number,
	puntos: { { x: number, z: number } },
	radio: number,
	cono: number
): number?
	local mejor, mejorDistancia = nil, radio
	for i, punto in puntos do
		local ox, oz = punto.x - px, punto.z - pz
		local distancia = math.sqrt(ox * ox + oz * oz)
		if distancia > 1e-6 and distancia <= mejorDistancia and (ox * dx + oz * dz) / distancia >= cono then
			mejor, mejorDistancia = i, distancia
		end
	end
	return mejor
end

-- Rebote en un muro: la dirección (dx, dz) reflejada contra la pared de
-- normal (nx, nz) (como una pelota de billar). Devuelve una dirección de
-- largo 1.
function ReglasPoderes.reflejar(dx: number, dz: number, nx: number, nz: number): (number, number)
	local largoN = math.sqrt(nx * nx + nz * nz)
	if largoN < 1e-6 then
		return -dx, -dz
	end
	nx, nz = nx / largoN, nz / largoN
	local punto = dx * nx + dz * nz
	local rx, rz = dx - 2 * punto * nx, dz - 2 * punto * nz
	local largo = math.sqrt(rx * rx + rz * rz)
	return rx / largo, rz / largo
end

-- ── Las dos casillas: el activo y la reserva ──
-- Cada corredor lleva hasta 2 poderes. "cargas" solo la tiene la varilla
-- (nil = sin cargas); las cargas van con su poder cuando se intercambian.
export type Casillas = {
	activo: string?,
	cargas: number?,
	reserva: string?,
	cargasReserva: number?,
}

function ReglasPoderes.casillasVacias(): Casillas
	return { activo = nil, cargas = nil, reserva = nil, cargasReserva = nil }
end

-- ¿Cabe otro poder? (Con las dos llenas, la caja se rompe y no da nada.)
function ReglasPoderes.hayLugar(c: Casillas): boolean
	return c.activo == nil or c.reserva == nil
end

-- El poder que ya llevas, para no repetirlo en la caja siguiente (nil si
-- no llevas ninguno).
function ReglasPoderes.llevado(c: Casillas): string?
	return c.activo or c.reserva
end

-- Guarda un poder nuevo: al activo si está vacío; si no, a la reserva. Si
-- no hay lugar, devuelve las casillas como estaban y false.
function ReglasPoderes.recibir(c: Casillas, poder: string, cargas: number?): (Casillas, boolean)
	if c.activo == nil then
		return { activo = poder, cargas = cargas, reserva = c.reserva, cargasReserva = c.cargasReserva }, true
	elseif c.reserva == nil then
		return { activo = c.activo, cargas = c.cargas, reserva = poder, cargasReserva = cargas }, true
	end
	return c, false
end

-- Gasta el activo entero: la reserva pasa sola a activa.
function ReglasPoderes.gastar(c: Casillas): Casillas
	return { activo = c.reserva, cargas = c.cargasReserva, reserva = nil, cargasReserva = nil }
end

-- Gasta una carga del activo (la varilla): con la última, se gasta entero.
function ReglasPoderes.gastarCarga(c: Casillas): Casillas
	local cargas = c.cargas
	if cargas ~= nil and cargas > 1 then
		return { activo = c.activo, cargas = cargas - 1, reserva = c.reserva, cargasReserva = c.cargasReserva }
	end
	return ReglasPoderes.gastar(c)
end

-- Q: el activo y la reserva cambian de lugar, cada uno con sus cargas.
-- Con una sola casilla llena no cambia nada (devuelve false).
function ReglasPoderes.intercambiar(c: Casillas): (Casillas, boolean)
	if c.activo == nil or c.reserva == nil then
		return c, false
	end
	return { activo = c.reserva, cargas = c.cargasReserva, reserva = c.activo, cargasReserva = c.cargas }, true
end

-- ¿Se puede lanzar otro ataque grande? (Equilibrio: hay un máximo a la vez.)
function ReglasPoderes.puedeAtaqueGrande(activos: number, maximo: number): boolean
	return activos < maximo
end

return ReglasPoderes
