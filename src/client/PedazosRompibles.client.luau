--!strict
-- PedazosRompibles
-- Cuando el servidor avisa que se rompió un objeto del escenario (AvisoEfecto
-- "Rompible"), dibuja unos pedazos que salen volando hacia afuera y hacia
-- arriba y se desvanecen. Los pedazos existen solo en esta computadora:
--   - no tienen física (están anclados y se mueven con Tweens), así que no
--     pueden empujar a ninguna mulita ni trabar a nadie;
--   - se borran solos al terminar, así no se acumulan.
-- Los que tienen el atributo "Vuela" (barriles, llantas y conos del Óvalo) no
-- se rompen: salen volando enteros, dando vueltas, en la dirección de la
-- mulita que los chocó. También son de esta computadora y sin física.
-- (El ruido lo hace SonidosCarrera.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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

-- Sale volando entero: una copia del objeto que sigue un tiro (avanza, sube,
-- cae con la gravedad) mientras gira, y se desvanece al final.
local function volar(objeto: BasePart, mulita: BasePart?)
	local V = Config.Vuelo
	local copia = objeto:Clone()
	-- El servidor ya lo escondió (Transparency 1): la copia se ve.
	copia.Transparency = 0
	copia.Anchored = true
	copia.CanCollide = false
	copia.CanQuery = false
	copia.CanTouch = false
	copia.Parent = Workspace.CurrentCamera

	-- Hacia dónde: hacia donde iba la mulita (o hacia afuera de ella si
	-- estaba casi quieta), con un poco de azar.
	local direccion = Vector3.new(azar:NextNumber(-1, 1), 0, azar:NextNumber(-1, 1))
	if mulita ~= nil then
		local v = mulita.AssemblyLinearVelocity
		local plana = Vector3.new(v.X, 0, v.Z)
		if plana.Magnitude > 5 then
			direccion = plana.Unit + direccion * 0.35
		else
			local lejos = objeto.Position - mulita.Position
			direccion = Vector3.new(lejos.X, 0, lejos.Z) + direccion * 0.35
		end
	end
	if direccion.Magnitude < 0.01 then
		direccion = Vector3.xAxis
	end
	local velocidad = direccion.Unit * V.Velocidad * azar:NextNumber(0.8, 1.1) + Vector3.new(0, V.Subida * azar:NextNumber(0.8, 1.1), 0)
	local eje = Vector3.new(azar:NextNumber(-1, 1), azar:NextNumber(-1, 1), azar:NextNumber(-1, 1))
	if eje.Magnitude < 0.01 then
		eje = Vector3.yAxis
	end
	eje = eje.Unit
	local posicion = copia.Position
	local giro = copia.CFrame.Rotation
	local tiempo = 0
	local conexion: RBXScriptConnection? = nil
	conexion = RunService.RenderStepped:Connect(function(dt: number)
		tiempo += dt
		velocidad -= Vector3.new(0, V.Gravedad * dt, 0)
		posicion += velocidad * dt
		giro = CFrame.fromAxisAngle(eje, V.Giro * 2 * math.pi * dt) * giro
		copia.CFrame = CFrame.new(posicion) * giro
		-- El último tercio se va desvaneciendo.
		copia.Transparency = math.clamp((tiempo / V.Duracion - 0.66) * 3, 0, 1)
		if tiempo >= V.Duracion then
			if conexion ~= nil then
				conexion:Disconnect()
			end
			copia:Destroy()
		end
	end)
end

AvisoEfecto.OnClientEvent:Connect(function(tipo: any, objeto: any, mulita: any)
	if tipo == "Rompible" and typeof(objeto) == "Instance" and objeto:IsA("BasePart") then
		if objeto:GetAttribute("Vuela") == true then
			volar(objeto, if typeof(mulita) == "Instance" and mulita:IsA("BasePart") then mulita else nil)
		else
			romper(objeto)
		end
	end
end)
