--!strict
-- PanelProgreso
-- En el lobby, el botón "Misiones" abre un panel con:
--   - las misiones de hoy y cómo va cada una;
--   - la tabla de mejores tiempos de cada pista (botones para elegir la pista)
--     y tu récord en esa pista.
-- Y en cualquier momento, un aviso arriba cuando cumples una misión o bates tu
-- récord.
-- Aquí no se decide nada: todo lo calcula el servidor y lo publica en atributos
-- (Misiones y Records del jugador, MejoresTiempos de EstadoPartida).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConfiguracionProgreso = require(ReplicatedStorage.Compartido.ConfiguracionProgreso)
local Formato = require(ReplicatedStorage.Compartido.Formato)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local MiLugar = require(script.Parent.MiLugar)

local Estilo = ConfiguracionInterfaz.Tienda
local Propio = ConfiguracionInterfaz.Progreso
local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local AvisoProgreso = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoProgreso") :: RemoteEvent

local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Progreso"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local function redondear(objeto: GuiObject)
	local esquinas = Instance.new("UICorner")
	esquinas.Parent = objeto
end

local function boton(nombre: string, texto: string, tamano: UDim2, padre: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name = nombre
	b.Size = tamano
	b.BackgroundColor3 = Estilo.ColorBoton
	b.Font = Enum.Font.GothamBold
	b.TextSize = Estilo.TamanoTexto
	b.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	b.Text = texto
	b.Parent = padre
	redondear(b)
	return b
end

-- Convierte el texto JSON de un atributo en tabla (o nil si no hay o está roto).
local function leerJSON(texto: any): any
	if typeof(texto) ~= "string" then
		return nil
	end
	local ok, tabla = pcall(function()
		return HttpService:JSONDecode(texto)
	end)
	return if ok then tabla else nil
end

-- ── Botón (debajo del de la tienda) ──────────────────────────────────────────
local abrir = boton("AbrirProgreso", "Misiones", UDim2.fromOffset(Estilo.AnchoMonedas, Estilo.AltoMonedas), pantalla)
abrir.AnchorPoint = Vector2.new(1, 0)
abrir.Position = UDim2.new(1, -20, 0, Estilo.ArribaMonedas + 2 * (Estilo.AltoMonedas + 6))

-- ── Panel ────────────────────────────────────────────────────────────────────
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, Estilo.AlturaPanel)
panel.Size = UDim2.fromOffset(Estilo.AnchoPanel, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Estilo.ColorPanel
panel.BackgroundTransparency = Estilo.TransparenciaPanel
panel.Visible = false
panel.Parent = pantalla
redondear(panel)
local borde = Instance.new("UIStroke")
borde.Color = Estilo.ColorBordePanel
borde.Thickness = 2
borde.Parent = panel
local relleno = Instance.new("UIPadding")
relleno.PaddingTop = UDim.new(0, Estilo.Relleno)
relleno.PaddingBottom = UDim.new(0, Estilo.Relleno)
relleno.PaddingLeft = UDim.new(0, Estilo.Relleno)
relleno.PaddingRight = UDim.new(0, Estilo.Relleno)
relleno.Parent = panel
local lista = Instance.new("UIListLayout")
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
lista.Padding = UDim.new(0, 4)
lista.Parent = panel

local orden = 0
local function siguiente(): number
	orden += 1
	return orden
end

local function titulo(texto: string): TextLabel
	local t = ElementosInterfaz.crearTexto("Titulo", texto, Estilo.TamanoTexto + 4, panel)
	t.Size = UDim2.new(1, 0, 0, Propio.AltoFila + 4)
	t.LayoutOrder = siguiente()
	return t
end

-- Una fila con texto a la izquierda y a la derecha.
type Fila = { marco: Frame, izquierda: TextLabel, derecha: TextLabel }
local function fila(): Fila
	local marco = Instance.new("Frame")
	marco.Name = "Fila"
	marco.LayoutOrder = siguiente()
	marco.BackgroundColor3 = Estilo.ColorFila
	marco.BackgroundTransparency = Estilo.TransparenciaFila
	marco.Size = UDim2.new(1, 0, 0, Propio.AltoFila)
	marco.Parent = panel
	redondear(marco)
	local izquierda = ElementosInterfaz.crearTexto("Izquierda", "", Estilo.TamanoTexto, marco)
	izquierda.Position = UDim2.fromOffset(8, 0)
	izquierda.Size = UDim2.new(0.68, -8, 1, 0)
	izquierda.TextXAlignment = Enum.TextXAlignment.Left
	izquierda.TextTruncate = Enum.TextTruncate.AtEnd
	local derecha = ElementosInterfaz.crearTexto("Derecha", "", Estilo.TamanoTexto, marco)
	derecha.AnchorPoint = Vector2.new(1, 0)
	derecha.Position = UDim2.new(1, -8, 0, 0)
	derecha.Size = UDim2.new(0.32, 0, 1, 0)
	derecha.TextXAlignment = Enum.TextXAlignment.Right
	return { marco = marco, izquierda = izquierda, derecha = derecha }
end

-- Misiones de hoy.
titulo("Misiones de hoy")
local filasMisiones: { Fila } = {}
for i = 1, 3 do
	filasMisiones[i] = fila()
end

-- Mejores tiempos: botones de pista y la tabla.
titulo("Mejores tiempos")
local barra = Instance.new("Frame")
barra.Name = "Pistas"
barra.LayoutOrder = siguiente()
barra.BackgroundTransparency = 1
barra.Size = UDim2.new(1, 0, 0, Estilo.AltoMonedas)
barra.Parent = panel
local ordenBarra = Instance.new("UIListLayout")
ordenBarra.FillDirection = Enum.FillDirection.Horizontal
ordenBarra.HorizontalAlignment = Enum.HorizontalAlignment.Center
ordenBarra.Padding = UDim.new(0, 6)
ordenBarra.Parent = barra

local pistaElegida = ConfiguracionPista.Pistas[1].Nombre
local botonesPista: { [string]: TextButton } = {}
local filasTabla: { Fila } = {}
local filaRecord: Fila

local actualizar: () -> ()

for _, pista in ConfiguracionPista.Pistas do
	local b = boton("Pista", pista.Nombre, UDim2.fromOffset(Propio.AnchoBotonPista, Estilo.AltoMonedas), barra)
	-- Con 4 o más pistas no entran todos a lo ancho: se reparten el espacio.
	b.Size = UDim2.new(1 / #ConfiguracionPista.Pistas, -6, 1, 0)
	botonesPista[pista.Nombre] = b
	b.Activated:Connect(function()
		pistaElegida = pista.Nombre
		actualizar()
	end)
end
for i = 1, ConfiguracionProgreso.TamanoTabla do
	filasTabla[i] = fila()
end
filaRecord = fila()

local cerrar = boton("Cerrar", "Cerrar", UDim2.fromOffset(Estilo.AnchoBotonFila, Estilo.AltoMonedas + 6), panel)
cerrar.LayoutOrder = siguiente()
-- Abierto desde el menú, la pantalla sube encima de él; al cerrar, baja.
local function cerrarPanel()
	panel.Visible = false
	pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
end
cerrar.Activated:Connect(cerrarPanel)
abrir.Activated:Connect(function()
	if panel.Visible then
		cerrarPanel()
	else
		panel.Visible = true
	end
end)
MiLugar.registrarPanel("Misiones", {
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
function actualizar()
	local misiones = leerJSON(jugador:GetAttribute("Misiones")) or {}
	for i, f in filasMisiones do
		local m = misiones[i]
		if typeof(m) == "table" and typeof(m.Texto) == "string" then
			-- El premio va a la derecha: a la izquierda no entraba con los textos
			-- largos ("Termina 2 carreras en el Glaciar").
			f.izquierda.Text = m.Texto
			if m.Cumplida == true then
				f.derecha.Text = "¡Cumplida!"
				f.derecha.TextColor3 = Propio.ColorCumplida
			else
				f.derecha.Text = tostring(m.Progreso) .. "/" .. tostring(m.Meta) .. " · +" .. tostring(m.Premio)
				f.derecha.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
			end
		else
			f.izquierda.Text = if i == 1 then "Cargando…" else ""
			f.derecha.Text = ""
		end
	end

	for nombre, b in botonesPista do
		b.BackgroundColor3 = if nombre == pistaElegida then Propio.ColorPistaElegida else Estilo.ColorBoton
	end
	local tablas = leerJSON(EstadoPartida:GetAttribute("MejoresTiempos")) or {}
	local tabla = tablas[pistaElegida]
	for i, f in filasTabla do
		local entrada = if typeof(tabla) == "table" then tabla[i] else nil
		if typeof(entrada) == "table" and typeof(entrada.Tiempo) == "number" then
			local nombre = tostring(entrada.Nombre)
			f.izquierda.Text = i .. ". " .. nombre
			f.derecha.Text = Formato.tiempo(entrada.Tiempo)
			local mio = nombre == jugador.DisplayName or nombre == jugador.Name
			f.izquierda.TextColor3 = if mio then Propio.ColorMio else ConfiguracionInterfaz.ColorTextoComun
		else
			f.izquierda.Text = if i == 1 then "Todavía no hay tiempos" else ""
			f.izquierda.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
			f.derecha.Text = ""
		end
		-- Las filas vacías no se muestran (el panel se achica solo).
		f.marco.Visible = i == 1 or f.izquierda.Text ~= ""
	end
	local records = leerJSON(jugador:GetAttribute("Records")) or {}
	local mio = records[pistaElegida]
	filaRecord.izquierda.Text = "Tu récord en " .. pistaElegida
	filaRecord.izquierda.TextColor3 = Propio.ColorMio
	filaRecord.derecha.Text = if typeof(mio) == "number" then Formato.tiempo(mio) else "—"
end

jugador:GetAttributeChangedSignal("Misiones"):Connect(actualizar)
jugador:GetAttributeChangedSignal("Records"):Connect(actualizar)
EstadoPartida:GetAttributeChangedSignal("MejoresTiempos"):Connect(actualizar)
actualizar()

-- Como la tienda: el botón en el corral, el panel también desde el menú;
-- corriendo se cierra solo.
local function alCambiarLugar()
	abrir.Visible = MiLugar.enLobby()
	if MiLugar.corriendo() then
		cerrarPanel()
	end
end
MiLugar.alCambiar(alCambiarLugar)
alCambiarLugar()

-- ── Avisos ───────────────────────────────────────────────────────────────────
local aviso = ElementosInterfaz.crearTexto("Aviso", "", Propio.TamanoTextoAviso, pantalla)
aviso.AnchorPoint = Vector2.new(0.5, 0.5)
aviso.Position = UDim2.fromScale(0.5, Propio.AlturaAviso)
aviso.Size = UDim2.fromOffset(Estilo.AnchoPanel * 1.5, Propio.TamanoTextoAviso + 10)
aviso.TextColor3 = Propio.ColorMio

local numeroAviso = 0
AvisoProgreso.OnClientEvent:Connect(function(tipo: any, a: any, b: any)
	local texto: string
	if tipo == "Record" and typeof(a) == "string" and typeof(b) == "number" then
		texto = "¡Nuevo récord en " .. a .. "! " .. Formato.tiempo(b)
	elseif tipo == "Mision" and typeof(a) == "string" then
		texto = "Misión cumplida: " .. a .. " (+" .. tostring(b) .. " monedas)"
	else
		return
	end
	numeroAviso += 1
	local este = numeroAviso
	aviso.Text = texto
	task.delay(Propio.DuracionAviso, function()
		if numeroAviso == este then
			aviso.Text = ""
		end
	end)
end)
