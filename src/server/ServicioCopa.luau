--!strict
-- ServicioCopa
-- Lleva la copa: los votos del lobby ("Carrera" o "Copa"), los puntos de cada
-- carrera y los premios del final. Las cuentas están en ReglasCopa (con
-- pruebas); aquí se juntan con Roblox. Partida le avisa cuándo empieza y
-- termina cada carrera.
--
-- Lo que ven los clientes (todo lo escribe el servidor):
--   - atributo "VotoModo" de cada jugador: lo que votó;
--   - atributos "VotosCopa" y "VotosCarrera" de EstadoPartida;
--   - atributo "Copa" de EstadoPartida: la tabla en JSON mientras hay una
--     copa (nil si no hay), con la carrera que viene y el total;
--   - remoto ResultadosCopa: la tabla final y los premios, al terminar.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCopa = require(ReplicatedStorage.Compartido.ConfiguracionCopa)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Pilotos = require(script.Parent.Pilotos)
local ReglasCopa = require(script.Parent.ReglasCopa)
local ServicioDatos = require(script.Parent.ServicioDatos)
local ServicioSala = require(script.Parent.ServicioSala)

type Piloto = Pilotos.Piloto

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local VotarModo = Remotos:WaitForChild("VotarModo") :: RemoteEvent
local ResultadosCopa = Remotos:WaitForChild("ResultadosCopa") :: RemoteEvent

local ServicioCopa = {}

local copa: ReglasCopa.Copa? = nil

-- La clave de un piloto en la tabla (ver ReglasCopa).
function ServicioCopa.clave(piloto: Piloto): string
	local jugador = piloto.jugador
	if jugador ~= nil then
		return ReglasCopa.claveJugador(jugador.UserId)
	end
	return ReglasCopa.claveIA(piloto.nombre)
end

-- La tabla para los clientes, en JSON. "Carrera" es la que viene (o la última,
-- si ya terminó).
local function publicar()
	local c = copa
	if c == nil then
		EstadoPartida:SetAttribute("Copa", nil)
		return
	end
	local filas = {}
	for _, fila in ReglasCopa.tabla(c) do
		table.insert(filas, {
			Nombre = fila.nombre,
			Puntos = fila.puntos,
			Ultimos = fila.ultimosPuntos,
			EsJugador = fila.esJugador,
			Presente = fila.presente,
		})
	end
	EstadoPartida:SetAttribute(
		"Copa",
		HttpService:JSONEncode({
			Carrera = math.min(c.carrera + 1, c.total),
			Hechas = c.carrera,
			Total = c.total,
			Tabla = filas,
		})
	)
end

-- Solo votan los apuntados (antes contaba todo el servidor, también a quien
-- no iba a correr). Un apuntado que no votó cuenta como "Carrera".
local function contarVotos()
	local copaVotos, carreraVotos = 0, 0
	for _, jugador in ServicioSala.apuntados() do
		if jugador:GetAttribute("VotoModo") == "Copa" then
			copaVotos += 1
		else
			carreraVotos += 1
		end
	end
	EstadoPartida:SetAttribute("VotosCopa", copaVotos)
	EstadoPartida:SetAttribute("VotosCarrera", carreraVotos)
	return copaVotos, carreraVotos
end

-- ¿Hay una copa en curso?
function ServicioCopa.enCurso(): boolean
	return copa ~= nil
end

-- La pista de la próxima carrera de la copa (nil = no hay copa, o sigue la
-- rotación).
function ServicioCopa.proximaPista(): string?
	local c = copa
	if c == nil then
		return nil
	end
	return ReglasCopa.proximaPista(c)
end

-- Al terminar el lobby: si no hay copa y la copa ganó la votación, empieza
-- una. Devuelve true si la próxima carrera es de copa.
-- "pistaActual" es la del lobby (la primera de la copa) y "pistas", todas: las
-- demás carreras se sortean entre ellas (ReglasCopa.sortearPistas).
local azarPistas = Random.new()
function ServicioCopa.decidir(pistaActual: string, pistas: { string }): boolean
	if copa ~= nil then
		return true
	end
	if not ConfiguracionCopa.Activada then
		return false
	end
	local copaVotos, carreraVotos = contarVotos()
	if not ReglasCopa.ganaCopa(copaVotos, carreraVotos) then
		return false
	end
	local nueva = ReglasCopa.nueva(ConfiguracionCopa, {})
	nueva.pistas = ReglasCopa.sortearPistas(pistaActual, pistas, ConfiguracionCopa.Carreras, function()
		return azarPistas:NextNumber()
	end)
	copa = nueva
	-- Todos los que están ya aparecen en la tabla (con 0).
	for _, piloto in Pilotos.lista() do
		local jugador = piloto.jugador
		if jugador ~= nil then
			ReglasCopa.anotar(copa :: ReglasCopa.Copa, ServicioCopa.clave(piloto), jugador.DisplayName, true)
		end
	end
	publicar()
	return true
