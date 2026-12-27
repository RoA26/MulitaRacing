--!strict
-- ConductoresSentados
-- Pone sentados a los conductores que son avatares de jugadores (ver
-- ConductorMulita): caderas hacia adelante, rodillas dobladas y brazos hacia
-- adelante con las riendas.
-- ¿Por qué aquí y no en el servidor? La pose de las articulaciones
-- (Transform) no viaja por la red: cada computadora la pone para sí misma.
-- Se hace en PreSimulation, como recomienda Roblox, y sirve tanto para las
-- articulaciones viejas (Motor6D) como para las nuevas (AnimationConstraint).
-- Solo cambia el aspecto: el conductor no pesa ni choca.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionCarreta = require(ReplicatedStorage.Compartido.ConfiguracionCarreta)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)

local Conductor = ConfiguracionCarreta.Conductor
local carpetaMulitas = Workspace:WaitForChild(Mulitas.NombreCarpeta)

-- Cada articulación y su giro (sobre X, en grados).
local POSE: { [string]: number } = {
	LeftHip = Conductor.Caderas,
	RightHip = Conductor.Caderas,
	LeftKnee = Conductor.Rodillas,
	RightKnee = Conductor.Rodillas,
	LeftShoulder = Conductor.Hombros,
	RightShoulder = Conductor.Hombros,
	LeftElbow = Conductor.Codos,
	RightElbow = Conductor.Codos,
}
local GIROS: { [string]: CFrame } = {}
for nombre, grados in POSE do
	GIROS[nombre] = CFrame.Angles(math.rad(grados), 0, 0)
end

type Junta = { instancia: Instance, giro: CFrame }
-- Las articulaciones de cada conductor, buscadas una sola vez.
local juntasDe: { [Model]: { Junta } } = setmetatable({}, { __mode = "k" }) :: any

local function juntas(modelo: Model): { Junta }
	local lista = juntasDe[modelo]
	if lista == nil then
		local nueva: { Junta } = {}
		for nombre, giro in GIROS do
			local junta = modelo:FindFirstChild(nombre, true)
			if junta ~= nil and (junta:IsA("Motor6D") or junta:IsA("AnimationConstraint")) then
				table.insert(nueva, { instancia = junta :: Instance, giro = giro })
			end
		end
		juntasDe[modelo] = nueva
		lista = nueva
	end
	return lista
end

RunService.PreSimulation:Connect(function()
	for _, mulita in carpetaMulitas:GetChildren() do
		local conductor = mulita:FindFirstChild("Conductor")
		if conductor == nil or not conductor:IsA("Model") or conductor:GetAttribute("Avatar") ~= true then
			continue
		end
		for _, junta in juntas(conductor) do
			-- Transform existe en los dos tipos de articulación.
			(junta.instancia :: any).Transform = junta.giro
		end
	end
end)
