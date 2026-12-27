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

-- A quién lanza la herradura: el de adelante más cercano (posición - 1); si vas
-- primero, el que viene detrás. nil si corres solo.
function ReglasPoderes.objetivoHerradura(posicion: number, total: number): number?
	if total < 2 then
		return nil
	end
	if posicion > 1 then
		return posicion - 1
	end
	return 2
end

-- A quién le pega el bate: al que va justo adelante (posición - 1). Si vas
-- primero no hay nadie adelante: nil (el bate le pega al aire).
function ReglasPoderes.objetivoBate(posicion: number): number?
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

-- Golpe de la herradura a una mulita que va a (vx, vz): le quita parte de la
-- velocidad horizontal y la lanza hacia arriba.
function ReglasPoderes.golpeHerradura(vx: number, vz: number, frenado: number, arriba: number): (number, number, number)
	return -vx * frenado, arriba, -vz * frenado
end

-- Golpe del bate a una mulita que va a (vx, vz): sale volando hacia arriba y
-- pierde parte de su velocidad horizontal (nunca la empuja hacia atrás ni
-- hacia adelante: así no la saca de la pista ni le da ventaja).
function ReglasPoderes.golpeBate(vx: number, vz: number, frenado: number, arriba: number): (number, number, number)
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

return ReglasPoderes