end

-- Las IA de esta carrera de la copa (las mismas de la carrera anterior;
-- ver ReglasCopa.alineacionPara).
function ServicioCopa.alineacion(cantidad: number, nombres: { string }, dificultades: { string }): { ReglasCopa.EntradaIA }
	local c = copa
	if c == nil then
		return {}
	end
	return ReglasCopa.alineacionPara(c, cantidad, nombres, dificultades)
end

-- Al terminar una carrera de la copa: suma los puntos. "orden" son los
-- corredores en el orden de llegada, con si terminaron.
-- Devuelve true si con esta carrera la copa terminó.
function ServicioCopa.sumarCarrera(orden: { { piloto: Piloto, terminado: boolean } }): boolean
	local c = copa
	if c == nil then
		return false
	end
	local llegadas: { ReglasCopa.Llegada } = {}
	for puesto, corredor in orden do
		local piloto = corredor.piloto
		local jugador = piloto.jugador
		table.insert(llegadas, {
			clave = ServicioCopa.clave(piloto),
			nombre = if jugador ~= nil then jugador.DisplayName else piloto.nombre,
			esJugador = jugador ~= nil,
			puesto = puesto,
			termino = corredor.terminado,
		})
	end
	ReglasCopa.sumarCarrera(c, llegadas, ConfiguracionCopa)
	publicar()
	return ReglasCopa.terminada(c)
end

-- Al final de la copa: paga los premios, manda la tabla final a todos y
-- borra la copa.
function ServicioCopa.terminar()
	local c = copa
	if c == nil then
		return
	end
	local premioDe: { [string]: ReglasCopa.Premio } = {}
	for _, premio in ReglasCopa.premios(c, ConfiguracionCopa) do
		premioDe[premio.clave] = premio
	end
	for _, jugador in Players:GetPlayers() do
		local premio = premioDe[ReglasCopa.claveJugador(jugador.UserId)]
		if premio ~= nil then
			ServicioDatos.sumarMonedas(jugador, premio.monedas)
			if premio.skin ~= nil then
				ServicioDatos.regalarSkin(jugador, premio.skin)
			end
		end
	end
	local filas = {}
	for puesto, fila in ReglasCopa.tabla(c) do
		local premio = premioDe[fila.clave]
		table.insert(filas, {
			Nombre = fila.nombre,
			Posicion = puesto,
			Puntos = fila.puntos,
			EsJugador = fila.esJugador,
			Presente = fila.presente,
			Monedas = if premio ~= nil then premio.monedas else nil,
			Skin = if premio ~= nil then premio.skin else nil,
		})
	end
	ResultadosCopa:FireAllClients(filas)
	copa = nil
	publicar()
end

-- Cancela la copa en curso. Partida la cancela entre carreras si ya no
-- queda nadie apuntado (ver ReglasSala.copaAbandonada): antes solo se
-- cancelaba con el servidor vacío, y con todos en el menú quedaba trabada.
function ServicioCopa.cancelar()
	if copa ~= nil then
		copa = nil
		publicar()
	end
end

local function alVotar(jugador: Player, voto: any)
	if typeof(voto) ~= "string" or table.find(ConfiguracionCopa.Votos, voto) == nil then
		return
	end
	-- Se vota desde el lobby (también mientras otros corren); quien corre ya
	-- no cambia su voto.
	if jugador:GetAttribute("Lugar") ~= "Lobby" or jugador:GetAttribute("Corriendo") == true then
		return
	end
	jugador:SetAttribute("VotoModo", voto)
	contarVotos()
end

function ServicioCopa.iniciar()
	LimiteMensajes.conectar(VotarModo, alVotar)
	Pilotos.alAgregar(function(piloto: Piloto)
		local jugador = piloto.jugador
		if jugador == nil then
			return
		end
		contarVotos()
		-- Apuntarse o retirarse cambia quién vota.
		jugador:GetAttributeChangedSignal("Respuesta"):Connect(contarVotos)
		jugador:GetAttributeChangedSignal("Lugar"):Connect(contarVotos)
		-- Quien entra a mitad de copa aparece en la tabla con 0 puntos (o
		-- recupera los suyos, si se había ido y volvió).
		local c = copa
		if c ~= nil then
			ReglasCopa.anotar(c, ServicioCopa.clave(piloto), jugador.DisplayName, true)
			publicar()
		end
	end)
	Pilotos.alQuitar(function(piloto: Piloto)
		if piloto.jugador == nil then
			return
		end
		-- Sus puntos quedan en la tabla, pero ya no cobra premios.
		local c = copa
		if c ~= nil then
			ReglasCopa.marcarAusente(c, ServicioCopa.clave(piloto))
			publicar()
		end
		-- Se cuenta después de que el jugador salga de la lista.
		task.defer(contarVotos)
	end)
	contarVotos()
end

return ServicioCopa
