--!strict
-- Prueba de ReglasSesion (el bloqueo de sesión del guardado) con un DataStore
-- falso y un reloj falso: así se simulan servidores que se caen, jugadores que
-- cambian de servidor, cierres y fallos de Roblox, sin esperar de verdad.

local Prueba = require("./Prueba")
local ReglasSesion = require("../src/server/ReglasSesion")
local ConfiguracionTienda = require("../.herramientas/pruebas/ConfiguracionTienda")

local prueba = Prueba.nueva("ReglasSesion")
local C = ConfiguracionTienda :: any
local CLAVE = "jugador_1"

-- ── El mundo falso ──────────────────────────────────────────────────────────

-- Reloj compartido por todos los "servidores". esperar() solo lo adelanta.
local reloj = 1000
local entorno: ReglasSesion.Entorno = {
	ahora = function()
		return reloj
	end,
	esperar = function(segundos: number)
		reloj += segundos
	end,
}

-- Copia profunda: lo que se guarda en un DataStore de verdad se copia (viaja
-- como texto), así que nadie puede cambiarlo por fuera.
local function copia(valor: any): any
	if typeof(valor) ~= "table" then
		return valor
	end
	local nueva = {}
	for k, v in valor do
		nueva[k] = copia(v)
	end
	return nueva
end

-- Un DataStore falso. "fallos" = cuántas llamadas seguidas van a fallar.
type AlmacenFalso = ReglasSesion.Almacen & {
	guardado: { [string]: any },
	fallos: number,
	escrituras: number,
}

local function nuevoAlmacen(): AlmacenFalso
	local almacen = {} :: AlmacenFalso
	almacen.guardado = {}
	almacen.fallos = 0
	almacen.escrituras = 0
	almacen.actualizar = function(clave: string, transformar: (any) -> any): boolean
		if almacen.fallos > 0 then
			almacen.fallos -= 1
			return false
		end
		local nuevo = transformar(copia(almacen.guardado[clave]))
		if nuevo ~= nil then
			almacen.guardado[clave] = copia(nuevo)
			almacen.escrituras += 1
		end
		return true
	end
	return almacen
end

local function monedasGuardadas(almacen: AlmacenFalso): number?
	local datos = ReglasSesion.separar(almacen.guardado[CLAVE])
	return if typeof(datos) == "table" then datos.Monedas else nil
end

local function sesionGuardada(almacen: AlmacenFalso): ReglasSesion.Sesion?
	local _, sesion = ReglasSesion.separar(almacen.guardado[CLAVE])
	return sesion
end

-- ── separar: formatos ───────────────────────────────────────────────────────

do
	local datos, sesion = ReglasSesion.separar(nil)
	prueba.igual(datos, nil, "nada guardado: sin datos")
	prueba.igual(sesion, nil, "nada guardado: sin sesión")

	-- El formato viejo (los datos sueltos, de antes del bloqueo) se sigue leyendo.
	local viejos = { Version = 1, Monedas = 70, Skins = { Nieve = true } }
	datos, sesion = ReglasSesion.separar(viejos)
	prueba.igual(datos.Monedas, 70, "formato viejo: se leen las monedas")
	prueba.igual(sesion, nil, "formato viejo: sin sesión")

	-- Una sesión rota no cuenta como sesión.
	datos, sesion = ReglasSesion.separar({ Datos = { Monedas = 3 }, Sesion = { Dueno = 5, Hasta = "x" } })
	prueba.igual(datos.Monedas, 3, "sesión rota: los datos se leen igual")
	prueba.igual(sesion, nil, "sesión rota: se ignora")

	prueba.igual(ReglasSesion.separar("basura"), nil, "basura: sin datos")
end

-- ── Jugador nuevo y jugador del formato viejo ───────────────────────────────

