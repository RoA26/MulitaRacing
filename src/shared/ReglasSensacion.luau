--!strict
-- ReglasSensacion
-- Las cuentas de la sensación de velocidad, puras (sin Roblox), para probarlas
-- en pruebas/ReglasSensacion.prueba.luau. Las usan CamaraMulita (campo de
-- visión), SensacionVelocidad (líneas y polvo) y SonidosCarrera (cascos).

local ReglasSensacion = {}

export type Config = {
	Desde: number,
	Hasta: number,
	CampoExtra: number,
	CampoExtraSuperTurbo: number,
	CampoMaximo: number,
	Lineas: number,
	LineasSuperTurbo: number,
	Polvo: number,
	PolvoSuperTurbo: number,
	FactorMedia: number,
}

-- Qué tan fuerte se siente la velocidad: 0 (despacio) a 1 (lo más fuerte).
function ReglasSensacion.intensidad(rapidez: number, maxima: number, cfg: Config): number
	local desde, hasta = cfg.Desde * maxima, cfg.Hasta * maxima
	return math.clamp((rapidez - desde) / math.max(hasta - desde, 1e-6), 0, 1)
end

-- Grados de campo de visión que se suman a "base" (lo que ya pone la cámara).
-- "factor" es el de la opción Cámara (1 normal, menos en suave o quieta).
-- Con efectos reducidos no se suma nada. Nunca pasa de CampoMaximo.
function ReglasSensacion.campo(base: number, intensidad: number, superTurbo: boolean, factor: number, reducidos: boolean, cfg: Config): number
	if reducidos then
		return math.min(base, cfg.CampoMaximo)
	end
	local extra = if superTurbo then cfg.CampoExtraSuperTurbo else cfg.CampoExtra
	return math.min(base + extra * intensidad * math.clamp(factor, 0, 1), cfg.CampoMaximo)
end

-- Cuántas partículas por segundo ("Lineas" o "Polvo"), según la calidad
-- ("Alta", "Media" o "Baja") y las opciones. En Baja y con efectos
-- reducidos, ninguna.
function ReglasSensacion.cantidad(normal: number, super: number, intensidad: number, superTurbo: boolean, calidad: string, reducidos: boolean, cfg: Config): number
	if reducidos or calidad == "Baja" then
		return 0
	end
	local cantidad = if superTurbo then super else normal * intensidad
	if calidad == "Media" then
		cantidad *= cfg.FactorMedia
	end
	return cantidad
end

return ReglasSensacion
