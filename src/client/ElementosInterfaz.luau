--!strict
-- ElementosInterfaz
-- Piezas de pantalla que usan varios scripts del cliente, para que todas se
-- vean igual y no repetir el mismo código en cada uno.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)

local ElementosInterfaz = {}

-- Un texto con el estilo común: letra gruesa, blanco con contorno negro (se lee
-- sobre cualquier fondo) y sin fondo propio.
function ElementosInterfaz.crearTexto(nombre: string, texto: string, tamanoLetra: number, padre: Instance): TextLabel
	local etiqueta = Instance.new("TextLabel")
	etiqueta.Name = nombre
	etiqueta.BackgroundTransparency = 1
	etiqueta.Font = Enum.Font.GothamBold
	etiqueta.TextSize = tamanoLetra
	etiqueta.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	etiqueta.TextStrokeTransparency = 0
	etiqueta.Text = texto
	etiqueta.Parent = padre
	return etiqueta
end

return ElementosInterfaz
