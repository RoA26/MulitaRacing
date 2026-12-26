--!strict
-- ReglasSesion
-- El "bloqueo de sesión" del guardado: que dos servidores nunca escriban a la vez
-- los datos del mismo jugador (F1 de la auditoría final).
--
-- ¿Por qué hace falta? Si alguien pasa de un servidor a otro muy rápido, el
-- servidor nuevo puede leer sus datos ANTES de que el viejo termine de guardar la
-- última carrera. Después el nuevo guarda encima y esa carrera se pierde (o peor:
-- se podría comprar en un servidor y "deshacer" la compra en otro).
--
-- Cómo funciona: junto con los datos se guarda una marca
--     Sesion = { Dueno = "ficha", Hasta = hora }
-- que dice "estos datos los está usando tal servidor hasta tal hora".
--   - Al CARGAR, el servidor toma la marca solo si no hay ninguna, si ya venció
--     (el servidor que la tenía se cayó y nunca la soltó) o si ya es suya.
--     Si la tiene otro y no venció, espera y reintenta.
--   - Al GUARDAR, escribe solo si la marca sigue siendo suya, y la renueva.
--     Si ya no es suya (otro servidor la tomó cuando venció), no escribe nada:
--     los datos del otro servidor son más nuevos.
--   - Al SALIR o al CERRAR, guarda y suelta la marca, para que el próximo
--     servidor no tenga que esperar a que venza.
--
-- Este módulo no usa Roblox: recibe el almacén y el reloj como funciones. Así
-- pruebas/ReglasSesion.prueba.luau puede simular servidores que se caen, cierres
-- y DataStores que fallan. ServicioDatos le pasa el DataStore de verdad.

local ReglasSesion = {}

export type Sesion = {
	-- Ficha única de una carga en un servidor (servidor + jugador + número).
	-- No alcanza con el servidor: si el jugador sale y vuelve a entrar al mismo
	-- servidor, la carga nueva no debe confundirse con la vieja.
	Dueno: string,
	-- Hora (os.time, en segundos) en que la marca vence si nadie la renueva.
	Hasta: number,
}

-- Lo que necesitan estas reglas de ConfiguracionTienda.
export type Config = {
	DuracionSesion: number,
	IntentosSesionOcupada: number,
	EsperaSesionOcupada: number,
	Intentos: number,
	EsperaInicial: number,
	EsperaMaxima: number,
}

-- El almacén, visto de forma simple: "actualizar" hace lo que UpdateAsync
-- (llama a la función con lo guardado; si devuelve nil, no escribe nada) y
-- devuelve si Roblox respondió (false = error, conviene reintentar).
export type Almacen = {
	actualizar: (clave: string, transformar: (any) -> any) -> boolean,
}

-- Lo que el juego le presta a estas reglas: el reloj compartido entre servidores
-- (os.time) y una forma de esperar (task.wait). En la prueba, versiones falsas.
export type Entorno = {
	ahora: () -> number,
	esperar: (number) -> (),
}

-- Resultados posibles.
--   "tomada": la sesión es nuestra; se puede jugar y guardar.
--   "ocupada": la tiene otro servidor y no venció.
--   "fallo": Roblox no respondió (después de todos los reintentos).
--   "guardado": se escribió.
--   "perdida": la sesión ya no es nuestra; no se escribió nada.
export type Resultado = "tomada" | "ocupada" | "fallo" | "guardado" | "perdida"

-- Separa lo guardado en (datos, sesión). Acepta el formato viejo, de antes del
-- bloqueo, en que lo guardado eran los datos sueltos y no había sesión.
function ReglasSesion.separar(crudo: any): (any, Sesion?)
	if typeof(crudo) ~= "table" then
		return nil, nil
	end
	if crudo.Datos == nil and crudo.Sesion == nil then
		-- Formato viejo.
		return crudo, nil
	end
	local sesion = crudo.Sesion
	if typeof(sesion) == "table" and typeof(sesion.Dueno) == "string" and typeof(sesion.Hasta) == "number" then
		return crudo.Datos, { Dueno = sesion.Dueno, Hasta = sesion.Hasta }
	end
	return crudo.Datos, nil
end

-- ¿Puede "dueno" tomar esta sesión ahora?
function ReglasSesion.libre(sesion: Sesion?, dueno: string, ahora: number): boolean
	return sesion == nil or sesion.Dueno == dueno or sesion.Hasta <= ahora
end

