--!strict
-- PedazosRompibles
-- Cuando el servidor avisa que se rompió un objeto del escenario (AvisoEfecto
-- "Rompible"), dibuja unos pedazos que salen volando hacia afuera y hacia
-- arriba y se desvanecen. Los pedazos existen solo en esta computadora:
--   - no tienen física (están anclados y se mueven con Tweens), así que no
--     pueden empujar a ninguna mulita ni trabar a nadie;
--   - se borran solos al terminar, así no se acumulan.
-- (El ruido lo hace SonidosCarrera.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionRompibles = require(ReplicatedStorage.Compartido.ConfiguracionRompibles)

local Config = ConfiguracionRompibles
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

local azar = Random.new()

local function romper(objeto: BasePart)
	local lado = math.max(objeto.Size.X, objeto.Size.Y, objeto.Size.Z) * Config.TamanoPedazo
	local info = TweenInfo.new(Config.DuracionPedazos, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for i = 1, Config.Pedazos do
		local pedazo = Instance.new("Part")
		pedazo.Name = "Pedazo"
		pedazo.Size = Vector3.new(lado, lado, lado)
		pedazo.Color = objeto.Color
		pedazo.Material = objeto.Material
		pedazo.Anchored = true
		pedazo.CanCollide = false
		pedazo.CanQuery = false
		pedazo.CanTouch = false
		pedazo.CastShadow = false
		pedazo.CFrame = CFrame.new(objeto.Position)
		-- Va en la cámara: solo existe aquí y ningún otro script lo encuentra.
		pedazo.Parent = Workspace.CurrentCamera

		-- Cada pedazo sale hacia un lado distinto (repartidos en círculo, con
		-- un poco de azar), hacia arriba, y girando.
		local angulo = (i / Config.Pedazos + azar:NextNumber(-0.05, 0.05)) * 2 * math.pi
		local distancia = Config.DistanciaPedazos * azar:NextNumber(0.6, 1)
		local destino = objeto.Position
			+ Vector3.new(math.cos(angulo) * distancia, azar:NextNumber(1, 3), math.sin(angulo) * distancia)
		local giro = CFrame.Angles(azar:NextNumber(-3, 3), azar:NextNumber(-3, 3), azar:NextNumber(-3, 3))
		local vuelo = TweenService:Create(pedazo, info, {
			CFrame = CFrame.new(destino) * giro,
			Size = pedazo.Size * 0.5,
			Transparency = 1,
		})
		vuelo.Completed:Once(function()
			pedazo:Destroy()
		end)
		vuelo:Play()
	end
end

AvisoEfecto.OnClientEvent:Connect(function(tipo: any, objeto: any)
	if tipo == "Rompible" and typeof(objeto) == "Instance" and objeto:IsA("BasePart") then
		romper(objeto)
	end
end)
