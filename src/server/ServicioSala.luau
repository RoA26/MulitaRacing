--!strict
-- ServicioSala
-- La sala de espera (el lobby): quién está en el menú y quién en el lobby,
-- quién se apuntó a la próxima carrera, qué pista vota cada uno y la
-- revancha. Las cuentas están en ReglasSala (con pruebas); Partida usa esto
-- para la cuenta del lobby, la pista y los participantes. La votación de
-- modo (carrera o copa) la lleva ServicioCopa.
--
-- Lo que ven los clientes (todo lo escribe el servidor):
--   - atributos de cada jugador: "Lugar" ("Menu" o "Lobby"), "Respuesta"
--     ("Va", "NoVa" o nil = pensando) y "VotoPista";
--   - atributos de EstadoPartida: "EnLobby" (cuántos hay en el lobby),
--     "Apuntados", "CantidadIA" (cuántas IA llenarían la parrilla) y
--     "VotosPista" (JSON: pista → votos de los apuntados).
-- Lo que manda un cliente (remoto AccionSala) se revisa siempre.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionIA = require(ReplicatedStorage.Compartido.ConfiguracionIA)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local ReglasSala = require(script.Parent.ReglasSala)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local AccionSala = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AccionSala") :: RemoteEvent

local ServicioSala = {}

-- Las pistas que se pueden votar (las pone Partida al arrancar).
local pistas: { string } = {}
-- Lugares de la parrilla (para saber cuántas IA hacen falta).
local lugares = 8

-- ¿Ya terminó de cargar el juego en su dispositivo? En celulares puede haber
-- un anuncio antes de entrar: hasta que Presence diga Connected, el jugador
-- no está de verdad (no cuenta en la sala ni corre). Presence es nueva y los
-- tipos de luau-lsp todavía no la conocen: por eso se lee como "any". Si no
-- existiera (Studio viejo), se lo da por cargado.
function ServicioSala.cargado(jugador: Player): boolean
	local bien, presencia = pcall(function()
		return (jugador :: any).Presence
	end)
	if not bien or presencia == nil then
		return true
	end
	return presencia == (Enum :: any).PlayerPresence.Connected
end

-- Los jugadores que están de verdad en la sala.
function ServicioSala.presentes(): { Player }
	local lista: { Player } = {}
	for _, jugador in Players:GetPlayers() do
		-- Quien está en la práctica no cuenta: ni para la cuenta del lobby ni
		-- para la largada (entra a la carrera siguiente).
		if ServicioSala.cargado(jugador) and jugador:GetAttribute("EnPractica") ~= true then
			table.insert(lista, jugador)
		end
	end
	return lista
end

-- Cómo ve la sala a un jugador (ver ReglasSala.Persona).
local function personaDe(jugador: Player): ReglasSala.Persona
	local lugar = jugador:GetAttribute("Lugar")
	local respuesta = jugador:GetAttribute("Respuesta")
	local voto = jugador:GetAttribute("VotoPista")
	return {
		lugar = if typeof(lugar) == "string" then lugar else nil,
		respuesta = if typeof(respuesta) == "string" then respuesta else nil,
		votoPista = if typeof(voto) == "string" then voto else nil,
		enPractica = jugador:GetAttribute("EnPractica") == true,
		corriendo = jugador:GetAttribute("Corriendo") == true,
		cargado = ServicioSala.cargado(jugador),
	}
end

-- Los que se apuntaron a la próxima carrera ("Va") y están en el lobby.
-- Solo ellos corren: quien está en el menú, en la práctica o dijo "ESTA NO"
-- nunca entra a una carrera.
function ServicioSala.apuntados(): { Player }
	local lista: { Player } = {}
	for _, jugador in Players:GetPlayers() do
		if ReglasSala.apuntado(personaDe(jugador)) then
			table.insert(lista, jugador)
		end
	end
	return lista
end

-- ¿Está apuntado este jugador? (Lo usa ServicioCopa para contar votos.)
function ServicioSala.estaApuntado(jugador: Player): boolean
	return ReglasSala.apuntado(personaDe(jugador))
end

-- Cuántos hay en el lobby, cuántos se apuntaron, respondieron y votaron.
function ServicioSala.resumen(): ReglasSala.Resumen
	local personas = {}
	for _, jugador in Players:GetPlayers() do
		table.insert(personas, personaDe(jugador))
	end
	return ReglasSala.resumir(personas)
end

