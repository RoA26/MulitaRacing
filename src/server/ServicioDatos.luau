--!strict
-- ServicioDatos
-- Las monedas y las skins de cada jugador, guardadas con DataStore.
--   - Cargar: al entrar, con reintentos, tomando el "bloqueo de sesión"
--     (ReglasSesion): mientras este servidor tenga los datos, ningún otro los
--     escribe. Lo que vino se limpia con ReglasTienda.normalizar: nunca se
--     confía en lo guardado.
--   - Si la carga falla (Roblox no responde, o la sesión sigue en otro servidor),
--     el jugador juega igual, pero sus datos NO se guardan nunca en esa sesión:
--     guardar datos vacíos borraría los buenos.
--   - Guardar: cada AutoguardadoCada segundos (renueva la sesión aunque no haya
--     cambios), y al salir y al cerrar el servidor (guarda y suelta la sesión).
--   - Comprar y equipar: remotos validados con ReglasTienda.
--   - Misiones diarias y récords por pista (ReglasProgreso): se anotan con lo
--     que avisa el servidor (EventosProgreso, Partida) y se guardan con lo demás.
-- Todo se decide aquí: el cliente solo pide y muestra. Las monedas, las skins,
-- la equipada, las misiones y los récords se publican como atributos del
-- jugador para su pantalla.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionAyudas = require(ReplicatedStorage.Compartido.ConfiguracionAyudas)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConfiguracionProgreso = require(ReplicatedStorage.Compartido.ConfiguracionProgreso)
local ConfiguracionTienda = require(ReplicatedStorage.Compartido.ConfiguracionTienda)
local EleccionMulitas = require(script.Parent.EleccionMulitas)
local EventosProgreso = require(script.Parent.EventosProgreso)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Pilotos = require(script.Parent.Pilotos)
local ReglasProgreso = require(script.Parent.ReglasProgreso)
local ReglasSesion = require(script.Parent.ReglasSesion)
local ReglasTienda = require(script.Parent.ReglasTienda)
local ServicioTiempos = require(script.Parent.ServicioTiempos)

type Piloto = Pilotos.Piloto
type Datos = ReglasTienda.Datos

local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local ComprarSkin = Remotos:WaitForChild("ComprarSkin") :: RemoteEvent
local EquiparSkin = Remotos:WaitForChild("EquiparSkin") :: RemoteEvent
local ResultadoTienda = Remotos:WaitForChild("ResultadoTienda") :: RemoteEvent
local AvisoProgreso = Remotos:WaitForChild("AvisoProgreso") :: RemoteEvent
local MarcarAyuda = Remotos:WaitForChild("MarcarAyuda") :: RemoteEvent
local ElegirManejo = Remotos:WaitForChild("ElegirManejo") :: RemoteEvent
local ElegirVelocimetro = Remotos:WaitForChild("ElegirVelocimetro") :: RemoteEvent

local ServicioDatos = {}

type Registro = {
	datos: Datos,
	-- true si la carga salió bien y la sesión es nuestra: solo entonces se puede
	-- guardar. Pasa a false si se pierde la sesión.
	cargado: boolean,
	-- La ficha de esta carga (ver ReglasSesion).
	ficha: string,
	-- Ya se guardó por última vez y se soltó la sesión (al salir o cerrar).
	soltado: boolean,
	-- Hubo cambios desde el último guardado.
	sucio: boolean,
	-- Hay un guardado en curso (para no guardar dos veces a la vez).
	guardando: boolean,
}

local registros: { [Player]: Registro } = {}
-- Monedas ganadas mientras los datos todavía se cargaban: se suman al terminar
-- la carga (F5 de la auditoría final: antes se perdían).
local monedasEnEspera: { [Player]: number } = {}
local Config = ConfiguracionTienda :: any
local Progreso = ConfiguracionProgreso :: any

-- Los nombres de las pistas (para limpiar los récords guardados).
local nombresPistas: { string } = {}
for _, pista in ConfiguracionPista.Pistas do
	table.insert(nombresPistas, pista.Nombre)
end

local function hoy(): number
	return ReglasProgreso.dia(os.time(), Progreso)
end

-- El almacén. GetDataStore puede fallar (por ejemplo, en Studio sin permiso para
-- usar los servicios de Roblox): entonces queda nil y nada se guarda.
local almacen: DataStore? = nil
do
	local ok, resultado = pcall(function()
		return DataStoreService:GetDataStore(ConfiguracionTienda.NombreAlmacen)
	end)
	if ok then
		almacen = resultado
	else
		warn("ServicioDatos: no hay DataStore (" .. tostring(resultado) .. "). Las monedas no se guardarán.")
	end
