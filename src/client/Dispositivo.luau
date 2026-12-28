--!strict
-- Dispositivo
-- Con qué se está jugando: "teclado", "mando" o "tactil". Lo usan los textos
-- que nombran botones (ayudas, poder, duelo, triple acierto), para decir el
-- botón correcto.
--   - Si hay botones táctiles en pantalla (ControlesTactiles), es "tactil":
--     así el texto nunca nombra un botón que no se ve.
--   - Si no, se pregunta a Roblox con UserInputService.PreferredInput, que
--     cambia solo cuando el jugador agarra el mando o vuelve al teclado.

local UserInputService = game:GetService("UserInputService")

local ControlesTactiles = require(script.Parent.ControlesTactiles)

export type Tipo = "teclado" | "mando" | "tactil"

local Dispositivo = {}

function Dispositivo.actual(): Tipo
	if ControlesTactiles.activos() then
		return "tactil"
	end
	-- PreferredInput es nuevo: se lee con "any" por si la versión de los
	-- tipos del editor todavía no lo conoce.
	local preferido = (UserInputService :: any).PreferredInput
	if preferido == (Enum :: any).PreferredInput.Gamepad then
		return "mando"
	end
	return "teclado"
end

-- Elige el texto que corresponde de una tabla { teclado = ..., mando = ...,
-- tactil = ... }.
function Dispositivo.elegir<T>(opciones: { teclado: T, mando: T, tactil: T }): T
	local tipo = Dispositivo.actual()
	if tipo == "tactil" then
		return opciones.tactil
	elseif tipo == "mando" then
		return opciones.mando
	end
	return opciones.teclado
end

return Dispositivo
