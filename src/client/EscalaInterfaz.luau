--!strict
-- EscalaInterfaz
-- Achica la interfaz en pantallas bajas (un celular apaisado tiene unos 360-430
-- puntos de alto; una computadora, 700 o más).
--
-- La interfaz está diseñada en puntos fijos para una pantalla de al menos
-- AltoReferencia de alto. Un UIScale dentro de la ScreenGui la achica entera,
-- con letras y todo, para que entre igual en el celular. Lo bueno de ponerlo en
-- la ScreenGui: lo que está pegado a un borde (por ejemplo, con Position
-- (1, -20, 0, 20)) sigue pegado a ese borde, porque Roblox hace como si la
-- pantalla fuera más grande y después la achica.
--
-- Nunca agranda (Maxima = 1): en una pantalla grande queda como fue diseñada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)

local Escala = ConfiguracionInterfaz.Escala

local EscalaInterfaz = {}

local escalas: { UIScale } = {}

-- La escala para una pantalla de "alto" puntos.
local function calcular(alto: number): number
	return math.clamp(alto / Escala.AltoReferencia, Escala.Minima, Escala.Maxima)
end

local function actualizar()
	local camara = Workspace.CurrentCamera
	if camara == nil then
		return
	end
	local valor = calcular(camara.ViewportSize.Y)
	for _, escala in escalas do
		escala.Scale = valor
	end
end

-- La escala de ahora (para quien necesite hacer cuentas en puntos de pantalla).
function EscalaInterfaz.valor(): number
	local camara = Workspace.CurrentCamera
	return if camara ~= nil then calcular(camara.ViewportSize.Y) else 1
end

-- Le pone la escala a una ScreenGui.
function EscalaInterfaz.aplicar(pantalla: ScreenGui)
	local escala = Instance.new("UIScale")
	escala.Name = "EscalaCelular"
	escala.Parent = pantalla
	table.insert(escalas, escala)
	actualizar()
end

-- El tamaño de la pantalla cambia al girar el celular o al cambiar el tamaño de
-- la ventana; y la cámara misma puede cambiar.
local conexion: RBXScriptConnection? = nil
local function vigilarCamara()
	if conexion ~= nil then
		conexion:Disconnect()
		conexion = nil
	end
	local camara = Workspace.CurrentCamera
	if camara ~= nil then
		conexion = camara:GetPropertyChangedSignal("ViewportSize"):Connect(actualizar)
	end
	actualizar()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(vigilarCamara)
vigilarCamara()

return EscalaInterfaz
