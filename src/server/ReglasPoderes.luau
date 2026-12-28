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

-- Elige un poder al azar según los pesos del grupo de esta posición.
-- "lista" da el orden en que se recorren los poderes (así, con la misma
-- secuencia de azar, sale siempre lo mismo: las tablas de Luau no tienen orden).
function ReglasPoderes.elegir(posicion: number, total: number, lista: { string }, pesos: ConfigPesos, aleatorio: () -> number): string
	local grupo = (pesos :: any)[ReglasPoderes.grupo(posicion, total)] :: Pesos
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

-- A quién persigue el muñeco del batazo: al que va justo adelante
-- (posición - 1). Si vas primero no hay nadie adelante: nil (no se gasta).
function ReglasPoderes.objetivoBatazo(posicion: number): number?
	if posicion <= 1 then
		return nil
	end
	return posicion - 1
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
-- Lo usan el peñón, el batazo, la varilla, el martillo y la tapa de olla.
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

-- ¿Se puede lanzar otro ataque grande? (Equilibrio: hay un máximo a la vez.)
function ReglasPoderes.puedeAtaqueGrande(activos: number, maximo: number): boolean
	return activos < maximo
end

return ReglasPoderes
