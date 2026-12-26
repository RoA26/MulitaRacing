--!strict
-- Velocimetro
-- Un velocímetro circular abajo al centro: un arco de rayitas que se encienden
-- según la velocidad, con el número en el medio. La barra de estamina
-- (GalopeCliente) se dibuja adentro, en el mismo centro.
-- Las rayitas que solo se alcanzan con turbo se pintan de otro color: así se ve
-- de un vistazo cuánto te está dando el galope.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local MiMulita = require(script.Parent.MiMulita)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.Velocimetro
local Manejo = ConfiguracionMulita.Manejo

-- Velocidad que llena todo el velocímetro: la máxima con un galope perfecto.
-- La calculamos en vez de escribirla, para que siga bien si cambian esos números.
local velocidadTope = Manejo.VelocidadMaxima + ConfiguracionMulita.Galope.Perfecto.VelocidadExtra

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- ── Construir ───────────────────────────────────────────────────────────────

local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Velocimetro"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Velocimetro

-- Posición en pantalla a "x, y" píxeles del centro del velocímetro.
local function posicionDesdeCentro(x: number, y: number): UDim2
	return UDim2.new(0.5, x, 1, -Estilo.CentroDesdeAbajo + y)
end

local fondo = Instance.new("Frame")
fondo.Name = "Fondo"
fondo.AnchorPoint = Vector2.new(0.5, 0.5)
fondo.Position = posicionDesdeCentro(0, 0)
fondo.Size = UDim2.fromOffset(Estilo.DiametroFondo, Estilo.DiametroFondo)
fondo.BackgroundColor3 = Estilo.ColorFondo
fondo.BackgroundTransparency = Estilo.TransparenciaFondo
fondo.BorderSizePixel = 0
fondo.Parent = pantalla
local esquinas = Instance.new("UICorner")
esquinas.CornerRadius = UDim.new(0.5, 0)
esquinas.Parent = fondo

-- Las rayitas, repartidas en un arco. El ángulo 0 es arriba; el arco va de
-- -135° (abajo a la izquierda) a +135° (abajo a la derecha).
local segmentos: { Frame } = {}
for i = 0, Estilo.Segmentos - 1 do
	local angulo = -Estilo.AnguloTotal / 2 + i * Estilo.AnguloTotal / (Estilo.Segmentos - 1)
	local radianes = math.rad(angulo)
	-- En pantalla, Y crece hacia abajo: por eso "arriba" es -cos.
	local x = math.sin(radianes) * Estilo.Radio
	local y = -math.cos(radianes) * Estilo.Radio

	local rayita = Instance.new("Frame")
	rayita.Name = "Segmento" .. i
	rayita.AnchorPoint = Vector2.new(0.5, 0.5)
	rayita.Position = posicionDesdeCentro(x, y)
	rayita.Size = UDim2.fromOffset(Estilo.AnchoSegmento, Estilo.LargoSegmento)
	-- Rotation gira el marco (en grados) para que cada rayita apunte al centro.
	rayita.Rotation = angulo
	rayita.BackgroundColor3 = Estilo.ColorApagado
	rayita.BorderSizePixel = 0
	rayita.Parent = pantalla
	table.insert(segmentos, rayita)
end

local textoVelocidad = Instance.new("TextLabel")
textoVelocidad.Name = "Velocidad"
textoVelocidad.AnchorPoint = Vector2.new(0.5, 0.5)
textoVelocidad.Position = posicionDesdeCentro(0, Estilo.DesplazamientoTexto)
textoVelocidad.Size = UDim2.fromOffset(Estilo.DiametroFondo, Estilo.AltoTextoVelocidad)
textoVelocidad.BackgroundTransparency = 1
textoVelocidad.Font = Enum.Font.GothamBold
textoVelocidad.TextSize = Estilo.TamanoTextoVelocidad
textoVelocidad.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
textoVelocidad.Text = "0"
textoVelocidad.Parent = pantalla

pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- ── Dibujar cada cuadro ─────────────────────────────────────────────────────

RunService.RenderStepped:Connect(function()
	local m = mulita
	local velocidad = 0
	if m ~= nil then
		local v = m.AssemblyLinearVelocity
		velocidad = Vector3.new(v.X, 0, v.Z).Magnitude
	end
	textoVelocidad.Text = tostring(math.floor(velocidad))

	-- Cuántas rayitas encender (redondeando al más cercano).
	local encendidas = math.floor(velocidad / velocidadTope * #segmentos + 0.5)
	for indice, rayita in segmentos do
		-- Velocidad que representa esta rayita.
		local velocidadRayita = indice / #segmentos * velocidadTope
		if indice > encendidas then
			rayita.BackgroundColor3 = Estilo.ColorApagado
		elseif velocidadRayita > Manejo.VelocidadMaxima then
			rayita.BackgroundColor3 = Estilo.ColorTurbo
		else
			rayita.BackgroundColor3 = Estilo.ColorNormal
		end
	end
end)