end

local function clave(jugador: Player): string
	return "jugador_" .. jugador.UserId
end

-- El almacén como lo piden las ReglasSesion: UpdateAsync dentro de un pcall
-- (da error si Roblox no responde; eso cuenta como "reintentar").
local function almacenSesion(tienda: DataStore): ReglasSesion.Almacen
	return {
		actualizar = function(nombre: string, transformar: (any) -> any): boolean
			-- El UserId del dueño (la clave es "jugador_<UserId>"). Se le pasa a
			-- Roblox con cada escritura: así, si el jugador pide que borren sus
			-- datos (derecho al olvido, RTBF), Roblox sabe que son suyos.
			-- Ojo con los jugadores de prueba de Studio: tienen ids negativos
			-- ("jugador_-2"). Antes se leía "2" y los datos quedaban a nombre de
			-- la cuenta 2 de Roblox. Ahora se lee el signo, y un id de 0 o menos
			-- no se anota (no es una persona real).
			local userId = tonumber(string.match(nombre, "(-?%d+)$"))
			if userId ~= nil and userId <= 0 then
				userId = nil
			end
			local ok, problema = pcall(function()
				-- Si transformar devuelve nil, UpdateAsync no escribe nada.
				tienda:UpdateAsync(nombre, function(viejo: any): (any, { number }?)
					local nuevo = transformar(viejo)
					if nuevo == nil then
						return nil
					end
					return nuevo, if userId ~= nil then { userId } else nil
				end)
			end)
			if not ok then
				warn("ServicioDatos: Roblox no respondió (" .. tostring(problema) .. "); se reintenta.")
			end
			return ok
		end,
	}
end

-- os.time es la hora del mundo (igual en todos los servidores): por eso sirve
-- para las marcas de sesión. os.clock solo vale dentro de un servidor.
local entorno: ReglasSesion.Entorno = {
	ahora = os.time,
	esperar = function(segundos: number)
		task.wait(segundos)
	end,
}

-- Publica en el jugador lo que necesita su pantalla.
local function publicar(jugador: Player, registro: Registro)
	local datos = registro.datos
	jugador:SetAttribute("Monedas", datos.Monedas)
	jugador:SetAttribute("SkinEquipada", datos.SkinEquipada)
	local compradas: { string } = {}
	for _, id in ConfiguracionTienda.Orden do
		if datos.Skins[id] then
			table.insert(compradas, id)
		end
	end
	-- Una lista en un atributo: los atributos no guardan tablas, así que va como
	-- texto separado por comas ("Nieve,Menta").
	jugador:SetAttribute("Skins", table.concat(compradas, ","))
	jugador:SetAttribute("DatosGuardables", registro.cargado)
	-- Misiones y récords como texto JSON (los atributos no guardan tablas):
	-- la pantalla lo vuelve a convertir en tabla con JSONDecode.
	local dia = hoy()
	local misiones = datos.Misiones or ReglasProgreso.nuevasMisiones(dia)
	jugador:SetAttribute("Misiones", HttpService:JSONEncode(ReglasProgreso.resumen(misiones, dia, Progreso)))
	jugador:SetAttribute("Records", HttpService:JSONEncode(datos.Records or {}))
	-- Las ayudas que ya vio, como texto separado por comas ("Globo,Practica").
	local vistas: { string } = {}
	for _, clave in ConfiguracionAyudas.Claves do
		if datos.Ayudas ~= nil and datos.Ayudas[clave] then
			table.insert(vistas, clave)
		end
	end
	jugador:SetAttribute("Ayudas", table.concat(vistas, ","))
	-- La opción "Manejo" (la pantalla la lee en PreferenciasManejo).
	jugador:SetAttribute("Manejo", datos.Manejo or "WASD")
	-- La opción "Velocímetro" (la pantalla la lee en PreferenciasVelocimetro).
	jugador:SetAttribute("Velocimetro", datos.Velocimetro or "Herradura")
end

-- Cambia los datos del jugador (ya validados) y los marca para guardar.
local function cambiar(jugador: Player, registro: Registro, nuevos: Datos)
	registro.datos = nuevos
	registro.sucio = true
	publicar(jugador, registro)
end

-- ── Cargar y guardar ────────────────────────────────────────────────────────