do
	local almacen = nuevoAlmacen()
	local resultado, datos = ReglasSesion.cargar(almacen, CLAVE, "A:1", entorno, C)
	prueba.igual(resultado, "tomada", "jugador nuevo: toma la sesión")
	prueba.igual(datos, nil, "jugador nuevo: sin datos")
	local sesion = sesionGuardada(almacen)
	prueba.comprobar(sesion ~= nil and sesion.Dueno == "A:1", "jugador nuevo: la marca queda guardada")
	prueba.comprobar(sesion ~= nil and sesion.Hasta == reloj + C.DuracionSesion, "la marca vence en DuracionSesion")

	local viejo = nuevoAlmacen()
	viejo.guardado[CLAVE] = { Version = 1, Monedas = 120, Skins = {} }
	resultado, datos = ReglasSesion.cargar(viejo, CLAVE, "A:2", entorno, C)
	prueba.igual(resultado, "tomada", "formato viejo: toma la sesión")
	prueba.igual(datos.Monedas, 120, "formato viejo: conserva las monedas")
	prueba.igual(monedasGuardadas(viejo), 120, "formato viejo: al tomar la sesión no se pierden las monedas")
end

-- ── Uso normal: cargar, autoguardar, salir ──────────────────────────────────

do
	local almacen = nuevoAlmacen()
	ReglasSesion.cargar(almacen, CLAVE, "A:1", entorno, C)
	reloj += 120
	prueba.igual(ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 50 }, false, entorno, C), "guardado", "autoguardado")
	prueba.igual(monedasGuardadas(almacen), 50, "autoguardado: monedas guardadas")
	local sesion = sesionGuardada(almacen)
	prueba.comprobar(sesion ~= nil and sesion.Hasta == reloj + C.DuracionSesion, "el autoguardado renueva la marca")

	-- Al salir: guarda y suelta.
	prueba.igual(ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 90 }, true, entorno, C), "guardado", "guardar al salir")
	prueba.igual(monedasGuardadas(almacen), 90, "al salir: monedas guardadas")
	prueba.igual(sesionGuardada(almacen), nil, "al salir: la sesión queda libre")

	-- Otro servidor la toma enseguida, sin esperar a que venza.
	local antes = reloj
	local resultado, datos = ReglasSesion.cargar(almacen, CLAVE, "B:1", entorno, C)
	prueba.igual(resultado, "tomada", "después de salir, otro servidor entra enseguida")
	prueba.igual(reloj, antes, "sin esperar")
	prueba.igual(datos.Monedas, 90, "y recibe lo último guardado")
end

-- ── Cambiar de servidor muy rápido (lo que el bloqueo evita) ────────────────

do
	local almacen = nuevoAlmacen()
	ReglasSesion.cargar(almacen, CLAVE, "A:1", entorno, C)
	ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 10 }, false, entorno, C)

	-- B intenta cargar mientras A todavía no guardó la última carrera: debe
	-- esperar. Simulamos que A guarda y suelta durante la primera espera de B.
	local esperas = 0
	local entornoB: ReglasSesion.Entorno = {
		ahora = entorno.ahora,
		esperar = function(segundos: number)
			esperas += 1
			reloj += segundos
			if esperas == 1 then
				ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 60 }, true, entorno, C)
			end
		end,
	}
	local resultado, datos = ReglasSesion.cargar(almacen, CLAVE, "B:1", entornoB, C)
	prueba.igual(resultado, "tomada", "B toma la sesión cuando A la suelta")
	prueba.igual(esperas, 1, "B esperó una vez")
	prueba.igual(datos.Monedas, 60, "B ve la última carrera que guardó A (no se pierde)")
end

-- ── Un servidor que se cae sin soltar la sesión ─────────────────────────────

