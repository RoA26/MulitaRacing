-- Reemplazos mínimos de tipos de Roblox para cargar los módulos de configuración
-- fuera de Studio. comprobar.sh pega este texto ARRIBA de cada módulo de
-- configuración y guarda el resultado en .herramientas/pruebas/.
-- Solo construyen tablas con los mismos campos: las pruebas leen números, no
-- hacen cuentas con vectores ni colores.
local Vector3 = {
	new = function(x: number?, y: number?, z: number?)
		return { X = x or 0, Y = y or 0, Z = z or 0 }
	end,
}
local Color3 = {
	fromRGB = function(r: number, g: number, b: number)
		return { R = r / 255, G = g / 255, B = b / 255 }
	end,
}
