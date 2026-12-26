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
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.Tienda
local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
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
local filasTotales = #ConfiguracionTienda.Orden + 1 -- + "sin skin"
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(Estilo.AnchoPanel, Estilo.TamanoTitulo + 20 + filasTotales * Estilo.AltoFila + Estilo.AltoFila)
panel.BackgroundColor3 = Estilo.ColorPanel
panel.BackgroundTransparency = Estilo.TransparenciaPanel
panel.Visible = false
panel.Parent = pantalla
redondear(panel)

local lista = Instance.new("UIListLayout")
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
lista.Parent = panel

local titulo = ElementosInterfaz.crearTexto("Titulo", "Tienda de skins", Estilo.TamanoTitulo, panel)
titulo.Size = UDim2.new(1, 0, 0, Estilo.TamanoTitulo + 20)
titulo.LayoutOrder = 0

-- Una fila: muestra de color, nombre y botón. Devuelve el botón para
-- actualizar su texto.
local function fila(orden: number, nombre: string, color: Color3?): TextButton
	local marco = Instance.new("Frame")
	marco.Name = "Fila" .. orden
	marco.LayoutOrder = orden
	marco.BackgroundTransparency = 1
	marco.Size = UDim2.new(1, -20, 0, Estilo.AltoFila)
	marco.Parent = panel
	if color ~= nil then
		local muestra = Instance.new("Frame")
		muestra.AnchorPoint = Vector2.new(0, 0.5)
		muestra.Position = UDim2.new(0, 4, 0.5, 0)
		muestra.Size = UDim2.fromOffset(Estilo.TamanoMuestra, Estilo.TamanoMuestra)
		muestra.BackgroundColor3 = color
		muestra.Parent = marco
		redondear(muestra)
	end
	local etiqueta = ElementosInterfaz.crearTexto("Nombre", nombre, Estilo.TamanoTexto, marco)
	etiqueta.Position = UDim2.fromOffset(Estilo.TamanoMuestra + 14, 0)
	etiqueta.Size = UDim2.new(1, -(Estilo.TamanoMuestra + 14 + Estilo.AnchoBotonFila), 1, 0)
	etiqueta.TextXAlignment = Enum.TextXAlignment.Left
	local b = boton("Accion", "", UDim2.new(0, Estilo.AnchoBotonFila, 1, -8), Estilo.ColorBoton, marco)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, 0, 0.5, 0)
	return b
end

local botonSinSkin = fila(1, "Sin skin (colores de tu mulita)", nil)
botonSinSkin.Activated:Connect(function()
	EquiparSkin:FireServer("")
end)

local botones: { [string]: TextButton } = {}
for indice, id in ConfiguracionTienda.Orden do
	local skin = ConfiguracionTienda.Skins[id]
	local b = fila(indice + 1, skin.Nombre, skin.Colores.Cuerpo)
	botones[id] = b
	b.Activated:Connect(function()
		-- Lo que hace el botón depende de si ya la tienes (lo publica el servidor).
		local compradas = jugador:GetAttribute("Skins")
		local tiene = typeof(compradas) == "string" and table.find(string.split(compradas, ","), id) ~= nil
		if tiene then
			EquiparSkin:FireServer(id)
		else
			ComprarSkin:FireServer(id)
		end
	end)
end

local mensaje = ElementosInterfaz.crearTexto("Mensaje", "", Estilo.TamanoTexto, panel)
mensaje.Size = UDim2.new(1, 0, 0, Estilo.AltoFila)
mensaje.LayoutOrder = filasTotales + 1

local cerrar = boton("Cerrar", "Cerrar", UDim2.fromOffset(Estilo.AnchoBotonFila, Estilo.AltoMonedas), Estilo.ColorBoton, panel)
cerrar.LayoutOrder = filasTotales + 2
cerrar.Activated:Connect(function()
	panel.Visible = false
end)
botonTienda.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)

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
			b.Text = "Comprar " .. ConfiguracionTienda.Skins[id].Precio
			b.BackgroundColor3 = Estilo.ColorBotonComprar
		end
	end
	botonSinSkin.Text = if equipada == nil then "Puesta" else "Poner"
	botonSinSkin.BackgroundColor3 = if equipada == nil then Estilo.ColorBotonPuesta else Estilo.ColorBoton
end

for _, atributo in { "Monedas", "Skins", "SkinEquipada", "DatosGuardables" } do
	jugador:GetAttributeChangedSignal(atributo):Connect(actualizar)
end
actualizar()

-- La tienda solo está en el lobby (en carrera se cierra sola).
local function alCambiarFase()
	local enLobby = EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Lobby
	botonTienda.Visible = enLobby
	if not enLobby then
		panel.Visible = false
	end
end
EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
alCambiarFase()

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
