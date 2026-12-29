--!strict
-- ReglasTienda
-- Las reglas de las monedas y las skins, puras (sin Roblox), para probarlas en
-- pruebas/ReglasTienda.prueba.luau: premios por carrera, comprar, equipar,
-- limpiar los datos guardados y esperar entre reintentos.
-- Lo usa ServicioDatos.

local ReglasTienda = {}

-- Los mismos tipos que en ReglasProgreso (se repiten aquí para no tener que
-- requerir un módulo desde otro: las reglas se prueban sueltas, fuera de Roblox).
type Records = { [string]: number }
type EstadoMisiones = { Dia: number, Progreso: { [string]: number }, Cobradas: { [string]: boolean } }

-- Los datos guardados de un jugador.
export type Datos = {
	Version: number,
	Monedas: number,
	-- Skins compradas: id → true.
	Skins: { [string]: boolean },
	-- La skin puesta, o nil = los colores propios de la mulita.
	SkinEquipada: string?,
	-- Récords por pista y misiones del día (los limpia y cambia ReglasProgreso;
	-- aquí solo se llevan de una copia a la otra).
	Records: Records?,
	Misiones: EstadoMisiones?,
	-- Ayudas que ya vio (la práctica de la primera vez, la de cada poder y
	-- cada duelo): clave → true. Ver ConfiguracionAyudas.
	Ayudas: { [string]: boolean }?,
	-- La opción "Manejo" ("Flechas"; nil = la de siempre, WASD). Ver
	-- ReglasManejo.
	Manejo: string?,
	-- La opción "Velocímetro" ("Tajada"; nil = el de siempre, Herradura).
	Velocimetro: string?,
}

export type ConfigPremios = {
	PorPosicion: { number },
	NoTermino: number,
}

-- Lo que necesitan estas reglas de ConfiguracionTienda.
export type Config = {
	Skins: { [string]: { Precio: number, Exclusiva: string? } },
	MaximoMonedas: number,
	VersionDatos: number,
	EsperaInicial: number,
	EsperaMaxima: number,
}

