--!strict
-- Pilotos
-- Un piloto es quien maneja una mulita: un jugador de verdad o una IA.
-- ¿Por qué hace falta? Antes todo el servidor usaba el jugador (Player) como
-- llave: "la mulita de este jugador", "la estamina de este jugador". Pero una
-- mulita de IA no tiene jugador. Con los pilotos, la mulita, el galope y la
-- carrera funcionan igual para los dos, y solo lo propio de un jugador (el
-- control de la física, la pantalla) mira si hay jugador.
--
-- Los demás módulos se enteran de quién entra y quién sale con alAgregar y
-- alQuitar, en vez de escuchar Players.PlayerAdded por su cuenta.

local Players = game:GetService("Players")

local Pilotos = {}

export type Piloto = {
	-- Identificador único: el UserId del jugador ("12345") o "IA_1", "IA_2"…
	-- De aquí sale el nombre de su mulita.
	id: string,
	-- Nombre para mostrar (en el podio, por ejemplo).
	nombre: string,
	-- El jugador, o nil si es una IA.
	jugador: Player?,
	-- Dificultad de la IA ("Facil", "Normal", "Dificil"), o nil si es jugador.
	dificultad: string?,
}

local porJugador: { [Player]: Piloto } = {}
local registrados: { [Piloto]: boolean } = {}
local alAgregarFunciones: { (Piloto) -> () } = {}
local alQuitarFunciones: { (Piloto) -> () } = {}

local function agregar(piloto: Piloto)
	registrados[piloto] = true
	for _, funcion in alAgregarFunciones do
		funcion(piloto)
	end
end

-- Avisa a todos que el piloto se va y lo borra. Se avisa ANTES de borrarlo,
-- para que cada módulo pueda limpiar lo suyo (por ejemplo, destruir la mulita).
function Pilotos.quitar(piloto: Piloto)
	if not registrados[piloto] then
		return
	end
	for _, funcion in alQuitarFunciones do
		funcion(piloto)
	end
	registrados[piloto] = nil
	local jugador = piloto.jugador
	if jugador ~= nil then
		porJugador[jugador] = nil
	end
end

-- El piloto de un jugador (nil si todavía no entró o ya se fue).
function Pilotos.deJugador(jugador: Player): Piloto?
	return porJugador[jugador]
end

-- ¿Sigue en el juego? (Sirve para tareas programadas que despiertan más tarde.)
function Pilotos.existe(piloto: Piloto): boolean
	return registrados[piloto] == true
end

function Pilotos.esIA(piloto: Piloto): boolean
	return piloto.jugador == nil
end

-- Crea un piloto de IA y avisa a todos (por ejemplo, ServicioMulitas le crea
-- su mulita).
function Pilotos.crearIA(id: string, nombre: string, dificultad: string): Piloto
	local piloto: Piloto = { id = id, nombre = nombre, jugador = nil, dificultad = dificultad }
	agregar(piloto)
	return piloto
end

-- Todos los pilotos que hay ahora (jugadores e IA).
function Pilotos.lista(): { Piloto }
	local lista: { Piloto } = {}
	for piloto in registrados do
		table.insert(lista, piloto)
	end
	return lista
end

-- Para enterarse de cada piloto que entra o sale. Conectarse ANTES de
-- Pilotos.iniciar(), así nadie se pierde a los jugadores que ya estaban.
function Pilotos.alAgregar(funcion: (Piloto) -> ())
	table.insert(alAgregarFunciones, funcion)
end

function Pilotos.alQuitar(funcion: (Piloto) -> ())
	table.insert(alQuitarFunciones, funcion)
end

local function alEntrarJugador(jugador: Player)
	if porJugador[jugador] ~= nil then
		return
	end
	local piloto: Piloto = {
		id = tostring(jugador.UserId),
		-- DisplayName es el nombre que el jugador eligió mostrar.
		nombre = jugador.DisplayName,
		jugador = jugador,
		dificultad = nil,
	}
	porJugador[jugador] = piloto
	agregar(piloto)
end

local function alSalirJugador(jugador: Player)
	local piloto = porJugador[jugador]
	if piloto ~= nil then
		Pilotos.quitar(piloto)
	end
end

-- Arranca. Se llama desde Principal DESPUÉS de que todos los módulos se
-- conectaron con alAgregar/alQuitar.
function Pilotos.iniciar()
	Players.PlayerAdded:Connect(alEntrarJugador)
	Players.PlayerRemoving:Connect(alSalirJugador)
	for _, jugador in Players:GetPlayers() do
		alEntrarJugador(jugador)
	end
end

return Pilotos
