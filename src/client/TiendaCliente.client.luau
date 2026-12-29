--!strict
-- TiendaCliente
-- Las monedas y la tienda de skins, en la pantalla del jugador:
--   - arriba a la derecha, cuántas monedas tienes (y un aviso si esta vez no se
--     pueden guardar);
--   - en el lobby, el botón "Tienda" abre la lista de skins para comprar o poner.
-- Aquí no se decide nada: se piden las compras al servidor (ComprarSkin,
-- EquiparSkin) y se muestra lo que él publica en los atributos del jugador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionTienda = require(ReplicatedStorage.Compartido.ConfiguracionTienda)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local MiLugar = require(script.Parent.MiLugar)

local Estilo = ConfiguracionInterfaz.Tienda
local jugador = Players.LocalPlayer
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local ComprarSkin = Remotos:WaitForChild("ComprarSkin") :: RemoteEvent
local EquiparSkin = Remotos:WaitForChild("EquiparSkin") :: RemoteEvent
local ResultadoTienda = Remotos:WaitForChild("ResultadoTienda") :: RemoteEvent

local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Tienda"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local function redondear(objeto: GuiObject)
	local esquinas = Instance.new("UICorner")
	esquinas.Parent = objeto
end

local function boton(nombre: string, texto: string, tamano: UDim2, color: Color3, padre: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name = nombre
	b.Size = tamano
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.TextSize = Estilo.TamanoTexto
	b.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	b.Text = texto
	b.Parent = padre
	redondear(b)
	return b
end

-- ── Monedas y botón ──────────────────────────────────────────────────────────
local textoMonedas = ElementosInterfaz.crearTexto("Monedas", "", Estilo.TamanoTextoMonedas, pantalla)
textoMonedas.AnchorPoint = Vector2.new(1, 0)
textoMonedas.Position = UDim2.new(1, -20, 0, Estilo.ArribaMonedas)
textoMonedas.Size = UDim2.fromOffset(Estilo.AnchoMonedas, Estilo.AltoMonedas)
textoMonedas.TextXAlignment = Enum.TextXAlignment.Right
textoMonedas.TextColor3 = Estilo.ColorMonedas

local botonTienda = boton("AbrirTienda", "Tienda", UDim2.fromOffset(Estilo.AnchoMonedas, Estilo.AltoMonedas), Estilo.ColorBoton, pantalla)
botonTienda.AnchorPoint = Vector2.new(1, 0)
botonTienda.Position = UDim2.new(1, -20, 0, Estilo.ArribaMonedas + Estilo.AltoMonedas + 6)

-- ── Panel ────────────────────────────────────────────────────────────────────
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
-- Un poco arriba del centro, para no pisar el velocímetro de abajo.
panel.Position = UDim2.fromScale(0.5, Estilo.AlturaPanel)
-- El alto lo calcula Roblox según lo que hay adentro (AutomaticSize): antes se
-- calculaba a mano, faltaba contar el botón "Cerrar" y quedaba afuera del panel.
panel.Size = UDim2.fromOffset(Estilo.AnchoPanel, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Estilo.ColorPanel
panel.BackgroundTransparency = Estilo.TransparenciaPanel
panel.Visible = false
panel.Parent = pantalla
redondear(panel)
local bordePanel = Instance.new("UIStroke")
bordePanel.Color = Estilo.ColorBordePanel
bordePanel.Thickness = 2
bordePanel.Parent = panel
local relleno = Instance.new("UIPadding")
relleno.PaddingTop = UDim.new(0, Estilo.Relleno)
relleno.PaddingBottom = UDim.new(0, Estilo.Relleno)
relleno.Parent = panel

local lista = Instance.new("UIListLayout")
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
lista.Padding = UDim.new(0, 4)
lista.Parent = panel

local titulo = ElementosInterfaz.crearTexto("Titulo", "Tienda de skins", Estilo.TamanoTitulo, panel)
titulo.Size = UDim2.new(1, 0, 0, Estilo.TamanoTitulo + 14)
titulo.LayoutOrder = 0

-- La lista de skins se desplaza (con la rueda del mouse o el dedo): con 14
-- skins, el panel entero no entraba en una pantalla.
local desplazable = Instance.new("ScrollingFrame")
desplazable.Name = "Lista"
desplazable.LayoutOrder = 1
desplazable.Size = UDim2.new(1, 0, 0, Estilo.FilasVisibles * (Estilo.AltoFila + 4))
desplazable.BackgroundTransparency = 1
desplazable.BorderSizePixel = 0
desplazable.ScrollBarThickness = 6
-- El alto de lo que hay adentro lo calcula Roblox.
desplazable.AutomaticCanvasSize = Enum.AutomaticSize.Y
desplazable.CanvasSize = UDim2.new()
desplazable.ScrollingDirection = Enum.ScrollingDirection.Y
desplazable.Parent = panel
local listaDentro = Instance.new("UIListLayout")
listaDentro.SortOrder = Enum.SortOrder.LayoutOrder
listaDentro.HorizontalAlignment = Enum.HorizontalAlignment.Center
listaDentro.Padding = UDim.new(0, 4)
listaDentro.Parent = desplazable

-- Una fila: muestra de color, nombre y botón. Devuelve el botón para
-- actualizar su texto. Las filas tienen un fondo apenas más claro, para que se
-- vea qué botón va con qué nombre.
local function fila(orden: number, nombre: string, colores: ConfiguracionTienda.Colores?): TextButton
	local marco = Instance.new("Frame")
	marco.Name = "Fila" .. orden
	marco.LayoutOrder = orden
	marco.BackgroundColor3 = Estilo.ColorFila
	marco.BackgroundTransparency = Estilo.TransparenciaFila
	marco.Size = UDim2.new(1, -2 * Estilo.Relleno, 0, Estilo.AltoFila)
	marco.Parent = desplazable
	redondear(marco)
	local izquierda = 10
	if colores ~= nil then
		local muestra = Instance.new("Frame")
		muestra.AnchorPoint = Vector2.new(0, 0.5)
		muestra.Position = UDim2.new(0, 8, 0.5, 0)
		muestra.Size = UDim2.fromOffset(Estilo.TamanoMuestra, Estilo.TamanoMuestra)
		muestra.BackgroundColor3 = colores.Cuerpo
		muestra.Parent = marco
		redondear(muestra)
		-- Borde del color de la crin: así se ve la combinación de la skin.
		local borde = Instance.new("UIStroke")
		borde.Color = colores.Crin
		borde.Thickness = 3
		borde.Parent = muestra
		izquierda = Estilo.TamanoMuestra + 18
	end
	local etiqueta = ElementosInterfaz.crearTexto("Nombre", nombre, Estilo.TamanoTexto, marco)
	etiqueta.Position = UDim2.fromOffset(izquierda, 0)
	etiqueta.Size = UDim2.new(1, -(izquierda + Estilo.AnchoBotonFila + 10), 1, 0)
	etiqueta.TextXAlignment = Enum.TextXAlignment.Left
	-- Si no entra, termina en "…" en vez de meterse debajo del botón. (No se
	-- usa TextScaled: con la escala del celular, quedaba de otro tamaño que el
	-- resto de los textos.)
	etiqueta.TextTruncate = Enum.TextTruncate.AtEnd
	local b = boton("Accion", "", UDim2.new(0, Estilo.AnchoBotonFila, 1, -10), Estilo.ColorBoton, marco)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -5, 0.5, 0)
	return b
end

local botonSinSkin = fila(1, "Sin skin", nil)
botonSinSkin.Activated:Connect(function()
	EquiparSkin:FireServer("")
end)

local botones: { [string]: TextButton } = {}
for indice, id in ConfiguracionTienda.Orden do
	local skin = ConfiguracionTienda.Skins[id]
	local b = fila(indice + 1, skin.Nombre, skin.Colores)
	botones[id] = b
	b.Activated:Connect(function()
		-- Lo que hace el botón depende de si ya la tienes (lo publica el servidor).
		local compradas = jugador:GetAttribute("Skins")
		local tiene = typeof(compradas) == "string" and table.find(string.split(compradas, ","), id) ~= nil
		if tiene then
			EquiparSkin:FireServer(id)
		elseif skin.Exclusiva == nil then
			ComprarSkin:FireServer(id)
		end
		-- Una exclusiva que no tienes: el botón solo dice cómo se gana.
	end)
end

-- Lo que va debajo de la lista desplazable (que es la 1).
local filasTotales = 1
local mensaje = ElementosInterfaz.crearTexto("Mensaje", "", Estilo.TamanoTexto, panel)
mensaje.Size = UDim2.new(1, 0, 0, Estilo.AltoFila - 10)
mensaje.LayoutOrder = filasTotales + 1

local cerrar = boton("Cerrar", "Cerrar", UDim2.fromOffset(Estilo.AnchoBotonFila, Estilo.AltoMonedas + 6), Estilo.ColorBoton, panel)
cerrar.LayoutOrder = filasTotales + 2
-- Abierta desde el menú, la pantalla sube encima de él; al cerrar, baja.
local function cerrarPanel()
	panel.Visible = false
	pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
end
cerrar.Activated:Connect(cerrarPanel)
botonTienda.Activated:Connect(function()
	if panel.Visible then
		cerrarPanel()
	else
		panel.Visible = true
	end
end)
MiLugar.registrarPanel("Tienda", {
	abrir = function()
		pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.SobreMenu
		panel.Visible = true
	end,
	cerrar = cerrarPanel,
	abierto = function(): boolean
		return panel.Visible
	end,
})

-- ── Actualizar ───────────────────────────────────────────────────────────────
local function actualizar()
	local monedas = jugador:GetAttribute("Monedas")
	local guardables = jugador:GetAttribute("DatosGuardables")
	if typeof(monedas) ~= "number" then
		textoMonedas.Text = "Cargando monedas…"
	elseif guardables == false then
		textoMonedas.Text = "Monedas: " .. monedas .. " (no se guardan)"
		textoMonedas.TextColor3 = Estilo.ColorAvisoNoGuarda
	else
		textoMonedas.Text = "Monedas: " .. monedas
		textoMonedas.TextColor3 = Estilo.ColorMonedas
	end

	local compradas = jugador:GetAttribute("Skins")
	local tengo = if typeof(compradas) == "string" then string.split(compradas, ",") else {}
	local equipada = jugador:GetAttribute("SkinEquipada")
	for id, b in botones do
		if equipada == id then
			b.Text = "Puesta"
			b.BackgroundColor3 = Estilo.ColorBotonPuesta
		elseif table.find(tengo, id) ~= nil then
			b.Text = "Poner"
			b.BackgroundColor3 = Estilo.ColorBoton
		else
			local skin = ConfiguracionTienda.Skins[id]
			local exclusiva = skin.Exclusiva
			b.Text = if exclusiva ~= nil then exclusiva else "Comprar " .. skin.Precio
			b.BackgroundColor3 = if exclusiva ~= nil then Estilo.ColorBoton else Estilo.ColorBotonComprar
		end
	end
	botonSinSkin.Text = if equipada == nil then "Puesta" else "Poner"
	botonSinSkin.BackgroundColor3 = if equipada == nil then Estilo.ColorBotonPuesta else Estilo.ColorBoton
end

for _, atributo in { "Monedas", "Skins", "SkinEquipada", "DatosGuardables" } do
	jugador:GetAttributeChangedSignal(atributo):Connect(actualizar)
end
actualizar()

-- El botón está en el corral; la tienda se puede abrir también desde el
-- menú. Corriendo se cierra sola (una carrera ajena no la cierra).
local function alCambiarLugar()
	botonTienda.Visible = MiLugar.enLobby()
	if MiLugar.corriendo() then
		cerrarPanel()
	end
end
MiLugar.alCambiar(alCambiarLugar)
alCambiarLugar()

-- Mensajes del servidor ("Te faltan monedas", "¡Compraste Menta!").
local numeroMensaje = 0
ResultadoTienda.OnClientEvent:Connect(function(texto: any)
	if typeof(texto) ~= "string" then
		return
	end
	numeroMensaje += 1
	local este = numeroMensaje
	mensaje.Text = texto
	task.delay(Estilo.DuracionMensaje, function()
		if numeroMensaje == este then
			mensaje.Text = ""
		end
	end)
end)
