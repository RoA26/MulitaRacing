--!strict
-- VistaAvatar
-- El avatar de un corredor con su mula, para mostrarlo en la pantalla (las
-- franjas de GO BEYOND, el letrero del final y el menú).
--
-- Dos formas:
--   - ventana(): un ViewportFrame (una "ventanita" que dibuja objetos 3D)
--     con una copia quieta del carromula: la mula, la carreta y el conductor
--     tal como están en ese momento. Se copia UNA vez, sin scripts, sin
--     partículas ni sonidos, y todo anclado: no se mueve ni gasta física.
--     Quien la pide la destruye al terminar (con la copia adentro).
--   - foto(): la foto de la cara del jugador que da Roblox, o la inicial de
--     una IA en un recuadro. Es lo que se usa en calidad baja y en las
--     tarjetas chicas: una imagen cuesta mucho menos que una ventana 3D.
--
-- Si la ventana está girada (las franjas van torcidas), su cámara se gira lo
-- mismo al revés: así el avatar sale derecho dentro de la franja torcida.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local EstiloRecortes = require(script.Parent.EstiloRecortes)

local Estilo = ConfiguracionInterfaz.Duelo
local Colores = EstiloRecortes.Colores

local VistaAvatar = {}

-- Lo que NO se copia: nada que se mueva solo, suene o brille.
local QUITAR = {
	"LuaSourceContainer", -- scripts de cualquier tipo
	"ParticleEmitter",
	"Trail",
	"Beam",
	"Sound",
	"AudioPlayer",
	"AudioEmitter",
	"Light",
	"Constraint",
	"BillboardGui",
	"SurfaceGui",
	"Fire",
	"Smoke",
	"Sparkles",
}

local function sobra(objeto: Instance): boolean
	for _, clase in QUITAR do
		if objeto:IsA(clase) then
			return true
		end
	end
	return false
end

-- La mulita de un corredor, si está en este cliente (con StreamingEnabled
-- puede no haber llegado una que está lejos).
function VistaAvatar.mulita(nombre: string?): BasePart?
	if nombre == nil then
		return nil
	end
	local carpeta = Workspace:FindFirstChild("Mulitas")
	local m = if carpeta ~= nil then carpeta:FindFirstChild(nombre) else nil
	return if m ~= nil and m:IsA("BasePart") then m else nil
end

-- Una copia quieta del carromula (o nil si no se pudo).
function VistaAvatar.copiar(mulita: BasePart): BasePart?
	-- Archivable = false impide copiar; se prende un instante.
	local antes = mulita.Archivable
	mulita.Archivable = true
	local bien, resultado = pcall(function(): BasePart?
		return mulita:Clone()
	end)
	mulita.Archivable = antes
	local copia: BasePart? = if bien then resultado else nil
	if copia == nil then
		return nil
	end
	for _, d in copia:GetDescendants() do
		if sobra(d) then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	copia.Anchored = true
	return copia
end

-- Una ventana 3D con el carromula de "mulita", vista de frente y de costado.
-- "giro": los grados que está girada la ventana (o algún padre suyo).
function VistaAvatar.ventana(mulita: BasePart, giro: number, padre: Instance?): ViewportFrame?
	local copia = VistaAvatar.copiar(mulita)
	if copia == nil then
		return nil
	end
	local vista = Instance.new("ViewportFrame")
	vista.Name = "Avatar"
	vista.BackgroundTransparency = 1
	vista.Size = UDim2.fromScale(1, 1)
	vista.Ambient = Color3.fromRGB(170, 170, 170)
	vista.LightColor = Color3.fromRGB(255, 255, 255)
	vista.LightDirection = Vector3.new(-1, -1, -0.5)
	local camara = Instance.new("Camera")
	camara.FieldOfView = Estilo.CampoVisual
	local base = copia.CFrame
	local desde = base:PointToWorldSpace(Estilo.CamaraAvatar)
	local hacia = base:PointToWorldSpace(Estilo.MiraAvatar)
	-- El giro al revés alrededor del eje de la cámara (Rotation de Roblox va
	-- en el sentido del reloj; la cámara se rueda igual para compensarlo).
	camara.CFrame = CFrame.lookAt(desde, hacia) * CFrame.Angles(0, 0, math.rad(giro))
	camara.Parent = vista
	vista.CurrentCamera = camara
	copia.Parent = vista
	vista.Parent = padre
	return vista
end

-- Una silueta: la misma ventana, toda negra (para el letrero del final).
function VistaAvatar.silueta(vista: GuiObject)
	if vista:IsA("ViewportFrame") then
		vista.ImageColor3 = Colores.Negro
		vista.Ambient = Color3.new(0, 0, 0)
		vista.LightColor = Color3.new(0, 0, 0)
	elseif vista:IsA("ImageLabel") then
		vista.ImageColor3 = Colores.Negro
	end
end

-- La foto de la cara de un jugador, o la inicial de una IA.
function VistaAvatar.foto(userId: number?, nombre: string, padre: Instance?): GuiObject
	if userId ~= nil and userId > 0 then
		local imagen = Instance.new("ImageLabel")
		imagen.Name = "Foto"
		imagen.BackgroundTransparency = 1
		imagen.Size = UDim2.fromScale(1, 1)
		imagen.ScaleType = Enum.ScaleType.Fit
		imagen.Parent = padre
		-- GetUserThumbnailAsync espera la respuesta de Roblox: en otro hilo,
		-- para no frenar a quien la pidió.
		task.spawn(function()
			local bien, url = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
			end)
			if bien and imagen.Parent ~= nil then
				imagen.Image = url
			end
		end)
		return imagen
	end
	local inicial = EstiloRecortes.texto("Inicial", string.upper(string.sub(nombre, 1, 1)), Colores.Blanco, padre)
	inicial.Name = "Foto"
	EstiloRecortes.borde(inicial, Colores.Negro, 2, true)
	return inicial
end

return VistaAvatar
