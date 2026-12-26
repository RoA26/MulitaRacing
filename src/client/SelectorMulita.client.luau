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
	boton.AutoButtonColor = true
	boton.Text = ""
	boton.Parent = columna
	local esquinas = Instance.new("UICorner")
	esquinas.Parent = boton

	-- Muestra: el color del cuerpo con una franja del color de la manta (la marca
	-- que distingue a cada mulita en la pista).
	local muestra = Instance.new("Frame")
	muestra.Name = "Muestra"
	muestra.AnchorPoint = Vector2.new(0, 0.5)
	muestra.Position = UDim2.new(0, Estilo.MargenMuestra, 0.5, 0)
	muestra.Size = UDim2.fromOffset(Estilo.TamanoMuestra, Estilo.TamanoMuestra)
	muestra.BackgroundColor3 = modelo.Colores.Cuerpo
	muestra.Parent = boton
	local esquinasMuestra = Instance.new("UICorner")
	esquinasMuestra.CornerRadius = UDim.new(0, 6)
	esquinasMuestra.Parent = muestra
	local franja = Instance.new("Frame")
	franja.Name = "Manta"
	franja.AnchorPoint = Vector2.new(0.5, 0.5)
	franja.Position = UDim2.fromScale(0.5, 0.5)
	franja.Size = UDim2.new(1, 0, 0.36, 0)
	franja.BorderSizePixel = 0
	franja.BackgroundColor3 = modelo.ColorManta
	franja.Parent = muestra
	local bordeMuestra = Instance.new("UIStroke")
	bordeMuestra.Color = modelo.Colores.Crin
	bordeMuestra.Thickness = 2
	bordeMuestra.Parent = muestra

	-- El nombre va en su propio texto, a la derecha de la muestra. (Antes se
	-- dejaban espacios al principio del texto del botón, pero en pantallas
	-- chicas la muestra tapaba la primera letra.)
	local texto = ElementosInterfaz.crearTexto("Nombre", modelo.Nombre, Estilo.TamanoTexto, boton)
	local izquierda = Estilo.MargenMuestra * 2 + Estilo.TamanoMuestra
	texto.Position = UDim2.fromOffset(izquierda, 0)
	texto.Size = UDim2.new(1, -izquierda - Estilo.MargenMuestra, 1, 0)
	texto.TextXAlignment = Enum.TextXAlignment.Left
	-- Si no entra, termina en "…". (No se usa TextScaled: con la escala del
	-- celular, los textos achicados así quedaban de distinto tamaño que el resto.)
	texto.TextTruncate = Enum.TextTruncate.AtEnd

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
