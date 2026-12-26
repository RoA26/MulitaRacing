--!strict
-- ReglasGalope
-- La regla que decide cómo sale un galope según cuánto tardó el segundo toque.
-- ¿Por qué aparte de ControlGalope? Porque es una cuenta pura: no toca jugadores,
-- mulitas ni servicios de Roblox. Así se puede probar fuera de Studio con el
-- programa "luau" (ver pruebas/ReglasGalope.prueba.luau) y estar seguros de que,
-- por ejemplo, un doble toque rápido nunca da turbo.
--
-- No hace "require" de la configuración: la recibe como parámetro. Así la prueba
-- puede pasarle números propios sin necesitar Roblox.

local ReglasGalope = {}

-- Los únicos resultados posibles de confirmar un galope.
export type Resultado = "Perfecto" | "Debil" | "Perdido"

-- Los números de ConfiguracionMulita.Galope que usa la regla.
export type Tiempos = {
	DuracionAnillo: number,
	VentanaPerfecta: number,
	TiempoMinimoConfirmacion: number,
	TiempoMaximoAtraso: number,
}

-- "transcurrido" = segundos entre el primer y el segundo toque, medidos por el
-- servidor (nunca por el cliente).
function ReglasGalope.clasificar(transcurrido: number, tiempos: Tiempos): Resultado
	-- Demasiado pronto: fue un doble toque, no un intento de acertar el anillo.
	if transcurrido < tiempos.TiempoMinimoConfirmacion then
		return "Perdido"
	end

	-- desvio: cuánto se adelantó (negativo) o se atrasó (positivo) respecto del
	-- momento en que el anillo se cierra.
	local desvio = transcurrido - tiempos.DuracionAnillo
	if math.abs(desvio) <= tiempos.VentanaPerfecta then
		return "Perfecto"
	elseif desvio <= tiempos.TiempoMaximoAtraso then
		-- Algo adelantado (pero después del tiempo mínimo) o un poco atrasado.
		return "Debil"
	end
	-- Demasiado tarde.
	return "Perdido"
end

return ReglasGalope