do
	local almacen = nuevoAlmacen()
	ReglasSesion.cargar(almacen, CLAVE, "A:1", entorno, C)
	ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 30 }, false, entorno, C)
	-- A se cae: nunca suelta la sesión.

	-- B intenta enseguida: la sesión no venció; espera todos los intentos y
	-- sigue ocupada (el jugador correrá sin guardar).
	local inicio = reloj
	local escriturasAntes = almacen.escrituras
	local resultado = ReglasSesion.cargar(almacen, CLAVE, "B:1", entorno, C)
	prueba.igual(resultado, "ocupada", "servidor caído: antes de vencer, sigue ocupada")
	prueba.igual(almacen.escrituras, escriturasAntes, "ocupada: no se escribió nada")
	prueba.igual(monedasGuardadas(almacen), 30, "ocupada: los datos quedan intactos")
	prueba.igual(reloj - inicio, (C.IntentosSesionOcupada - 1) * C.EsperaSesionOcupada, "esperó los intentos configurados")
	prueba.comprobar(
		(C.IntentosSesionOcupada - 1) * C.EsperaSesionOcupada < C.DuracionSesion,
		"la espera al entrar es más corta que la sesión (si no, nunca se vería ocupada)"
	)

	-- B, con datos sin cargar, NO puede guardar encima (aunque lo intentara).
	prueba.igual(ReglasSesion.guardar(almacen, CLAVE, "B:1", { Monedas = 0 }, false, entorno, C), "perdida", "sin sesión no se guarda")
	prueba.igual(monedasGuardadas(almacen), 30, "los datos buenos no se pisan con datos vacíos")

	-- Cuando vence, C (otro servidor) la toma.
	reloj += C.DuracionSesion
	local resultadoC, datosC = ReglasSesion.cargar(almacen, CLAVE, "C:1", entorno, C)
	prueba.igual(resultadoC, "tomada", "servidor caído: al vencer, la sesión se libera sola")
	prueba.igual(datosC.Monedas, 30, "y se recupera lo último que guardó el servidor caído")

	-- Si A "revive" (estaba colgado, no caído) y quiere guardar, no puede.
	prueba.igual(ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 999 }, true, entorno, C), "perdida", "el servidor viejo ya no guarda")
	prueba.igual(monedasGuardadas(almacen), 30, "los datos de C quedan intactos")
	local sesion = sesionGuardada(almacen)
	prueba.comprobar(sesion ~= nil and sesion.Dueno == "C:1", "la sesión sigue siendo de C")
end

-- ── La renovación evita que venza mientras se juega ─────────────────────────

do
	local almacen = nuevoAlmacen()
	ReglasSesion.cargar(almacen, CLAVE, "A:1", entorno, C)
	-- Una hora de juego, con autoguardado.
	for _ = 1, math.ceil(3600 / C.AutoguardadoCada) do
		reloj += C.AutoguardadoCada
		prueba.igual(ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 1 }, false, entorno, C), "guardado", "autoguardado en una sesión larga")
	end
	prueba.igual(ReglasSesion.cargar(almacen, CLAVE, "B:1", entorno, C), "ocupada", "una sesión renovada no vence")
end

-- ── Cerrar el servidor con varios jugadores ─────────────────────────────────

do
	local almacen = nuevoAlmacen()
	for i = 1, 8 do
		ReglasSesion.cargar(almacen, "jugador_" .. i, "A:" .. i, entorno, C)
	end
	-- BindToClose: guarda y suelta a todos.
	for i = 1, 8 do
		prueba.igual(
			ReglasSesion.guardar(almacen, "jugador_" .. i, "A:" .. i, { Monedas = i }, true, entorno, C),
			"guardado",
			"al cerrar se guarda cada jugador"
		)
	end
	for i = 1, 8 do
		local datos, sesion = ReglasSesion.separar(almacen.guardado["jugador_" .. i])
		prueba.igual(datos.Monedas, i, "al cerrar: monedas de cada jugador")
		prueba.igual(sesion, nil, "al cerrar: cada sesión queda libre")
	end
end

-- ── Salir y volver a entrar al MISMO servidor ───────────────────────────────