-- Publica lo que muestran las pantallas de la sala.
function ServicioSala.publicar()
	local apuntados = ServicioSala.apuntados()
	local votos: { [string]: number } = {}
	for _, jugador in apuntados do
		local voto = jugador:GetAttribute("VotoPista")
		if typeof(voto) == "string" then
			votos[voto] = (votos[voto] or 0) + 1
		end
	end
	local resumen = ServicioSala.resumen()
	EstadoPartida:SetAttribute("EnLobby", resumen.enLobby)
	EstadoPartida:SetAttribute("Apuntados", resumen.apuntados)
	local enCarrera = math.min(#apuntados, ConfiguracionCarrera.MaximoJugadores)
	EstadoPartida:SetAttribute("CantidadIA", ReglasSala.cantidadIA(enCarrera, ConfiguracionIA.LlenarHasta, lugares))
	EstadoPartida:SetAttribute("VotosPista", HttpService:JSONEncode(votos))
end

-- La pista que ganó la votación ("siguiente" = la que tocaría por turno).
-- Solo cuentan los votos de los apuntados.
function ServicioSala.pistaGanadora(siguiente: string): string
	local votos: { [Player]: string } = {}
	for _, jugador in ServicioSala.apuntados() do
		local voto = jugador:GetAttribute("VotoPista")
		if typeof(voto) == "string" then
			votos[jugador] = voto
		end
	end
	return ReglasSala.pistaGanadora(votos, pistas, siguiente)
end

-- Al largar una carrera: a quienes corren se les borran la respuesta y los
-- votos (eran para esta carrera; para la siguiente se apuntan otra vez).
-- En una copa, la respuesta queda: apuntarse vale para sus 4 carreras
-- ("mantenerRespuesta"). Los apuntados que no cupieron no se tocan: siguen
-- apuntados para la siguiente.
function ServicioSala.reiniciar(corren: { Player }, mantenerRespuesta: boolean)
	for _, jugador in corren do
		if not mantenerRespuesta then
			jugador:SetAttribute("Respuesta", nil)
		end
		jugador:SetAttribute("VotoPista", nil)
		jugador:SetAttribute("VotoModo", nil)
	end
	ServicioSala.publicar()
end

-- Borra las respuestas (al terminar una copa: la próxima carrera se pide
-- otra vez).
function ServicioSala.borrarRespuestas(jugadores: { Player })
	for _, jugador in jugadores do
		jugador:SetAttribute("Respuesta", nil)
	end
	ServicioSala.publicar()
end

-- Cambia dónde está: "Menu" o "Lobby". Quien vuelve al menú estando apuntado
-- se retira (y su voto deja de contar). Quien corre no cambia de lugar.
local function cambiarLugar(jugador: Player, lugar: string)
	if jugador:GetAttribute("Corriendo") == true then
		return
	end
	if lugar == "Menu" and jugador:GetAttribute("Respuesta") ~= nil then
		jugador:SetAttribute("Respuesta", nil)
	end
	jugador:SetAttribute("Lugar", lugar)
end

local function alAccion(jugador: Player, accion: any, valor: any)
	if accion == "Lugar" then
		if valor == "Menu" or valor == "Lobby" then
			cambiarLugar(jugador, valor)
		end
	elseif accion == "Responder" then
		-- "Va" = ¡ME APUNTO!, "NoVa" = ESTA NO (también "me salgo"). Desde el
		-- lobby, también mientras otros corren (vale para la próxima). Quien
		-- ya corre no puede cambiarla: queda fija desde el 3, 2, 1.
		if (valor == "Va" or valor == "NoVa") and ReglasSala.puedeResponder(personaDe(jugador)) then
			jugador:SetAttribute("Respuesta", valor)
		end
	elseif accion == "Pista" then
		if typeof(valor) == "string" and table.find(pistas, valor) ~= nil and ReglasSala.puedeResponder(personaDe(jugador)) then
			jugador:SetAttribute("VotoPista", valor)
		end
	elseif accion == "Revancha" then
		-- En la pantalla de resultados: "otra vez en esta pista". Es votar
		-- esa pista y apuntarse, para el lobby que viene. (Quien corrió
		-- todavía figura corriendo: por eso no se mira puedeResponder.)
		local pista = EstadoPartida:GetAttribute("Pista")
		if EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Fin and typeof(pista) == "string" and jugador:GetAttribute("Lugar") == "Lobby" then
			jugador:SetAttribute("VotoPista", pista)
			jugador:SetAttribute("Respuesta", "Va")
		end
	end
	ServicioSala.publicar()
end

function ServicioSala.iniciar(nombresPistas: { string }, lugaresParrilla: number)
	pistas = table.clone(nombresPistas)
	lugares = lugaresParrilla
	LimiteMensajes.conectar(AccionSala, alAccion)
	local function alEntrar(jugador: Player)
		-- Todos entran al menú: nadie corre sin pedirlo.
		jugador:SetAttribute("Lugar", ConfiguracionCarrera.LugarAlEntrar)
		ServicioSala.publicar()
		-- Cuando termina de cargar, cambia quién está en la sala.
		pcall(function()
			jugador:GetPropertyChangedSignal("Presence" :: any):Connect(ServicioSala.publicar)
		end)
		-- Lo que cambia la cuenta (practicar, correr) se vuelve a publicar.
		for _, nombre in { "EnPractica", "Corriendo", "Lugar", "Respuesta", "VotoPista" } do
			jugador:GetAttributeChangedSignal(nombre):Connect(ServicioSala.publicar)
		end
	end
	Players.PlayerAdded:Connect(alEntrar)
	for _, jugador in Players:GetPlayers() do
		alEntrar(jugador)
	end
	Players.PlayerRemoving:Connect(function()
		-- Se publica cuando ya salió de la lista.
		task.defer(ServicioSala.publicar)
	end)
	ServicioSala.publicar()
end

return ServicioSala
