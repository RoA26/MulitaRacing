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

return ReglasRompibles
