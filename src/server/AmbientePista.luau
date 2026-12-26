--!strict
-- AmbientePista
-- Pone la luz y la niebla del tema de cada pista (hora del día, color del
-- ambiente, niebla). Lo hace el servidor: Lighting se copia solo a todos los
-- jugadores, y así todos ven lo mismo.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConstruirPista = require(script.Parent.ConstruirPista)

local AmbientePista = {}

-- Cambia la luz de a poco (no de golpe: un cambio brusco de luz molesta a la
-- vista).
function AmbientePista.aplicar(tema: ConstruirPista.Tema)
	local Ambiente = tema.Ambiente
	local cambio = TweenService:Create(Lighting, TweenInfo.new(ConfiguracionPista.TiempoCambioAmbiente), {
		ClockTime = Ambiente.Hora,
		OutdoorAmbient = Ambiente.ColorAmbiente,
		FogColor = Ambiente.ColorNiebla,
		FogEnd = Ambiente.FinNiebla,
	})
	cambio:Play()
end

return AmbientePista
