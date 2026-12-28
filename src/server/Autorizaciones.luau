--!strict
-- Autorizaciones
-- Guarda, para cada piloto, los movimientos extra que el servidor autorizó
-- (golpes, empujones, saltos de poderes). Lo consultan ValidarVelocidad (para
-- no castigar) y SeguimientoCarrera (para que el cruce de un checkpoint durante
-- un empujón cuente). Las cuentas están en ReglasVelocidad.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionEventos = require(ReplicatedStorage.Compartido.ConfiguracionEventos)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Pilotos = require(script.Parent.Pilotos)
local ReglasVelocidad = require(script.Parent.ReglasVelocidad)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")

-- Las pistas con curvas inclinadas (peralte), por su nombre. En ellas la
-- parte alta de la curva da velocidad extra (ManejoArcade), y la validación
-- no debe castigarla.
local conPeralte: { [string]: boolean } = {}
for _, tema in ConfiguracionPista.Pistas do
	if tema.Peralte ~= nil then
		conPeralte[tema.Nombre] = true
	end
end

type Piloto = Pilotos.Piloto

local Validacion = ConfiguracionMulita.ValidacionVelocidad

local Autorizaciones = {}

local listas: { [Piloto]: { ReglasVelocidad.Autorizacion }? } = {}

local function listaDe(piloto: Piloto): { ReglasVelocidad.Autorizacion }
	local lista = listas[piloto]
	if lista == nil then
		local nueva: { ReglasVelocidad.Autorizacion } = {}
		listas[piloto] = nueva
		return nueva
	end
	return lista
end

-- "Este piloto puede ir 'extra' studs/s más rápido durante 'duracion' segundos."
-- Solo lo llama el servidor (nunca a pedido de un cliente).
function Autorizaciones.autorizar(piloto: Piloto, extra: number, duracion: number)
	ReglasVelocidad.autorizar(listaDe(piloto), extra, duracion, Reloj.ahora(), Validacion)
end

-- "A este piloto lo está tocando una IA: puede ir 'extra' studs/s más rápido."
-- Se llama en cada cuadro que siguen pegadas: renueva una sola
-- autorización (ver ReglasVelocidad.anotarEmpuje).
function Autorizaciones.autorizarEmpuje(piloto: Piloto, extra: number, duracion: number)
	ReglasVelocidad.anotarEmpuje(listaDe(piloto), extra, duracion, Reloj.ahora(), Validacion)
end

-- La mayor velocidad legítima de esta mulita ahora, sin margen: máxima normal +
-- peralte (en el Óvalo) + turbo y rebufo (de los atributos que escribe el servidor) + autorizaciones.
function Autorizaciones.velocidadSinMargen(piloto: Piloto, mulita: BasePart): number
	local turboHasta, turboExtra = Mulitas.leerTurbo(mulita)
	-- El rebufo (ControlRebufo), con un rato de gracia mientras frena.
	local R = ConfiguracionEventos.Rebufo
	local rebufoHasta = mulita:GetAttribute("RebufoHasta")
	local rebufo = if typeof(rebufoHasta) == "number" and Reloj.ahora() < rebufoHasta + R.Gracia then R.VelocidadExtra else 0
	-- En una pista con peralte, siempre se permite el extra máximo del peralte
	-- (es chico, y no hay que creerle al cliente en qué parte de la curva va).
	local pista = EstadoPartida:GetAttribute("Pista")
	local peralte = if typeof(pista) == "string" and conPeralte[pista] then ConfiguracionMulita.Manejo.PeralteVelocidadExtra else 0
	return ReglasVelocidad.velocidadSinMargen(
		ConfiguracionMulita.Manejo.VelocidadMaxima + rebufo + peralte,
		turboHasta,
		turboExtra,
		listaDe(piloto),
		Reloj.ahora(),
		Validacion
	)
end

function Autorizaciones.iniciar()
	Pilotos.alQuitar(function(piloto: Piloto)
		listas[piloto] = nil
	end)
end

return Autorizaciones
