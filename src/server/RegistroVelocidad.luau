--!strict
-- RegistroVelocidad
-- La memoria corta de cada jugador para la validación de velocidad: los
-- otros scripts anotan lo que le pasa (un golpe, un poder, un salto, una
-- reaparición, el toque de una IA, un turbo) y, cuando ValidarVelocidad ve
-- algo sospechoso, este módulo escribe en la consola del servidor un informe
-- con todo eso (ver ReglasRegistro.informe). Sirve para entender un castigo
-- sin trampa, y en el modo "solo registrar" es lo único que se hace.
-- Las IA no se anotan: no se validan (su física la calcula el servidor).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Pilotos = require(script.Parent.Pilotos)
local ReglasRegistro = require(script.Parent.ReglasRegistro)

type Piloto = Pilotos.Piloto

local Validacion = ConfiguracionMulita.ValidacionVelocidad
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida") :: Folder

local RegistroVelocidad = {}

local eventosDe: { [Piloto]: { ReglasRegistro.Evento } } = {}
-- Cuándo se anotó por última vez cada cosa que se repite cuadro a cuadro (el
-- toque de una IA): así no llena la lista.
local ultimaVezDe: { [Piloto]: { [string]: number } } = {}
-- Los últimos informes, para leerlos desde la línea de comandos de Studio
-- (atributo UltimosInformesVelocidad de ServerStorage, en JSON). Van en
-- ServerStorage y no en EstadoPartida para que no viajen a los clientes.
local informes: { string } = {}
-- Cuándo se escribió el último informe de cada jugador, y cuántas sospechas
-- saltaron después sin escribirse.
local ultimoInformeDe: { [Piloto]: number } = {}
local omitidasDe: { [Piloto]: number } = {}

-- Anota algo que le pasó al piloto. "clave" (opcional) agrupa lo que se
-- repite: con la misma clave, no se anota dos veces en EsperaMismoEvento.
function RegistroVelocidad.anotar(piloto: Piloto, texto: string, clave: string?)
	if piloto.jugador == nil then
		return
	end
	local ahora = Reloj.ahora()
	if clave ~= nil then
		local ultimas = ultimaVezDe[piloto]
		if ultimas == nil then
			ultimas = {}
			ultimaVezDe[piloto] = ultimas
		end
		local ultima = ultimas[clave]
		if ultima ~= nil and ahora - ultima < Validacion.EsperaMismoEvento then
			return
		end
		ultimas[clave] = ahora
	end
	local lista = eventosDe[piloto]
	if lista == nil then
		lista = {}
		eventosDe[piloto] = lista
	end
	ReglasRegistro.anotar(lista, ahora, texto, Validacion.MaximoEventosRegistro)
end

-- Escribe el informe de un momento sospechoso en la consola del servidor
-- (warn: un aviso amarillo, que también se ve en la consola de
-- desarrollador del juego publicado, pestaña del servidor).
function RegistroVelocidad.informar(piloto: Piloto, mulita: BasePart, motivo: string, limite: number, castigada: boolean, estado: { string })
	local ahora = Reloj.ahora()
	if not ReglasRegistro.tocaInforme(ultimoInformeDe[piloto], ahora, Validacion.EsperaEntreInformes) then
		omitidasDe[piloto] = (omitidasDe[piloto] or 0) + 1
		return
	end
	local omitidas = omitidasDe[piloto] or 0
	ultimoInformeDe[piloto] = ahora
	omitidasDe[piloto] = nil
	local posicion = mulita.Position
	local velocidad = mulita.AssemblyLinearVelocity
	local pista = EstadoPartida:GetAttribute("Pista")
	local sospecha: ReglasRegistro.Sospecha = {
		nombre = piloto.nombre,
		pista = if typeof(pista) == "string" then pista else "?",
		motivo = motivo,
		x = posicion.X,
		y = posicion.Y,
		z = posicion.Z,
		rapidez = Vector3.new(velocidad.X, 0, velocidad.Z).Magnitude,
		vertical = velocidad.Y,
		limite = limite,
		castigada = castigada,
		estado = estado,
		omitidas = omitidas,
	}
	local eventos = ReglasRegistro.recientes(eventosDe[piloto] or {}, ahora, Validacion.VentanaRegistro)
	local texto = ReglasRegistro.informe(sospecha, eventos, ahora)
	warn(texto)
	table.insert(informes, texto)
	while #informes > Validacion.MaximoInformes do
		table.remove(informes, 1)
	end
	ServerStorage:SetAttribute("UltimosInformesVelocidad", HttpService:JSONEncode(informes))
end

function RegistroVelocidad.iniciar()
	Pilotos.alQuitar(function(piloto: Piloto)
		eventosDe[piloto] = nil
		ultimaVezDe[piloto] = nil
		ultimoInformeDe[piloto] = nil
		omitidasDe[piloto] = nil
	end)
end

return RegistroVelocidad