local function cargar(jugador: Player)
	local tienda = almacen
	-- GenerateGUID da un texto único: la ficha de esta carga.
	local ficha = HttpService:GenerateGUID(false)
	local resultado: ReglasSesion.Resultado = "fallo"
	local crudo: any = nil
	if tienda ~= nil then
		resultado, crudo = ReglasSesion.cargar(almacenSesion(tienda), clave(jugador), ficha, entorno, Config)
	end
	local bien = resultado == "tomada"

	-- Si se fue mientras cargábamos: si llegamos a tomar la sesión, la soltamos
	-- (devolviendo lo mismo que había), para que su próximo servidor no tenga
	-- que esperar a que venza.
	if jugador.Parent ~= Players then
		monedasEnEspera[jugador] = nil
		if bien and tienda ~= nil then
			ReglasSesion.guardar(almacenSesion(tienda), clave(jugador), ficha, crudo, true, entorno, Config)
		end
		return
	end
	if resultado == "ocupada" then
		warn(string.format("ServicioDatos: los datos de %s siguen en uso en otro servidor; esta vez no se guardarán.", jugador.Name))
	elseif not bien then
		warn(string.format("ServicioDatos: no se pudieron cargar los datos de %s; esta vez no se guardarán.", jugador.Name))
	end
	local datos = ReglasTienda.normalizar(if bien then crudo else nil, Config)
	-- Lo guardado de misiones y récords, limpio (nunca se confía a ciegas).
	local guardado = if bien and typeof(crudo) == "table" then crudo else {}
	datos.Records = ReglasProgreso.normalizarRecords(guardado.Records, nombresPistas, Progreso)
	datos.Misiones = ReglasProgreso.normalizarMisiones(guardado.Misiones, hoy(), Progreso)
	datos.Ayudas = ReglasTienda.normalizarAyudas(guardado.Ayudas, ConfiguracionAyudas.Claves)
	datos.Manejo = ReglasTienda.normalizarManejo(guardado.Manejo)
	datos.Velocimetro = ReglasTienda.normalizarVelocimetro(guardado.Velocimetro)
	local registro: Registro = {
		datos = datos,
		cargado = bien,
		ficha = ficha,
		soltado = false,
		sucio = false,
		guardando = false,
	}
	registros[jugador] = registro
	-- Lo ganado mientras cargábamos.
	local enEspera = monedasEnEspera[jugador]
	monedasEnEspera[jugador] = nil
	if enEspera ~= nil and enEspera > 0 then
		registro.datos = ReglasTienda.sumar(registro.datos, enEspera, Config)
		registro.sucio = true
	end
	publicar(jugador, registro)
	-- Si ya tiene mulita, que se ponga su skin.
	local piloto = Pilotos.deJugador(jugador)
	if piloto ~= nil then
		EleccionMulitas.revestir(piloto)
	end
end

-- Guarda los datos. "soltar" = última vez (al salir o al cerrar): además suelta
-- la sesión. "renovar" = guardar aunque no haya cambios, para renovar la marca
-- de sesión (el autoguardado).
local function guardar(jugador: Player, registro: Registro, soltar: boolean, renovar: boolean)
	local tienda = almacen
	if tienda == nil or not registro.cargado then
		return
	end
	-- Si ya hay un guardado en curso, esperamos a que termine (y después
	-- guardamos de nuevo si quedó algo sin guardar).
	while registro.guardando do
		task.wait()
	end
	-- Ya se soltó (por ejemplo, PlayerRemoving y BindToClose a la vez): la sesión
	-- ya no es nuestra y no hay nada más que hacer.
	if registro.soltado or not registro.cargado then
		return
	end
	if not registro.sucio and not soltar and not renovar then
		return
	end
	registro.guardando = true
	registro.sucio = false
	local resultado = ReglasSesion.guardar(almacenSesion(tienda), clave(jugador), registro.ficha, registro.datos, soltar, entorno, Config)
	registro.guardando = false
	if resultado == "guardado" then
		registro.soltado = soltar
	elseif resultado == "perdida" then
		-- Otro servidor tiene la sesión (la nuestra venció): sus datos son más
		-- nuevos. Dejamos de guardar para no pisarlos.
		registro.cargado = false
		if jugador.Parent == Players then
			publicar(jugador, registro)
		end
		warn(string.format("ServicioDatos: la sesión de %s pasó a otro servidor; ya no se guarda aquí.", jugador.Name))
	else
		-- Queda marcado para el próximo intento (autoguardado o al salir).
		registro.sucio = true
		warn(string.format("ServicioDatos: no se pudieron guardar los datos de %s.", jugador.Name))
	end
