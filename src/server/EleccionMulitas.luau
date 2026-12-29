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

-- Lo que una skin cambia: los colores de la mulita y el estilo de cada parte
-- de la carreta. Cualquiera de los dos puede faltar (= lo de siempre).
export type Aspecto = {
	Colores: ConfiguracionMulitas.Colores?,
	Partes: { [string]: string }?,
}

-- Función que da la skin de un piloto (la tienda). nil = sin skin.
local skinDe: (Piloto) -> Aspecto? = function(_piloto: Piloto)
	return nil
end

local function vestir(piloto: Piloto, mulita: BasePart)
	local skin = skinDe(piloto)
	AparienciaMulita.vestir(
		mulita,
		EleccionMulitas.modelo(piloto),
		if skin ~= nil then skin.Colores else nil,
		if skin ~= nil then skin.Partes else nil
	)
end

function EleccionMulitas.modelo(piloto: Piloto): string
	return modeloDe[piloto] or ConfiguracionMulitas.PorDefecto
end

-- Vuelve a vestir la mulita actual del piloto (al elegir o cambiar de skin).
function EleccionMulitas.revestir(piloto: Piloto)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		vestir(piloto, mulita)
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

-- La tienda dice qué skin lleva cada piloto.
function EleccionMulitas.definirSkin(funcion: (Piloto) -> Aspecto?)
	skinDe = funcion
end

function EleccionMulitas.iniciar()
	-- Cada mulita nueva (al aparecer o reaparecer) sale vestida.
	ServicioMulitas.alCrearMulita(vestir)
	Pilotos.alQuitar(function(piloto: Piloto)
		modeloDe[piloto] = nil
	end)
	-- Nunca se confía en lo que manda el cliente: tiene que ser un texto y un
	-- modelo que exista. Y no se cambia de mulita en plena carrera (el menú
	-- ahora se abre mientras otros corren, pero quien corre no lo ve).
	LimiteMensajes.conectar(ElegirMulita, function(jugador: Player, nombre: any)
		local piloto = Pilotos.deJugador(jugador)
		if piloto ~= nil and typeof(nombre) == "string" and jugador:GetAttribute("Corriendo") ~= true then
			EleccionMulitas.elegir(piloto, nombre)
		end
	end)
end

return EleccionMulitas
