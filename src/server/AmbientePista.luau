--!strict
-- AmbientePista
-- Pone la luz, el aire y las nubes del tema de cada pista (hora del día, color
-- del ambiente, Atmosphere y Clouds). Lo hace el servidor: Lighting y Terrain se
-- copian solos a todos los jugadores, y así todos ven lo mismo.
-- Se usa Atmosphere y no la niebla vieja (FogEnd): con un Atmosphere en
-- Lighting, Roblox ignora FogEnd.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConstruirPista = require(script.Parent.ConstruirPista)

local AmbientePista = {}

-- El Atmosphere y las nubes: se usan los que haya y, si no hay, se crean.
local function buscarOCrear(padre: Instance, clase: string): Instance
	local existente = padre:FindFirstChildOfClass(clase)
	if existente ~= nil then
		return existente
	end
	local nuevo = Instance.new(clase)
	nuevo.Parent = padre
	return nuevo
end

-- Cambia todo de a poco (no de golpe: un cambio brusco de luz molesta a la
-- vista).
function AmbientePista.aplicar(tema: ConstruirPista.Tema)
	local Ambiente = tema.Ambiente
	local info = TweenInfo.new(ConfiguracionPista.TiempoCambioAmbiente)
	TweenService:Create(Lighting, info, {
		ClockTime = Ambiente.Hora,
		OutdoorAmbient = Ambiente.ColorAmbiente,
		Brightness = Ambiente.Brillo,
	}):Play()

	local A = Ambiente.Atmosfera
	local atmosfera = buscarOCrear(Lighting, "Atmosphere") :: Atmosphere
	TweenService:Create(atmosfera, info, {
		Density = A.Densidad,
		Color = A.Color,
		Decay = A.Decaimiento,
		Haze = A.Neblina,
		Glare = A.Resplandor,
	}):Play()

	-- Las nubes de Roblox (Clouds) van dentro de Terrain y se mueven solas,
	-- despacio.
	local N = Ambiente.Nubes
	local nubes = buscarOCrear(Workspace.Terrain, "Clouds") :: Clouds
	TweenService:Create(nubes, info, {
		Cover = N.Cobertura,
		Density = N.Densidad,
		Color = N.Color,
	}):Play()
end

return AmbientePista
