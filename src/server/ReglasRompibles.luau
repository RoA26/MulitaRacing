--!strict
-- ReglasRompibles
-- Las cuentas de los objetos rompibles, sin nada de Roblox (solo números), para
-- poder probarlas con luau (ver pruebas/ReglasRompibles.prueba.luau).

local ReglasRompibles = {}

-- Dónde va un objeto en un tramo que va de (ax, az) a (bx, bz): a "fraccion"
-- del largo y "lateral" studs hacia un costado (lado 1 = derecha, -1 =
-- izquierda, mirando en el sentido de carrera). Devuelve x y z.
function ReglasRompibles.lugar(ax: number, az: number, bx: number, bz: number, fraccion: number, lateral: number, lado: number): (number, number)
	local dx, dz = bx - ax, bz - az
	local largo = math.sqrt(dx * dx + dz * dz)
	local x, z = ax + dx * fraccion, az + dz * fraccion
	if largo < 0.001 then
		return x, z
	end
	-- La derecha de una dirección (dx, dz) mirando desde arriba es (-dz, dx)
	-- con Y hacia arriba y -Z hacia adelante, como en Roblox.
	local derechaX, derechaZ = -dz / largo, dx / largo
	return x + derechaX * lateral * lado, z + derechaZ * lateral * lado
end

-- De qué lado va el objeto número n de una pista: se alternan, el primero a la
-- derecha.
function ReglasRompibles.lado(n: number): number
	return if n % 2 == 1 then 1 else -1
end

-- ¿Lo rompe una mulita que está a (dx, dz) de su centro? "radio" es la mitad
-- del objeto (lo más ancho) y "distancia" lo que se suma (un roce también).
-- Solo cuenta lo horizontal: así también lo rompe quien pasa saltando bajito.
function ReglasRompibles.rompe(dx: number, dz: number, radio: number, distancia: number): boolean
	local alcance = radio + distancia
	return dx * dx + dz * dz <= alcance * alcance
end

-- Medidas de un objeto según su forma: su alto y su radio (la mitad de lo más
-- ancho, visto desde arriba). Un cilindro de Roblox está acostado sobre el
-- eje X; parado, su alto es X y su diámetro, Y.
function ReglasRompibles.medidas(forma: string, x: number, y: number, z: number): (number, number)
	if forma == "Cylinder" then
		return x, math.max(y, z) / 2
	end
	return y, math.max(x, z) / 2
end

-- La distancia al centro del camino (con signo, + = derecha) del objeto
-- número n: la de su lista si la tiene, o "lateral" alternando lados.
function ReglasRompibles.lateralDe(n: number, laterales: { number }?, lateral: number): number
	if laterales ~= nil and laterales[n] ~= nil then
		return laterales[n]
	end
	return lateral * ReglasRompibles.lado(n)
end

return ReglasRompibles
