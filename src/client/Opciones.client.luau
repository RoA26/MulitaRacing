--!strict
-- Opciones
-- El botón "Opciones" de arriba a la derecha. Al tocarlo se abre un panel chico
-- con tres filas; cada fila es un botón que cambia su opción al tocarla:
--   - Efectos: completos / reducidos (PreferenciasEfectos);
--   - Sonido: 100 % → 60 % → 30 % → apagado (PreferenciasSonido);
--   - Música: 100 % → 50 % → apagada.
-- Antes había un botón suelto solo para los efectos; juntar todo en un panel
-- evita llenar de botones la pantalla del celular.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local PreferenciasSonido = require(script.Parent.PreferenciasSonido)

local Estilo = ConfiguracionInterfaz.Opciones

local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Opciones"
pantalla.ResetOnSpawn = false
-- Por encima de la pantalla final, para poder cambiar el volumen siempre.
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.PantallaFinal + 1
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function crearBoton(nombre: string, color: Color3, transparencia: number, posicion: UDim2, padre: Instance): TextButton
	local boton = Instance.new("TextButton")
	boton.Name = nombre
	boton.AnchorPoint = Vector2.new(1, 0)
	boton.Position = posicion
	boton.Size = UDim2.fromOffset(Estilo.AnchoBoton, Estilo.AltoFila)
	boton.BackgroundColor3 = color
	boton.BackgroundTransparency = transparencia
	boton.Font = Enum.Font.GothamBold
	boton.TextSize = Estilo.TamanoTextoBoton
	boton.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	boton.Parent = padre
	local esquinas = Instance.new("UICorner")
	esquinas.Parent = boton
	return boton
end

local principal = crearBoton(
	"AbrirOpciones",
	Estilo.ColorBoton,
	Estilo.TransparenciaBoton,
	UDim2.new(1, -Estilo.MargenBoton, 0, Estilo.MargenBoton),
	pantalla
)
principal.Size = UDim2.fromOffset(Estilo.AnchoBoton, Estilo.AltoBoton)
principal.Text = "Opciones"

-- Las filas, debajo del botón. Arrancan escondidas.
local filas: { TextButton } = {}
local function fila(nombre: string, alTocar: () -> ()): TextButton
	local numero = #filas + 1
	local arriba = Estilo.MargenBoton + Estilo.AltoBoton + numero * Estilo.Separacion + (numero - 1) * Estilo.AltoFila
	local boton = crearBoton(nombre, Estilo.ColorFila, 0.1, UDim2.new(1, -Estilo.MargenBoton, 0, arriba), pantalla)
	boton.Visible = false
	-- Activated sirve con mouse, toque y mando.
	boton.Activated:Connect(alTocar)
	table.insert(filas, boton)
	return boton
end

local filaEfectos = fila("Efectos", PreferenciasEfectos.alternar)
local filaSonido = fila("Sonido", PreferenciasSonido.siguienteEfectos)
local filaMusica = fila("Musica", PreferenciasSonido.siguienteMusica)

local function porcentaje(valor: number): string
	return if valor <= 0 then "apagado" else tostring(math.round(valor * 100)) .. " %"
end

local function actualizar()
	filaEfectos.Text = if PreferenciasEfectos.reducidos() then "Efectos: reducidos" else "Efectos: completos"
	filaSonido.Text = "Sonido: " .. porcentaje(PreferenciasSonido.efectos())
	local musica = PreferenciasSonido.musica()
	filaMusica.Text = "Música: " .. (if musica <= 0 then "apagada" else porcentaje(musica))
end
actualizar()
PreferenciasEfectos.alCambiar(function()
	actualizar()
end)
PreferenciasSonido.alCambiar(actualizar)

principal.Activated:Connect(function()
	local abrir = not filas[1].Visible
	for _, boton in filas do
		boton.Visible = abrir
	end
	principal.Text = if abrir then "Cerrar opciones" else "Opciones"
end)
