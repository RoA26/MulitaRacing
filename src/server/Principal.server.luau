--!strict
-- Principal
-- El único script del servidor que arranca solo. Todo lo demás son módulos que
-- este script pone en marcha, en orden.
-- ¿Por qué así? Con varios scripts sueltos, Roblox los arranca en cualquier
-- orden y no hay forma de decir "primero la pista, después las mulitas".
-- Aquí el orden se lee de arriba hacia abajo.

local Players = game:GetService("Players")

local Servidor = script.Parent

local ConstruirPista = require(Servidor.ConstruirPista)
local ServicioMulitas = require(Servidor.ServicioMulitas)
local ControlGalope = require(Servidor.ControlGalope)
local ValidarVelocidad = require(Servidor.ValidarVelocidad)

-- 1. La pista primero: las mulitas necesitan saber dónde aparecer.
local datosPista = ConstruirPista.construir()

-- 2. Por ahora, todos aparecen en el lobby, cada uno en su lugar.
ServicioMulitas.definirPuntoDeReaparicion(function(jugador: Player): CFrame
	local indice = table.find(Players:GetPlayers(), jugador) or 1
	-- "%" (resto de la división) da la vuelta si hay más jugadores que lugares.
	return datosPista.lobby[((indice - 1) % #datosPista.lobby) + 1]
end)

-- 3. El resto de los sistemas.
ServicioMulitas.iniciar()
ControlGalope.iniciar()
ValidarVelocidad.iniciar()
