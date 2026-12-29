--!strict
-- ContadorFps
-- El contador de cuadros por segundo: un cartel chico arriba a la derecha,
-- también en carrera. Se prende y se apaga en el menú → OPCIONES →
-- "Cuadros por segundo" (FilasOpciones). Apagado al empezar.
-- (Antes vivía en el panel "Opciones" de arriba a la derecha, que se quitó.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionGraficos = require(ReplicatedStorage.Compartido.ConfiguracionGraficos)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local FilasOpciones = require(script.Parent.FilasOpciones)

local Estilo = ConfiguracionInterfaz.ContadorFps

local pantalla = Instance.new("ScreenGui")
pantalla.Name = "ContadorFps"
pantalla.ResetOnSpawn = false
-- Encima de todo lo de la carrera y del menú: es para mirar el rendimiento.
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.SobreMenu
pantalla.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
pantalla.Enabled = false
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local cartel = Instance.new("TextLabel")
cartel.Name = "Cartel"
cartel.AnchorPoint = Vector2.new(1, 0)
cartel.Position = UDim2.new(1, -Estilo.Margen, 0, Estilo.Margen)
cartel.Size = UDim2.fromOffset(Estilo.Ancho, Estilo.Alto)
cartel.BackgroundColor3 = Estilo.ColorFondo
cartel.BackgroundTransparency = Estilo.Transparencia
cartel.Font = Enum.Font.GothamBold
cartel.TextSize = Estilo.TamanoTexto
cartel.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
cartel.Text = ""
cartel.Parent = pantalla

FilasOpciones.alCambiar(function()
	pantalla.Enabled = FilasOpciones.contadorVisible()
end)

-- Se actualiza cada tanto (no cada cuadro: no hace falta y cuesta).
task.spawn(function()
	while true do
		if pantalla.Enabled then
			cartel.Text = tostring(math.round(CalidadGrafica.fps())) .. " fps"
		end
		task.wait(ConfiguracionGraficos.ContadorFps.Cada)
	end
end)
