--!strict
-- ServicioDatos
-- Las monedas y las skins de cada jugador, guardadas con DataStore.
--   - Cargar: al entrar, con reintentos (ReglasTienda.conReintentos). Lo que vino
--     se limpia con ReglasTienda.normalizar: nunca se confía en lo guardado.
--   - Si la carga falla del todo, el jugador juega igual, pero sus datos NO se
--     guardan nunca en esa sesión: guardar datos vacíos borraría los buenos.
--   - Guardar: al salir, al cerrar el servidor y cada AutoguardadoCada segundos,
--     solo si hubo cambios. También con reintentos.
--   - Comprar y equipar: remotos validados con ReglasTienda.
-- Todo se decide aquí: el cliente solo pide y muestra. Las monedas, las skins y
-- la equipada se publican como atributos del jugador para su pantalla.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionTienda = require(ReplicatedStorage.Compartido.ConfiguracionTienda)
local EleccionMulitas = require(script.Parent.EleccionMulitas)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Pilotos = require(script.Parent.Pilotos)
local ReglasTienda = require(script.Parent.ReglasTienda)

type Piloto = Pilotos.Piloto
type Datos = ReglasTienda.Datos

local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local ComprarSkin = Remotos:WaitForChild("ComprarSkin") :: RemoteEvent
local EquiparSkin = Remotos:WaitForChild("EquiparSkin") :: RemoteEvent
local ResultadoTienda = Remotos:WaitForChild("ResultadoTienda") :: RemoteEvent

local ServicioDatos = {}

type Registro = {
	datos: Datos,
	-- true si la carga salió bien: solo entonces se puede guardar.
	cargado: boolean,
	-- Hubo cambios desde el último guardado.
	sucio: boolean,
	-- Hay un guardado en curso (para no guardar dos veces a la vez).
	guardando: boolean,
}

local registros: { [Player]: Registro } = {}
local Config = ConfiguracionTienda :: any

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
	local bien, crudo = false, nil
	if tienda ~= nil then
		bien, crudo = ReglasTienda.conReintentos(function()
			-- pcall: GetAsync da error si Roblox no responde; lo tomamos como
			-- "salió mal" y se reintenta.
			local ok, valor = pcall(function()
				return tienda:GetAsync(clave(jugador))
			end)
			return ok, valor
		end, ConfiguracionTienda.Intentos, task.wait, Config)
	end
	-- Si se fue mientras cargábamos, no hay nada que hacer.
	if jugador.Parent ~= Players then
		return
	end
	if not bien then
		warn(string.format("ServicioDatos: no se pudieron cargar los datos de %s; esta vez no se guardarán.", jugador.Name))
	end
	local registro: Registro = {
		datos = ReglasTienda.normalizar(crudo, Config),
		cargado = bien,
		sucio = false,
		guardando = false,
	}
	registros[jugador] = registro
	publicar(jugador, registro)
	-- Si ya tiene mulita, que se ponga su skin.
	local piloto = Pilotos.deJugador(jugador)
	if piloto ~= nil then
		EleccionMulitas.revestir(piloto)
	end
end

local function guardar(jugador: Player, registro: Registro)
	local tienda = almacen
	if tienda == nil or not registro.cargado then
		return
	end
	-- Si ya hay un guardado en curso, esperamos a que termine (y después
	-- guardamos de nuevo si quedó algo sin guardar).
	while registro.guardando do
		task.wait()
	end
	if not registro.sucio then
		return
	end
	registro.guardando = true
	registro.sucio = false
	local datos = registro.datos
	local bien = ReglasTienda.conReintentos(function()
		local ok = pcall(function()
			-- UpdateAsync es más seguro que SetAsync: Roblox lo ordena con otros
			-- guardados de la misma clave.
			tienda:UpdateAsync(clave(jugador), function()
				return datos
			end)
		end)
		return ok, nil
	end, ConfiguracionTienda.Intentos, task.wait, Config)
	registro.guardando = false
	if not bien then
		-- Queda marcado para el próximo intento (autoguardado o al salir).
		registro.sucio = true
		warn(string.format("ServicioDatos: no se pudieron guardar los datos de %s.", jugador.Name))
	end
end

-- ── Lo que usan los demás módulos ───────────────────────────────────────────

-- Suma monedas (premio de carrera). Sin datos cargados todavía, no hace nada.
function ServicioDatos.sumarMonedas(jugador: Player, monedas: number)
	local registro = registros[jugador]
	if registro ~= nil and monedas > 0 then
		cambiar(jugador, registro, ReglasTienda.sumar(registro.datos, monedas, Config))
	end
end

-- Colores de la skin puesta, o nil (los de la mulita).
local function coloresDe(piloto: Piloto)
	local jugador = piloto.jugador
	local registro = if jugador ~= nil then registros[jugador] else nil
	local id = if registro ~= nil then registro.datos.SkinEquipada else nil
	local skin = if id ~= nil then ConfiguracionTienda.Skins[id] else nil
	return if skin ~= nil then skin.Colores else nil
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
	EleccionMulitas.definirColores(coloresDe)

	Players.PlayerAdded:Connect(function(jugador: Player)
		cargar(jugador)
	end)
	for _, jugador in Players:GetPlayers() do
		task.spawn(cargar, jugador)
	end
	Players.PlayerRemoving:Connect(function(jugador: Player)
		local registro = registros[jugador]
		if registro ~= nil then
			guardar(jugador, registro)
			registros[jugador] = nil
		end
	end)

	-- Al cerrar el servidor, Roblox da unos segundos para guardar a todos.
	game:BindToClose(function()
		local pendientes = 0
		for jugador, registro in registros do
			pendientes += 1
			task.spawn(function()
				guardar(jugador, registro)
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
			for jugador, registro in registros do
				task.spawn(guardar, jugador, registro)
			end
		end
	end)

	LimiteMensajes.conectar(ComprarSkin, alComprar)
	LimiteMensajes.conectar(EquiparSkin, alEquipar)
end

return ServicioDatos