end

-- ── Lo que usan los demás módulos ───────────────────────────────────────────

-- Suma monedas (premio de carrera). Si los datos todavía se están cargando,
-- quedan en espera y se suman al terminar la carga.
function ServicioDatos.sumarMonedas(jugador: Player, monedas: number)
	if monedas <= 0 then
		return
	end
	local registro = registros[jugador]
	if registro ~= nil then
		cambiar(jugador, registro, ReglasTienda.sumar(registro.datos, monedas, Config))
	elseif jugador.Parent == Players then
		monedasEnEspera[jugador] = (monedasEnEspera[jugador] or 0) + monedas
	end
end

-- Marca una ayuda como vista (la práctica, o la ayuda de un poder o duelo).
-- La pide el cliente al mostrarla, o ServicioPractica: solo valen las claves
-- de ConfiguracionAyudas, y no da nada más que no volver a mostrarla.
function ServicioDatos.marcarAyuda(jugador: Player, clave: any)
	local registro = registros[jugador]
	if registro == nil then
		return
	end
	local nuevos = ReglasTienda.marcarAyuda(registro.datos, clave, ConfiguracionAyudas.Claves)
	if nuevos ~= nil then
		cambiar(jugador, registro, nuevos)
	end
end

-- Guarda la opción "Manejo" que eligió en Opciones (solo "WASD" o
-- "Flechas"; lo demás se ignora).
function ServicioDatos.elegirManejo(jugador: Player, opcion: any)
	local registro = registros[jugador]
	if registro == nil then
		return
	end
	local nuevos = ReglasTienda.elegirManejo(registro.datos, opcion)
	if nuevos ~= nil then
		cambiar(jugador, registro, nuevos)
	end
end

-- Guarda la opción "Velocímetro" que eligió en Opciones (solo "Herradura"
-- o "Tajada"; lo demás se ignora).
function ServicioDatos.elegirVelocimetro(jugador: Player, opcion: any)
	local registro = registros[jugador]
	if registro == nil then
		return
	end
	local nuevos = ReglasTienda.elegirVelocimetro(registro.datos, opcion)
	if nuevos ~= nil then
		cambiar(jugador, registro, nuevos)
	end
end

-- Regala una skin (el premio de la copa; lo decide el servidor). Si los datos
-- del jugador todavía no cargaron, no se puede: se avisa en la consola (pasa
-- solo si DataStore falló todo el rato; el jugador ganó la copa jugando unos
-- 8 minutos, así que sus datos casi seguro ya están).
function ServicioDatos.regalarSkin(jugador: Player, id: string)
	local registro = registros[jugador]
	if registro == nil then
		warn(string.format("%s ganó la skin %s, pero sus datos no cargaron: no se le pudo dar.", jugador.Name, id))
		return
	end
	local nuevos = ReglasTienda.regalar(registro.datos, id, Config)
	if nuevos ~= nil then
		cambiar(jugador, registro, nuevos)
	end
end

-- Un tiempo de carrera terminada (medido por el servidor). Si es récord
-- personal, se guarda, se avisa al jugador y va a la tabla de mejores tiempos.
function ServicioDatos.registrarTiempo(jugador: Player, pista: string, tiempo: number)
	local registro = registros[jugador]
	if registro == nil then
		return
	end
	local records, mejoro = ReglasProgreso.registrarTiempo(registro.datos.Records or {}, pista, tiempo, Progreso)
	if not mejoro then
		return
	end
	local nuevos = ReglasTienda.sumar(registro.datos, 0, Config)
	nuevos.Records = records
	cambiar(jugador, registro, nuevos)
	AvisoProgreso:FireClient(jugador, "Record", pista, tiempo)
	-- A la tabla solo si los datos son de verdad suyos (si la carga falló, su
	-- récord "nuevo" podría ser peor que el guardado; la tabla igual se queda
	-- con el mejor, pero así no gastamos escrituras).
	if registro.cargado then
		ServicioTiempos.enviar(jugador, pista, tiempo)
	end
end

