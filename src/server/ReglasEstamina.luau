--!strict
-- ReglasEstamina
-- Las cuentas de la estamina: cuánto se recarga, si alcanza para galopar y
-- cuánto queda al cobrar. Lógica pura (sin Roblox), probada en
-- pruebas/ReglasEstamina.prueba.luau. La usa ControlGalope.

local ReglasEstamina = {}

-- Los números de ConfiguracionMulita.Estamina.
export type Config = {
	Maxima: number,
	RecargaPorSegundo: number,
	CostoGalope: number,
}

-- Estamina después de "dt" segundos. No se recarga mientras galopa (con el
-- anillo abierto o con turbo): si no, el turbo saldría casi gratis.
-- Nunca pasa del máximo ni baja de 0.
function ReglasEstamina.recargar(estamina: number, dt: number, galopando: boolean, config: Config): number
	if galopando then
		return math.clamp(estamina, 0, config.Maxima)
	end
	return math.clamp(estamina + config.RecargaPorSegundo * math.max(dt, 0), 0, config.Maxima)
end

-- ¿Alcanza para empezar un galope?
function ReglasEstamina.alcanza(estamina: number, config: Config): boolean
	return estamina >= config.CostoGalope
end

-- Estamina que queda después de pagar un galope.
function ReglasEstamina.cobrar(estamina: number, config: Config): number
	return math.max(estamina - config.CostoGalope, 0)
end

return ReglasEstamina
