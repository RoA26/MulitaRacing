--!strict
-- ReglasSuperTurbo
-- Las reglas del súper turbo, puras (sin Roblox), para probarlas en
-- pruebas/ReglasSuperTurbo.prueba.luau. Las usa ControlGalope.

local ReglasSuperTurbo = {}

export type ConfigSuperTurbo = {
	PerfectosNecesarios: number,
}

-- Anota el resultado de un galope en la cadena de perfectos.
-- Devuelve la nueva cadena y si toca súper turbo.
--   - Sin alfalfa activa, la cadena no cuenta (vuelve a 0).
--   - Débil o perdido la corta.
--   - Al llegar a PerfectosNecesarios: súper turbo, y la cadena vuelve a 0.
function ReglasSuperTurbo.registrar(cadena: number, perfecto: boolean, alfalfaActiva: boolean, cfg: ConfigSuperTurbo): (number, boolean)
	if not alfalfaActiva or not perfecto then
		return 0, false
	end
	local nueva = cadena + 1
	if nueva >= cfg.PerfectosNecesarios then
		return 0, true
	end
	return nueva, false
end

-- Lo más rápido que se pueden hacer N galopes perfectos seguidos, desde que se
-- abre el primer anillo hasta que se confirma el último (sin errores ni
-- demoras): cada galope tarda lo que dura el anillo; entre uno y otro, el turbo
-- y la espera.
function ReglasSuperTurbo.tiempoMinimo(
	cantidad: number,
	duracionAnillo: number,
	duracionTurbo: number,
	espera: number
): number
	return duracionAnillo + (cantidad - 1) * (duracionTurbo + espera + duracionAnillo)
end

-- Tono del color de la pantalla (0 a 1, la vuelta de colores) en el segundo t.
function ReglasSuperTurbo.tono(t: number, periodo: number): number
	return (t / periodo) % 1
end

return ReglasSuperTurbo
