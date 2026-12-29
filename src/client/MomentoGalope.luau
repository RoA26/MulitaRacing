--!strict
-- MomentoGalope
-- El "momento" de un galope perfecto con Vive200, solo en esta pantalla:
-- la cámara (CamaraMulita), el tono del sonido (SonidosCarrera) y los
-- colores y las líneas (Vive200Cliente) leen de aquí los mismos valores,
-- así van juntos. Las curvas están en ReglasMomento.
--
-- Uso:
--   MomentoGalope.disparar("Normal")      -- "Estiron" o "Pique"
--   local v = MomentoGalope.valores()     -- cada cuadro
--
-- Con efectos reducidos no hay momento (valores en cero): solo el aro y el
-- número del nivel que dibuja Vive200Cliente.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local ReglasMomento = require(ReplicatedStorage.Compartido.ReglasMomento)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local M = ConfiguracionPoderes.Vive200.Momento

local MomentoGalope = {}

local inicio = -math.huge
local tipoActual = "Normal"

function MomentoGalope.disparar(tipo: string)
	if PreferenciasEfectos.reducidos() then
		return
	end
	inicio = os.clock()
	tipoActual = tipo
end

function MomentoGalope.valores(): ReglasMomento.Valores
	return ReglasMomento.valores(os.clock() - inicio, tipoActual, M)
end

-- ¿Hay un momento andando ahora? (La cámara solo deforma la imagen en esos
-- instantes.)
function MomentoGalope.andando(): boolean
	return os.clock() - inicio < ReglasMomento.duracion(tipoActual, M)
end

return MomentoGalope