-- La función para UpdateAsync al cargar. Devuelve lo que hay que escribir (o nil
-- para no escribir), si se tomó, y los datos que había.
function ReglasSesion.transformarTomar(crudo: any, dueno: string, ahora: number, cfg: Config): (any, boolean, any)
	local datos, sesion = ReglasSesion.separar(crudo)
	if not ReglasSesion.libre(sesion, dueno, ahora) then
		return nil, false, datos
	end
	local nuevo = { Datos = datos, Sesion = { Dueno = dueno, Hasta = ahora + cfg.DuracionSesion } }
	return nuevo, true, datos
end

-- La función para UpdateAsync al guardar. Escribe solo si la sesión es nuestra:
-- no alcanza con que esté libre o vencida, porque si otro servidor la tomó y la
-- soltó, lo guardado es de él y es más nuevo que lo nuestro.
-- "soltar" = guardar por última vez y dejar la sesión libre (al salir o cerrar).
function ReglasSesion.transformarGuardar(crudo: any, dueno: string, datos: any, ahora: number, soltar: boolean, cfg: Config): (any, boolean)
	local _, sesion = ReglasSesion.separar(crudo)
	if sesion == nil or sesion.Dueno ~= dueno then
		return nil, false
	end
	local nueva: Sesion? = if soltar then nil else { Dueno = dueno, Hasta = ahora + cfg.DuracionSesion }
	return { Datos = datos, Sesion = nueva }, true
end

-- Segundos de espera antes del reintento número "intento": cada vez el doble,
-- sin pasar de EsperaMaxima (igual que ReglasTienda.esperaReintento).
local function espera(intento: number, cfg: Config): number
	return math.min(cfg.EsperaInicial * 2 ^ (intento - 1), cfg.EsperaMaxima)
end

-- Llama a almacen.actualizar hasta cfg.Intentos veces mientras Roblox no
-- responda. Devuelve si alguna vez respondió.
local function actualizarConReintentos(almacen: Almacen, clave: string, transformar: (any) -> any, entorno: Entorno, cfg: Config): boolean
	for intento = 1, cfg.Intentos do
		if almacen.actualizar(clave, transformar) then
			return true
		end
		if intento < cfg.Intentos then
			entorno.esperar(espera(intento, cfg))
		end
	end
	return false
end

-- Carga los datos y toma la sesión. Si la tiene otro servidor, espera
-- EsperaSesionOcupada y reintenta, hasta IntentosSesionOcupada veces: lo normal
-- es que el servidor viejo la suelte en uno o dos segundos (al salir el jugador).
-- Devuelve el resultado ("tomada", "ocupada" o "fallo") y los datos que había
-- (solo sirven si es "tomada").
function ReglasSesion.cargar(almacen: Almacen, clave: string, dueno: string, entorno: Entorno, cfg: Config): (Resultado, any)
	for intento = 1, cfg.IntentosSesionOcupada do
		local tomada, datos = false, nil
		-- UpdateAsync puede llamar a la función más de una vez (si otro servidor
		-- escribió en el medio): nos quedamos con lo de la última llamada.
		local respondio = actualizarConReintentos(almacen, clave, function(crudo: any): any
			local nuevo, tomo, viejos = ReglasSesion.transformarTomar(crudo, dueno, entorno.ahora(), cfg)
			tomada, datos = tomo, viejos
			return nuevo
		end, entorno, cfg)
		if not respondio then
			return "fallo", nil
		end
		if tomada then
			return "tomada", datos
		end
		if intento < cfg.IntentosSesionOcupada then
			entorno.esperar(cfg.EsperaSesionOcupada)
		end
	end
	return "ocupada", nil
end

-- Guarda los datos si la sesión sigue siendo nuestra (y la renueva, o la suelta
-- si "soltar"). Devuelve "guardado", "perdida" o "fallo".
function ReglasSesion.guardar(almacen: Almacen, clave: string, dueno: string, datos: any, soltar: boolean, entorno: Entorno, cfg: Config): Resultado
	local escribio = false
	local respondio = actualizarConReintentos(almacen, clave, function(crudo: any): any
		local nuevo, ok = ReglasSesion.transformarGuardar(crudo, dueno, datos, entorno.ahora(), soltar, cfg)
		escribio = ok
		return nuevo
	end, entorno, cfg)
	if not respondio then
		return "fallo"
	end
	return if escribio then "guardado" else "perdida"
end

return ReglasSesion
