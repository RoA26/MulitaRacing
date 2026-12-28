--!strict
-- ControlesVista
-- Las teclas y botones de la cámara:
--   - cambiar de vista (tercera ↔ primera persona): T, R1 del mando o el botón
--     VISTA del celular. Se puede en cualquier momento, también en el lobby;
--   - mirar atrás: R, L1 del mando o el botón ATRÁS, mientras se mantiene.
-- Las teclas están en ConfiguracionControles.Teclas (antes eran V y Q).
-- Ninguna choca con las de siempre (WASD y flechas, Espacio, E, Retroceso;
-- A, X, Y, R2, L2 y la cruz del mando).
-- Usa ContextActionService, como todos los controles del juego: así no se
-- mezclan dos sistemas de entrada distintos.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionControles = require(ReplicatedStorage.Compartido.ConfiguracionControles)

local ControlesTactiles = require(script.Parent.ControlesTactiles)
local PreferenciasVista = require(script.Parent.PreferenciasVista)

local function alCambiarVista(_nombre: string, estado: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	if estado == Enum.UserInputState.Begin then
		PreferenciasVista.alternarVista()
	end
	return Enum.ContextActionResult.Pass
end

local function alMirarAtras(_nombre: string, estado: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	if estado == Enum.UserInputState.Begin then
		PreferenciasVista.mirarAtras(true)
	elseif estado == Enum.UserInputState.End or estado == Enum.UserInputState.Cancel then
		PreferenciasVista.mirarAtras(false)
	end
	return Enum.ContextActionResult.Pass
end

local Teclas = ConfiguracionControles.Teclas
ContextActionService:BindAction("CambiarVista", alCambiarVista, false, (Enum.KeyCode :: any)[Teclas.CambiarVista], Enum.KeyCode.ButtonR1)
ContextActionService:BindAction("MirarAtras", alMirarAtras, false, (Enum.KeyCode :: any)[Teclas.MirarAtras], Enum.KeyCode.ButtonL1)

if ControlesTactiles.activos() then
	ControlesTactiles.alTocar("Vista", PreferenciasVista.alternarVista)
	-- El botón ATRÁS vale mientras el dedo siga apoyado.
	local antes = false
	RunService.RenderStepped:Connect(function()
		local ahora = ControlesTactiles.apretado("Atras")
		if ahora ~= antes then
			antes = ahora
			PreferenciasVista.mirarAtras(ahora)
		end
	end)
end
