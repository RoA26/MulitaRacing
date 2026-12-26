--!strict
-- EleccionMulitas
-- Qué mulita (modelo) eligió cada piloto. Los jugadores eligen en el lobby con
-- el remoto ElegirMulita; el servidor comprueba que el modelo exista. A las IA
-- se les reparte una.
-- Solo es aspecto: todas corren igual.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local AparienciaMulita = require(script.Parent.AparienciaMulita)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Pilotos = require(script.Parent.Pilotos)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local ElegirMulita = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ElegirMulita") :: RemoteEvent

local EleccionMulitas = {}

local modeloDe: { [Piloto]: string? } = {}

-- Función que da los colores de la skin de un piloto (fase 7: la tienda). nil =
-- los colores propios del modelo.
local coloresDe: (Piloto) -> ConfiguracionMulitas.Colores? = function(_piloto: Piloto)
	return nil
end

function EleccionMulitas.modelo(piloto: Piloto): string
	return modeloDe[piloto] or ConfiguracionMulitas.PorDefecto
end

-- Vuelve a vestir la mulita actual del piloto (al elegir o cambiar de skin).
function EleccionMulitas.revestir(piloto: Piloto)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		AparienciaMulita.vestir(mulita, EleccionMulitas.modelo(piloto), coloresDe(piloto))
	end
end

-- Elige el modelo del piloto. Devuelve false si el nombre no es válido.
function EleccionMulitas.elegir(piloto: Piloto, nombre: string): boolean
	if ConfiguracionMulitas.Modelos[nombre] == nil then
		return false
	end
	modeloDe[piloto] = nombre
	EleccionMulitas.revestir(piloto)
	return true
end

-- La tienda (fase 7) dice de qué color va cada piloto.
function EleccionMulitas.definirColores(funcion: (Piloto) -> ConfiguracionMulitas.Colores?)
	coloresDe = funcion
end

function EleccionMulitas.iniciar()
	-- Cada mulita nueva (al aparecer o reaparecer) sale vestida.
	ServicioMulitas.alCrearMulita(function(piloto: Piloto, mulita: BasePart)
		AparienciaMulita.vestir(mulita, EleccionMulitas.modelo(piloto), coloresDe(piloto))
	end)
	Pilotos.alQuitar(function(piloto: Piloto)
		modeloDe[piloto] = nil
	end)
	-- Nunca se confía en lo que manda el cliente: tiene que ser un texto y un
	-- modelo que exista.
	LimiteMensajes.conectar(ElegirMulita, function(jugador: Player, nombre: any)
		local piloto = Pilotos.deJugador(jugador)
		if piloto ~= nil and typeof(nombre) == "string" then
			EleccionMulitas.elegir(piloto, nombre)
		end
	end)
end

return EleccionMulitas
