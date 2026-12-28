--!strict
-- ReglasSuperTurbo
-- Las reglas del súper turbo, puras (sin Roblox), para probarlas en
-- pruebas/ReglasSuperTurbo.prueba.luau. Hoy queda la cuenta del color de la
-- pantalla (la misma que hace EfectosSuperTurbo).

local ReglasSuperTurbo = {}

-- Tono del color de la pantalla (0 a 1, la vuelta de colores) en el segundo t.
function ReglasSuperTurbo.tono(t: number, periodo: number): number
	return (t / periodo) % 1
end

return ReglasSuperTurbo
