--!strict
-- RutaPista
-- Cuentas para seguir la línea central de una pista (el circuito cerrado de
-- puntos de ConfiguracionPista). Las usa el manejo del jugador durante un
-- duelo de flechas: mientras aprieta flechas no puede manejar, así que la
-- mulita sigue la pista sola (ver ManejoMulita).
-- Trabaja con números sueltos (x, z) y no con Vector3 para poder probarlo
-- fuera de Roblox (pruebas/RutaPista.prueba.luau).

local RutaPista = {}

-- El punto de la línea central que está "adelante" studs más allá del punto
-- de la línea más cercano a (px, pz). "xs" y "zs" son los puntos del circuito
-- en orden de carrera (el último se une con el primero). Devuelve el punto y
-- a qué distancia de la línea está (px, pz) (para saber si va por un atajo).
function RutaPista.objetivo(xs: { number }, zs: { number }, px: number, pz: number, adelante: number): (number, number, number)
	local n = #xs
	if n < 2 then
		return px, pz, 0
	end
	-- 1. El tramo (i → i+1) más cercano y en qué parte de él está.
	local mejor, mejorFraccion, mejorDistancia = 1, 0, math.huge
	for i = 1, n do
		local j = i % n + 1
		local ax, az = xs[i], zs[i]
		local dx, dz = xs[j] - ax, zs[j] - az
		local largo2 = dx * dx + dz * dz
		local f = if largo2 > 0 then math.clamp(((px - ax) * dx + (pz - az) * dz) / largo2, 0, 1) else 0
		local cx, cz = ax + dx * f, az + dz * f
		local distancia = math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
		if distancia < mejorDistancia then
			mejor, mejorFraccion, mejorDistancia = i, f, distancia
		end
	end
	-- 2. Desde ahí, caminamos "adelante" studs por la línea.
	local i = mejor
	local j = i % n + 1
	local x, z = xs[i] + (xs[j] - xs[i]) * mejorFraccion, zs[i] + (zs[j] - zs[i]) * mejorFraccion
	local falta = adelante
	for _ = 1, n do
		local tx, tz = xs[j], zs[j]
		local tramo = math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2)
		if tramo >= falta and tramo > 0 then
			local f = falta / tramo
			return x + (tx - x) * f, z + (tz - z) * f, mejorDistancia
		end
		falta -= tramo
		x, z = tx, tz
		j = j % n + 1
	end
	return x, z, mejorDistancia
end

-- Ángulo de una dirección (dx, dz) con la convención del rumbo de
-- ManejoArcade: 0 = hacia -Z ("adelante" en Roblox), positivo = izquierda.
function RutaPista.angulo(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- Cuánto girar (de -1 a 1) para pasar del rumbo actual al deseado.
function RutaPista.giro(rumbo: number, deseado: number, ganancia: number): number
	local diferencia = (deseado - rumbo + math.pi) % (2 * math.pi) - math.pi
	return math.clamp(diferencia * ganancia, -1, 1)
end

return RutaPista