-- Algo que cuenta para las misiones (lo avisa EventosProgreso).
local function alProgreso(jugador: Player, tipo: string, cantidad: number, pista: string?)
	local registro = registros[jugador]
	if registro == nil then
		return
	end
	local dia = hoy()
	local misiones, premio, cumplidas = ReglasProgreso.avanzar(
		registro.datos.Misiones or ReglasProgreso.nuevasMisiones(dia),
		dia,
		tipo,
		cantidad,
		pista,
		Progreso
	)
	local nuevos = ReglasTienda.sumar(registro.datos, premio, Config)
	nuevos.Misiones = misiones
	cambiar(jugador, registro, nuevos)
	for _, mision in cumplidas do
		AvisoProgreso:FireClient(jugador, "Mision", mision.Texto, mision.Premio)
	end
end

-- La skin puesta (sus colores y las partes de la carreta que cambia), o nil.
local function skinDe(piloto: Piloto): EleccionMulitas.Aspecto?
	local jugador = piloto.jugador
	local registro = if jugador ~= nil then registros[jugador] else nil
	local id = if registro ~= nil then registro.datos.SkinEquipada else nil
	local skin = if id ~= nil then ConfiguracionTienda.Skins[id] else nil
	if skin == nil then
		return nil
	end
	return { Colores = skin.Colores, Partes = skin.Partes }
end

-- ── Remotos de la tienda ────────────────────────────────────────────────────

local function responder(jugador: Player, mensaje: string)
	ResultadoTienda:FireClient(jugador, mensaje)
end

local function alComprar(jugador: Player, id: any)
	local registro = registros[jugador]
	if registro == nil then
		responder(jugador, "Cargando tus datos…")
		return
	end
	if typeof(id) ~= "string" then
		return
	end
	local nuevos, motivo = ReglasTienda.comprar(registro.datos, id, Config)
	if nuevos == nil then
		responder(jugador, motivo or "No se pudo comprar")
		return
	end
	cambiar(jugador, registro, nuevos)
	responder(jugador, "¡Compraste " .. ConfiguracionTienda.Skins[id].Nombre .. "!")
end

local function alEquipar(jugador: Player, id: any)
	local registro = registros[jugador]
	if registro == nil then
		responder(jugador, "Cargando tus datos…")
		return
	end
	-- Texto vacío = sacarse la skin.
	if typeof(id) ~= "string" then
		return
	end
	local nuevos, motivo = ReglasTienda.equipar(registro.datos, if id == "" then nil else id)
	if nuevos == nil then
		responder(jugador, motivo or "No se pudo equipar")
		return
	end
	cambiar(jugador, registro, nuevos)
	local piloto = Pilotos.deJugador(jugador)
	if piloto ~= nil then
		EleccionMulitas.revestir(piloto)
	end
end

-- Arranca. Se llama una sola vez, desde Principal (antes de Pilotos.iniciar).
function ServicioDatos.iniciar()
	EleccionMulitas.definirSkin(skinDe)
	EventosProgreso.escuchar(alProgreso)

	Players.PlayerAdded:Connect(function(jugador: Player)
		cargar(jugador)
	end)
	for _, jugador in Players:GetPlayers() do
		task.spawn(cargar, jugador)
	end
	Players.PlayerRemoving:Connect(function(jugador: Player)
		local registro = registros[jugador]
		if registro ~= nil then
			guardar(jugador, registro, true, false)
			registros[jugador] = nil
		end
	end)

	-- Al cerrar el servidor, Roblox da unos segundos para guardar a todos.
	game:BindToClose(function()
		local pendientes = 0
		for jugador, registro in registros do
			pendientes += 1
			task.spawn(function()
				guardar(jugador, registro, true, false)
				pendientes -= 1
			end)
		end
		while pendientes > 0 do
			task.wait()
		end
	end)

	-- Autoguardado por las dudas (un servidor que se cae no avisa).
	task.spawn(function()
		while true do
			task.wait(ConfiguracionTienda.AutoguardadoCada)
			-- renovar = true: aunque no haya cambios, para que la sesión no venza.
			for jugador, registro in registros do
				task.spawn(guardar, jugador, registro, false, true)
				-- Por si cambió el día: que vea las misiones nuevas.
				publicar(jugador, registro)
			end
		end
	end)

	LimiteMensajes.conectar(ComprarSkin, alComprar)
	LimiteMensajes.conectar(EquiparSkin, alEquipar)
	LimiteMensajes.conectar(MarcarAyuda, ServicioDatos.marcarAyuda)
	LimiteMensajes.conectar(ElegirManejo, ServicioDatos.elegirManejo)
	LimiteMensajes.conectar(ElegirVelocimetro, ServicioDatos.elegirVelocimetro)
end

return ServicioDatos