do
	-- La ficha cambia en cada carga ("A:1" y luego "A:2"): si la carga nueva
	-- llega antes de que termine el guardado de salida, espera, y el guardado
	-- viejo no le borra la sesión a la nueva.
	local almacen = nuevoAlmacen()
	ReglasSesion.cargar(almacen, CLAVE, "A:1", entorno, C)
	prueba.igual(ReglasSesion.cargar(almacen, CLAVE, "A:2", entorno, C), "ocupada", "la carga nueva espera a la vieja")
	ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 5 }, true, entorno, C)
	prueba.igual(ReglasSesion.cargar(almacen, CLAVE, "A:2", entorno, C), "tomada", "después la toma")
	prueba.igual(ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 0 }, true, entorno, C), "perdida", "un guardado viejo repetido no pisa nada")
	local sesion = sesionGuardada(almacen)
	prueba.comprobar(sesion ~= nil and sesion.Dueno == "A:2", "ni suelta la sesión nueva")
end

-- ── Roblox no responde ──────────────────────────────────────────────────────

do
	-- Falla menos veces que los intentos: se recupera.
	local almacen = nuevoAlmacen()
	almacen.fallos = C.Intentos - 1
	prueba.igual(ReglasSesion.cargar(almacen, CLAVE, "A:1", entorno, C), "tomada", "fallos pasajeros: se reintenta y carga")

	almacen.fallos = C.Intentos - 1
	prueba.igual(ReglasSesion.guardar(almacen, CLAVE, "A:1", { Monedas = 7 }, false, entorno, C), "guardado", "fallos pasajeros: se reintenta y guarda")
	prueba.igual(monedasGuardadas(almacen), 7, "y queda guardado")

	-- Falla siempre: "fallo", y no se escribe nada.
	local roto = nuevoAlmacen()
	roto.guardado[CLAVE] = { Datos = { Monedas = 400 }, Sesion = nil }
	roto.fallos = 1000
	prueba.igual(ReglasSesion.cargar(roto, CLAVE, "A:1", entorno, C), "fallo", "Roblox caído: la carga falla")
	prueba.igual(ReglasSesion.guardar(roto, CLAVE, "A:1", { Monedas = 0 }, true, entorno, C), "fallo", "Roblox caído: el guardado falla")
	roto.fallos = 0
	prueba.igual(monedasGuardadas(roto), 400, "Roblox caído: los datos buenos quedan intactos")
	-- Y cuando Roblox vuelve, el servidor que no pudo cargar sigue sin poder
	-- guardar: nunca tomó la sesión.
	prueba.igual(ReglasSesion.guardar(roto, CLAVE, "A:1", { Monedas = 0 }, false, entorno, C), "perdida", "sin carga, tampoco se guarda después")
	prueba.igual(monedasGuardadas(roto), 400, "los datos buenos siguen intactos")
end

-- ── UpdateAsync puede llamar a la función dos veces ─────────────────────────

do
	-- Roblox repite la función si otro servidor escribió en el medio. La segunda
	-- vez ve lo nuevo, y el resultado tiene que salir de esa segunda vez.
	local guardado: any = { Datos = { Monedas = 1 }, Sesion = { Dueno = "X:1", Hasta = reloj + 100 } }
	local almacen: ReglasSesion.Almacen = {
		actualizar = function(_clave: string, transformar: (any) -> any): boolean
			transformar(copia(guardado)) -- primera vez: ocupada por X
			guardado = { Datos = { Monedas = 2 }, Sesion = nil } -- X suelta en el medio
			local nuevo = transformar(copia(guardado))
			if nuevo ~= nil then
				guardado = copia(nuevo)
			end
			return true
		end,
	}
	local resultado, datos = ReglasSesion.cargar(almacen, CLAVE, "A:1", entorno, C)
	prueba.igual(resultado, "tomada", "vale lo de la última llamada")
	prueba.igual(datos.Monedas, 2, "con los datos de la última llamada")
end

prueba.terminar()
