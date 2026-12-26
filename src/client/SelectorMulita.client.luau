--!strict
-- SelectorMulita
-- En el lobby, una columna de botones a la izquierda para elegir mulita. Al
-- tocar uno se le pide al servidor (ElegirMulita); el servidor comprueba y
-- rearma la mulita. La elegida se marca leyendo el atributo "Modelo" de tu
-- mulita, que escribe el servidor (así se ve lo que de verdad quedó).
-- Solo aparece en el lobby: en carrera no se cambia de mulita.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local MiMulita = require(script.Parent.MiMulita)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.Selector
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local ElegirMulita = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ElegirMulita") :: RemoteEvent

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "SelectorMulita"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Carrera
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local columna = Instance.new("Frame")
columna.Name = "Columna"
columna.BackgroundTransparency = 1
columna.AnchorPoint = Vector2.new(0, 0.5)
columna.Position = UDim2.new(0, Estilo.Margen, 0.5, 0)
local cantidad = #ConfiguracionMulitas.Orden
columna.Size = UDim2.fromOffset(Estilo.AnchoBoton, Estilo.TamanoTitulo + 10 + cantidad * (Estilo.AltoBoton + Estilo.Separacion))
columna.Parent = pantalla

-- UIListLayout acomoda los hijos uno debajo del otro, sin calcular posiciones.
local lista = Instance.new("UIListLayout")
lista.Padding = UDim.new(0, Estilo.Separacion)
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.Parent = columna

local titulo = ElementosInterfaz.crearTexto("Titulo", "Elige tu mulita", Estilo.TamanoTitulo, columna)
titulo.Size = UDim2.new(1, 0, 0, Estilo.TamanoTitulo + 10)
titulo.LayoutOrder = 0

-- Un botón por modelo; guardamos su borde para marcar la elegida.
local bordes: { [string]: UIStroke } = {}
for orden, nombre in ConfiguracionMulitas.Orden do
	local modelo = ConfiguracionMulitas.Modelos[nombre]
	local boton = Instance.new("TextButton")
	boton.Name = nombre
	boton.LayoutOrder = orden
	boton.Size = UDim2.fromOffset(Estilo.AnchoBoton, Estilo.AltoBoton)
	boton.BackgroundColor3 = Estilo.ColorBoton
	boton.BackgroundTransparency = Estilo.TransparenciaBoton
	boton.Font = Enum.Font.GothamBold
	boton.TextSize = Estilo.TamanoTexto
	boton.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	boton.Text = "      " .. modelo.Nombre -- espacio para la muestra de color
	boton.TextXAlignment = Enum.TextXAlignment.Left
	boton.Parent = columna
	local esquinas = Instance.new("UICorner")
	esquinas.Parent = boton

	-- Muestra del color del cuerpo, con un borde del color de la crin.
	local muestra = Instance.new("Frame")
	muestra.Name = "Muestra"
	muestra.AnchorPoint = Vector2.new(0, 0.5)
	muestra.Position = UDim2.new(0, 8, 0.5, 0)
	muestra.Size = UDim2.fromOffset(Estilo.TamanoMuestra, Estilo.TamanoMuestra)
	muestra.BackgroundColor3 = modelo.Colores.Cuerpo
	muestra.Parent = boton
	local bordeMuestra = Instance.new("UIStroke")
	bordeMuestra.Color = modelo.Colores.Crin
	bordeMuestra.Thickness = 2
	bordeMuestra.Parent = muestra

	-- UIStroke dibuja un borde; se ve solo en la elegida.
	local borde = Instance.new("UIStroke")
	borde.Color = Estilo.ColorElegida
	borde.Thickness = Estilo.GrosorBorde
	borde.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borde.Enabled = false
	borde.Parent = boton
	bordes[nombre] = borde

	boton.Activated:Connect(function()
		ElegirMulita:FireServer(nombre)
	end)
end

RunService.RenderStepped:Connect(function()
	columna.Visible = EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Lobby
	local m = mulita
	local elegida = if m ~= nil then m:GetAttribute("Modelo") else nil
	for nombre, borde in bordes do
		borde.Enabled = nombre == elegida
	end
end)
