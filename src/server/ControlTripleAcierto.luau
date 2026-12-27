--!strict
-- ControlTripleAcierto
-- El poder "Triple acierto" en el servidor (las cuentas están en
-- ReglasTripleAcierto y los números en ConfiguracionPoderes.TripleAcierto).
--   - empezar(piloto): arma las tres pruebas y se las manda a su pantalla
--     (remoto AvisoTriple). Mientras dura, su mulita tiene el atributo
--     EnTriple: no entra a duelos, y ningún duelo empieza (ControlDuelo).
--   - presionar(piloto, hora): un toque del botón del poder. El servidor lo
--     juzga con su reloj y margen por lag; el cliente solo dice "apreté".
--   - Las IA no aprietan botones: al empezar se decide qué pruebas aciertan
--     (según su dificultad) y se tocan solas en su momento.
-- Al terminar da el turbo según los aciertos (ControlGalope).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ControlGalope = require(script.Parent.ControlGalope)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local ReglasTripleAcierto = require(script.Parent.ReglasTripleAcierto)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local C = ConfiguracionPoderes.TripleAcierto
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local AvisoTriple = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoTriple") :: RemoteEvent

local ControlTripleAcierto = {}

type Activo = {
	estado: ReglasTripleAcierto.Estado,
	-- Solo IA: a qué hora toca cada prueba (nil = no toca, falla).
	toquesIA: { number? }?,
}

local activos: { [Piloto]: Activo } = {}

local azar = Random.new()
local function aleatorio(): number
	return azar:NextNumber()
end

local function marcar(piloto: Piloto, valor: boolean)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		mulita:SetAttribute("EnTriple", if valor then true else nil)
	end
end

-- Datos de las pruebas para la pantalla del jugador.
local function datosPantalla(estado: ReglasTripleAcierto.Estado): { { [string]: number } }
	local lista = {}
	for _, p in estado.pruebas do
		table.insert(lista, { Abre = p.abre, Cierra = p.cierra, Centro = p.centro, Ancho = p.ancho, Velocidad = p.velocidad })
	end
	return lista
end

function ControlTripleAcierto.activo(piloto: Piloto): boolean
	return activos[piloto] ~= nil
end

-- ¿Hay alguno jugando ahora? (ControlDuelo no empieza duelos mientras tanto.)
function ControlTripleAcierto.alguno(): boolean
	return next(activos) ~= nil
end

function ControlTripleAcierto.empezar(piloto: Piloto)
	if activos[piloto] ~= nil then
		return
	end
	local estado = ReglasTripleAcierto.nuevo(Reloj.ahora(), aleatorio, C)
	local activo: Activo = { estado = estado, toquesIA = nil }
	if piloto.jugador == nil then
		local toques: { number? } = {}
		for i, acierta in ReglasTripleAcierto.planIA(piloto.dificultad, aleatorio, C) do
			toques[i] = if acierta then ReglasTripleAcierto.momentoIA(estado.pruebas[i]) else nil
		end
		activo.toquesIA = toques
	end
	activos[piloto] = activo
	marcar(piloto, true)
	if piloto.jugador ~= nil then
		AvisoTriple:FireClient(piloto.jugador, "Empieza", datosPantalla(estado))
	end
end

local function avisarRespuesta(piloto: Piloto, indice: number, que: string)
	if piloto.jugador ~= nil then
		AvisoTriple:FireClient(piloto.jugador, "Respuesta", indice, que)
	end
end

-- Un toque de un jugador. "hora" es cuándo dice que apretó.
function ControlTripleAcierto.presionar(piloto: Piloto, hora: any)
	local activo = activos[piloto]
	local jugador = piloto.jugador
	if activo == nil or jugador == nil then
		return
	end
	local bien, ping = pcall(function()
		return jugador:GetNetworkPing()
	end)
	local margen = ReglasTripleAcierto.margen(if bien then ping else nil, C)
	local indice, que = ReglasTripleAcierto.responder(activo.estado, hora, Reloj.ahora(), margen, C)
	if indice ~= nil and que ~= nil then
		avisarRespuesta(piloto, indice, que)
	end
end

-- Termina (con premio) o corta (sin premio: fin de carrera, mulita perdida).
local function terminar(piloto: Piloto, conPremio: boolean)
	local activo = activos[piloto]
	if activo == nil then
		return
	end
	activos[piloto] = nil
	marcar(piloto, false)
	local aciertos = ReglasTripleAcierto.aciertos(activo.estado)
	local premio = if conPremio then ReglasTripleAcierto.premio(aciertos, C) else nil
	if premio ~= nil then
		-- Con todos los aciertos, además se ve como súper turbo (estela
		-- arcoíris). Los dos autorizan la velocidad extra (ValidarVelocidad).
		if aciertos >= #C.Pruebas then
			ControlGalope.darSuperTurbo(piloto, premio.Duracion, premio.Extra)
		else
			ControlGalope.darTurbo(piloto, premio.Duracion, premio.Extra)
		end
	end
	RegistroVelocidad.anotar(piloto, string.format("triple acierto: %d aciertos", aciertos))
	if piloto.jugador ~= nil then
		AvisoTriple:FireClient(piloto.jugador, "Fin", aciertos, if premio ~= nil then premio.Extra else 0)
	end
end

local function alPasarCuadro()
	if next(activos) == nil then
		return
	end
	local ahora = Reloj.ahora()
	for piloto, activo in activos do
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita == nil or mulita.Parent == nil then
			terminar(piloto, false)
			continue
		end
		-- Las IA tocan solas en su momento.
		local toques = activo.toquesIA
		if toques ~= nil then
			for i, hora in toques do
				if hora ~= nil and ahora >= hora then
					toques[i] = nil
					ReglasTripleAcierto.responder(activo.estado, hora, ahora, C.MargenLagMaximo, C)
				end
			end
		end
		for _, indice in ReglasTripleAcierto.cerrarVencidas(activo.estado, ahora, C) do
			avisarRespuesta(piloto, indice, "fallo")
		end
		if ReglasTripleAcierto.terminado(activo.estado, ahora, C) then
			terminar(piloto, true)
		end
	end
end

function ControlTripleAcierto.iniciar()
	RunService.Heartbeat:Connect(alPasarCuadro)
	-- Fuera de la carrera no queda ninguno a medias (y no hay premio).
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(function()
		if EstadoPartida:GetAttribute("Fase") ~= Nombres.Fases.Carrera then
			for piloto in activos do
				terminar(piloto, false)
			end
		end
	end)
	Pilotos.alQuitar(function(piloto: Piloto)
		activos[piloto] = nil
	end)
end

return ControlTripleAcierto
