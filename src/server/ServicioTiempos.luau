--!strict
-- ServicioTiempos
-- La tabla de mejores tiempos de cada pista, guardada en Roblox con un
-- OrderedDataStore (un almacén que Roblox mantiene ordenado por número).
--   - Clave: el UserId del jugador (un solo tiempo por jugador: su mejor).
--   - Valor: el tiempo en milésimas (los almacenes ordenados solo guardan
--     enteros). Menos es mejor.
--   - Escribir: solo lo hace ServicioDatos cuando un jugador bate su récord,
--     con el tiempo que midió el servidor. UpdateAsync se queda con el mejor
--     de los dos (el guardado y el nuevo), así un tiempo peor nunca pisa uno
--     mejor, aunque venga de otro servidor.
--   - Leer: cada RefrescoTabla segundos, los TamanoTabla mejores de cada pista,
--     con sus nombres. Se publican en EstadoPartida (atributo MejoresTiempos,
--     como texto JSON) para que todas las pantallas los vean.
-- Si Roblox no responde (o en Studio sin permiso), la tabla queda vacía y la
-- carrera sigue igual.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConfiguracionProgreso = require(ReplicatedStorage.Compartido.ConfiguracionProgreso)
local ReglasProgreso = require(script.Parent.ReglasProgreso)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Progreso = ConfiguracionProgreso :: any

local ServicioTiempos = {}

-- Un almacén por pista (nil si no se pudo abrir).
local almacenes: { [string]: OrderedDataStore? } = {}
for numero, pista in ConfiguracionPista.Pistas do
	local ok, resultado = pcall(function()
		return DataStoreService:GetOrderedDataStore(ConfiguracionProgreso.NombreTabla .. "_" .. numero)
	end)
	if ok then
		almacenes[pista.Nombre] = resultado
	end
end

-- Nombres ya buscados (UserId → nombre), para no preguntarle a Roblox cada vez.
local nombres: { [number]: string } = {}
local function nombreDe(userId: number): string
	local conocido = nombres[userId]
	if conocido ~= nil then
		return conocido
	end
	-- Si está en este servidor, su nombre visible; si no, se le pregunta a Roblox.
	local jugador = Players:GetPlayerByUserId(userId)
	local nombre = if jugador ~= nil then jugador.DisplayName else nil
	if nombre == nil then
		local ok, resultado = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		nombre = if ok and typeof(resultado) == "string" then resultado else "Jugador"
	end
	nombres[userId] = nombre
	return nombre
end

-- La última tabla leída de cada pista: { {Nombre, Tiempo} }.
type Fila = { Nombre: string, Tiempo: number }
local tablas: { [string]: { Fila } } = {}

local function publicar()
	EstadoPartida:SetAttribute("MejoresTiempos", HttpService:JSONEncode(tablas))
end

-- Lee los mejores de una pista. Devuelve si se pudo.
local function leer(pista: string): boolean
	local almacen = almacenes[pista]
	if almacen == nil then
		return false
	end
	local ok, pagina = pcall(function()
		-- true = de menor a mayor (el menor tiempo primero).
		return almacen:GetSortedAsync(true, ConfiguracionProgreso.TamanoTabla)
	end)
	if not ok then
		return false
	end
	local filas: { Fila } = {}
	local okPagina, lista = pcall(function()
		return pagina:GetCurrentPage()
	end)
	if not okPagina then
		return false
	end
	for _, entrada in lista do
		local userId = tonumber(entrada.key)
		local milesimas = entrada.value
		-- Se revisa lo leído: si alguien hubiera escrito algo raro en el
		-- almacén, no se muestra.
		-- Un id de 0 o menos es un jugador de prueba de Studio (ver enviar).
		if userId ~= nil and userId > 0 and typeof(milesimas) == "number" and ReglasProgreso.tiempoValido(milesimas / 1000, Progreso) then
			table.insert(filas, { Nombre = nombreDe(userId), Tiempo = milesimas / 1000 })
		end
	end
	tablas[pista] = filas
	return true
end

local function leerTodas()
	for _, pista in ConfiguracionPista.Pistas do
		leer(pista.Nombre)
	end
	publicar()
end

-- Un récord personal nuevo (ServicioDatos ya comprobó que es válido y mejor que
-- el suyo). Se escribe aparte (task.spawn) para no frenar el fin de carrera.
function ServicioTiempos.enviar(jugador: Player, pista: string, tiempo: number)
	local almacen = almacenes[pista]
	if almacen == nil or not ReglasProgreso.tiempoValido(tiempo, Progreso) then
		return
	end
	-- Las pruebas de Studio con varios jugadores usan ids negativos (Player1
	-- es -1). No son personas: sus tiempos no van a la tabla que ven todos.
	local userId = jugador.UserId
	if userId <= 0 then
		return
	end
	local milesimas = ReglasProgreso.milesimas(tiempo)
	task.spawn(function()
		local ok = pcall(function()
			almacen:UpdateAsync(tostring(userId), function(viejo: any): (any, { number }?)
				if typeof(viejo) == "number" and viejo <= milesimas then
					-- El guardado ya es mejor o igual: no se escribe nada.
					return nil
				end
				-- El segundo valor dice de quién es el dato (para el derecho
				-- al olvido, RTBF; ver ServicioDatos).
				return milesimas, { userId }
			end)
		end)
		if ok then
			-- Que se vea enseguida en la tabla de esta pista.
			if leer(pista) then
				publicar()
			end
		else
			warn("ServicioTiempos: no se pudo guardar el tiempo en la tabla de " .. pista)
		end
	end)
end

-- Arranca. Se llama una sola vez, desde Principal.
function ServicioTiempos.iniciar()
	task.spawn(function()
		while true do
			leerTodas()
			task.wait(ConfiguracionProgreso.RefrescoTabla)
		end
	end)
end

return ServicioTiempos