-- Monedas que gana un jugador al terminar una carrera. "cruces" son los
-- checkpoints que cruzó: quien no cruzó ninguno no corrió (se quedó quieto en
-- la parrilla) y no gana nada; si no, alguien podría juntar monedas sin jugar,
-- porque la IA hace que siempre haya carrera.
function ReglasTienda.monedasPorCarrera(posicion: number, termino: boolean, cruces: number, cfg: ConfigPremios): number
	if not termino then
		return if cruces > 0 then cfg.NoTermino else 0
	end
	local tabla = cfg.PorPosicion
	return tabla[math.clamp(posicion, 1, #tabla)]
end

-- Datos de un jugador nuevo.
function ReglasTienda.nuevos(cfg: Config): Datos
	return { Version = cfg.VersionDatos, Monedas = 0, Skins = {}, SkinEquipada = nil }
end

-- Convierte lo que vino del guardado (puede ser nil, viejo o estar roto) en datos
-- válidos: monedas enteras entre 0 y el máximo, solo skins que existen, y la
-- equipada solo si la tiene. Nunca confía en lo guardado a ciegas.
function ReglasTienda.normalizar(crudo: any, cfg: Config): Datos
	local datos = ReglasTienda.nuevos(cfg)
	if typeof(crudo) ~= "table" then
		return datos
	end
	local monedas = crudo.Monedas
	if typeof(monedas) == "number" and monedas == monedas then -- (monedas == monedas descarta NaN)
		datos.Monedas = math.clamp(math.floor(monedas), 0, cfg.MaximoMonedas)
	end
	if typeof(crudo.Skins) == "table" then
		for id, tiene in crudo.Skins do
			if typeof(id) == "string" and tiene == true and cfg.Skins[id] ~= nil then
				datos.Skins[id] = true
			end
		end
	end
	local equipada = crudo.SkinEquipada
	if typeof(equipada) == "string" and datos.Skins[equipada] then
		datos.SkinEquipada = equipada
	end
	return datos
end

-- Copia de los datos (las reglas nunca cambian los datos que reciben: si algo
-- falla a mitad de camino, los originales quedan intactos).
local function copiar(datos: Datos): Datos
	local skins: { [string]: boolean } = {}
	for id, tiene in datos.Skins do
		skins[id] = tiene
	end
	return {
		Version = datos.Version,
		Monedas = datos.Monedas,
		Skins = skins,
		SkinEquipada = datos.SkinEquipada,
		-- ReglasProgreso nunca cambia estas tablas (devuelve otras), así que se
		-- pueden compartir entre copias.
		Records = datos.Records,
		Misiones = datos.Misiones,
		Ayudas = datos.Ayudas,
		Manejo = datos.Manejo,
		Velocimetro = datos.Velocimetro,
	}
end

-- Las ayudas guardadas, limpias: solo las claves que existen ("validas") y
-- marcadas con true. Lo que no es una tabla queda vacío.
function ReglasTienda.normalizarAyudas(crudo: any, validas: { string }): { [string]: boolean }
	local limpias: { [string]: boolean } = {}
	if typeof(crudo) ~= "table" then
		return limpias
	end
	for _, clave in validas do
		if crudo[clave] == true then
			limpias[clave] = true
		end
	end
	return limpias
end

-- La opción "Manejo" guardada, limpia: solo "Flechas" se guarda (la de
-- siempre, WASD, queda como nil y no ocupa lugar).
function ReglasTienda.normalizarManejo(crudo: any): string?
	return if crudo == "Flechas" then "Flechas" else nil
end

-- Elige la opción "Manejo". Devuelve los datos nuevos, o nil si no hace
-- falta cambiar nada (lo mismo que ya tenía, o algo que no es una opción).
function ReglasTienda.elegirManejo(datos: Datos, opcion: any): Datos?
	if opcion ~= "WASD" and opcion ~= "Flechas" then
		return nil
	end
	local nueva = ReglasTienda.normalizarManejo(opcion)
	if nueva == datos.Manejo then
		return nil
	end
	local nuevos = copiar(datos)
	nuevos.Manejo = nueva
	return nuevos
end

-- La opción "Velocímetro" guardada, limpia: solo "Tajada" se guarda. El de
-- siempre, Herradura, queda como nil: así los jugadores que ya tenían datos
-- guardados (sin este campo) empiezan con Herradura.
function ReglasTienda.normalizarVelocimetro(crudo: any): string?
	return if crudo == "Tajada" then "Tajada" else nil
end

-- Elige la opción "Velocímetro". Devuelve los datos nuevos, o nil si no
-- hace falta cambiar nada (lo mismo que ya tenía, o algo que no es una
-- opción).
function ReglasTienda.elegirVelocimetro(datos: Datos, opcion: any): Datos?
	if opcion ~= "Herradura" and opcion ~= "Tajada" then
		return nil
	end
	local nueva = ReglasTienda.normalizarVelocimetro(opcion)
	if nueva == datos.Velocimetro then
		return nil
	end
	local nuevos = copiar(datos)
	nuevos.Velocimetro = nueva
	return nuevos
end

-- Marca una ayuda como vista. Devuelve los datos nuevos, o nil si no hace
-- falta cambiar nada (clave que no existe, o ya vista).
function ReglasTienda.marcarAyuda(datos: Datos, clave: any, validas: { string }): Datos?
	if typeof(clave) ~= "string" or table.find(validas, clave) == nil then
		return nil
	end
	local ayudas: { [string]: boolean } = datos.Ayudas or {}
	if ayudas[clave] then
		return nil
	end
	local nuevas: { [string]: boolean } = {}
	for k, v in ayudas do
		nuevas[k] = v
	end
	nuevas[clave] = true
	local nuevos = copiar(datos)
	nuevos.Ayudas = nuevas
	return nuevos
end

-- Suma monedas (sin pasar del máximo).
function ReglasTienda.sumar(datos: Datos, monedas: number, cfg: Config): Datos
	local nuevos = copiar(datos)
	nuevos.Monedas = math.clamp(nuevos.Monedas + math.max(math.floor(monedas), 0), 0, cfg.MaximoMonedas)
	return nuevos
end

-- Compra una skin. Devuelve los datos nuevos, o nil y el motivo si no se puede.
function ReglasTienda.comprar(datos: Datos, id: string, cfg: Config): (Datos?, string?)
	local skin = cfg.Skins[id]
	if skin == nil then
		return nil, "Esa skin no existe"
	end
	if datos.Skins[id] then
		return nil, "Ya la tienes"
	end
	if skin.Exclusiva ~= nil then
		-- Lo que diga el cliente no importa: esta se gana, no se compra.
		return nil, skin.Exclusiva
	end
	if datos.Monedas < skin.Precio then
		return nil, "Te faltan monedas"
	end
	local nuevos = copiar(datos)
	nuevos.Monedas -= skin.Precio
	nuevos.Skins[id] = true
	return nuevos, nil
end

-- Regala una skin (el premio de la copa). Devuelve los datos nuevos, o nil si
-- la skin no existe o ya la tenía. Lo decide solo el servidor.
function ReglasTienda.regalar(datos: Datos, id: string, cfg: Config): Datos?
	if cfg.Skins[id] == nil or datos.Skins[id] then
		return nil
	end
	local nuevos = copiar(datos)
	nuevos.Skins[id] = true
	return nuevos
end

-- Se pone una skin que ya tiene (nil = sacarse la skin).
function ReglasTienda.equipar(datos: Datos, id: string?): (Datos?, string?)
	if id ~= nil and not datos.Skins[id] then
		return nil, "No tienes esa skin"
	end
	local nuevos = copiar(datos)
	nuevos.SkinEquipada = id
	return nuevos, nil
end

-- Segundos de espera antes del reintento número "intento" (1, 2, 3…): cada vez
-- el doble, sin pasar de EsperaMaxima. Así, si Roblox está saturado, no lo
-- saturamos más con pedidos seguidos.
function ReglasTienda.esperaReintento(intento: number, cfg: Config): number
	return math.min(cfg.EsperaInicial * 2 ^ (intento - 1), cfg.EsperaMaxima)
end

-- Intenta "accion" hasta "intentos" veces, esperando entre cada una. "accion"
-- devuelve si salió bien y un valor. "esperar" es task.wait en el juego (en la
-- prueba, una función que no espera de verdad).
function ReglasTienda.conReintentos<T>(
	accion: () -> (boolean, T?),
	intentos: number,
	esperar: (number) -> (),
	cfg: Config
): (boolean, T?)
	for intento = 1, intentos do
		local bien, valor = accion()
		if bien then
			return true, valor
		end
		if intento < intentos then
			esperar(ReglasTienda.esperaReintento(intento, cfg))
		end
	end
	return false, nil
end

return ReglasTienda
