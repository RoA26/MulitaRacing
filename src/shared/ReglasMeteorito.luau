--!strict
-- ReglasMeteorito
-- Las cuentas del meteorito, puras (sin Roblox), para probarlas en
-- pruebas/ReglasMeteorito.prueba.luau. Las usan ControlMeteorito (servidor) y
-- EfectosEventos (la roca que cae en cada pantalla).

local ReglasMeteorito = {}

-- En qué parte de la carrera cae (entre "desde" y "hasta", al azar).
function ReglasMeteorito.momento(desde: number, hasta: number, aleatorio: () -> number): number
	return desde + aleatorio() * math.max(hasta - desde, 0)
end

-- ¿Puede caer ahora?
--   - como mucho uno por carrera ("yaCayo");
--   - cuando el primero llegó al momento elegido;
--   - nunca durante un duelo ni justo después (la cámara lenta y los
--     premios del duelo ya son bastante lío).
function ReglasMeteorito.puedeCaer(yaCayo: boolean, fraccionPrimero: number, momento: number, hayDuelo: boolean): boolean
	return not yaCayo and not hayDuelo and fraccionPrimero >= momento
end

-- ¿Le pega a una mulita que está corrida (dx, dy, dz) del centro del círculo?
-- Adentro del círculo y no muy por encima del piso (quien pasa saltando
-- alto se salva; quien está más abajo, en otro piso de la pista, también).
function ReglasMeteorito.alcanza(dx: number, dy: number, dz: number, radio: number, alto: number): boolean
	return dx * dx + dz * dz <= radio * radio and dy >= -alto / 2 and dy <= alto
end

-- Altura de la roca sobre el piso, "t" segundos después del aviso: baja cada
-- vez más rápido (como algo que cae) y llega a 0 justo al terminar el aviso.
function ReglasMeteorito.altura(t: number, aviso: number, alturaCaida: number): number
	local resto = math.clamp(1 - t / aviso, 0, 1)
	return alturaCaida * resto * resto
end

return ReglasMeteorito
