--!strict
-- ServicioSala
-- La sala de espera (el lobby): quién está, quién apretó "Listo", qué pista
-- vota cada uno y la revancha. Las cuentas están en ReglasSala (con pruebas);
-- Partida usa esto para la cuenta del lobby, la pista y los participantes. La
-- votación de modo (carrera o copa) la lleva ServicioCopa.
--
-- Lo que ven los clientes (todo lo escribe el servidor):
--   - atributos "Listo" y "VotoPista" de cada jugador;
--   - atributos de EstadoPartida: "Presentes", "Listos", "CantidadIA" (cuántas
--     IA llenarían la parrilla) y "VotosPista" (JSON: pista → votos).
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

function ServicioSala.cantidadListos(): number
	local n = 0
	for _, jugador in ServicioSala.presentes() do
		if jugador:GetAttribute("Listo") == true then
			n += 1
		end
	end
	return n
end

-- Publica lo que muestran las pantallas de la sala.
function ServicioSala.publicar()
	local presentes = ServicioSala.presentes()
	local votos: { [string]: number } = {}
	for _, jugador in presentes do
		local voto = jugador:GetAttribute("VotoPista")
		if typeof(voto) == "string" then
			votos[voto] = (votos[voto] or 0) + 1
		end
	end
	EstadoPartida:SetAttribute("Presentes", #presentes)
	EstadoPartida:SetAttribute("Listos", ServicioSala.cantidadListos())
	local enSala = math.min(#presentes, ConfiguracionCarrera.MaximoJugadores)
	EstadoPartida:SetAttribute("CantidadIA", ReglasSala.cantidadIA(enSala, ConfiguracionIA.LlenarHasta, lugares))
	EstadoPartida:SetAttribute("VotosPista", HttpService:JSONEncode(votos))
end

-- La pista que ganó la votación ("siguiente" = la que tocaría por turno).
function ServicioSala.pistaGanadora(siguiente: string): string
	local votos: { [Player]: string } = {}
	for _, jugador in ServicioSala.presentes() do
		local voto = jugador:GetAttribute("VotoPista")
		if typeof(voto) == "string" then
			votos[jugador] = voto
		end
	end
	return ReglasSala.pistaGanadora(votos, pistas, siguiente)
end

-- Al largar una carrera: se borran los "Listo" y los votos de pista (son
-- para una sola carrera).
function ServicioSala.reiniciar()
	for _, jugador in Players:GetPlayers() do
		jugador:SetAttribute("Listo", nil)
		jugador:SetAttribute("VotoPista", nil)
	end
	ServicioSala.publicar()
end

local function enLobby(): boolean
	return EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Lobby
end

local function alAccion(jugador: Player, accion: any, valor: any)
	if accion == "Listo" then
		-- Solo en el lobby: en la carrera no significa nada.
		if enLobby() and typeof(valor) == "boolean" then
			jugador:SetAttribute("Listo", if valor then true else nil)
		end
	elseif accion == "Pista" then
		if enLobby() and typeof(valor) == "string" and table.find(pistas, valor) ~= nil then
			jugador:SetAttribute("VotoPista", valor)
		end
	elseif accion == "Revancha" then
		-- En la pantalla de resultados: "otra vez en esta pista". Es un voto
		-- por la misma pista y un "Listo", que quedan para el lobby.
		local pista = EstadoPartida:GetAttribute("Pista")
		if EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Fin and typeof(pista) == "string" then
			jugador:SetAttribute("VotoPista", pista)
			jugador:SetAttribute("Listo", true)
		end
	end
	ServicioSala.publicar()
end

function ServicioSala.iniciar(nombresPistas: { string }, lugaresParrilla: number)
	pistas = table.clone(nombresPistas)
	lugares = lugaresParrilla
	LimiteMensajes.conectar(AccionSala, alAccion)
	local function alEntrar(jugador: Player)
		ServicioSala.publicar()
		-- Cuando termina de cargar, cambia quién está en la sala.
		pcall(function()
			jugador:GetPropertyChangedSignal("Presence" :: any):Connect(ServicioSala.publicar)
		end)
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
