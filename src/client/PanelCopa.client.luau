--!strict
-- PanelCopa
-- En el lobby, abajo a la derecha:
--   - sin copa en curso: la votación. Dos botones, "Carrera suelta" y "Copa",
--     con cuántos votó cada uno. El voto se le pide al servidor (VotarModo);
--     el elegido se marca leyendo el atributo "VotoModo" que escribe él.
--   - con una copa en curso: la tabla de la copa (puesto, nombre, puntos y
--     lo que sumó en la última carrera), leída del atributo "Copa".
-- Durante la carrera no se ve. El servidor decide todo (ServicioCopa).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCopa = require(ReplicatedStorage.Compartido.ConfiguracionCopa)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local Formato = require(ReplicatedStorage.Compartido.Formato)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)

local Estilo = ConfiguracionInterfaz.Copa
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local VotarModo = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("VotarModo") :: RemoteEvent
local jugador = Players.LocalPlayer

local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "PanelCopa"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Carrera
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local caja = Instance.new("Frame")
caja.Name = "Caja"
caja.AnchorPoint = Vector2.new(1, 1)
caja.Position = UDim2.new(1, -Estilo.Margen, 1, -Estilo.Margen)
caja.Size = UDim2.fromOffset(Estilo.Ancho, 0)
-- El alto se ajusta solo a lo que haya adentro.
caja.AutomaticSize = Enum.AutomaticSize.Y
caja.BackgroundColor3 = Estilo.ColorFondo
caja.BackgroundTransparency = Estilo.TransparenciaFondo
caja.Parent = pantalla
local esquinas = Instance.new("UICorner")
esquinas.Parent = caja
local relleno = Instance.new("UIPadding")
for _, lado in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
	(relleno :: any)[lado] = UDim.new(0, 8)
end
relleno.Parent = caja
local lista = Instance.new("UIListLayout")
lista.Padding = UDim.new(0, Estilo.Separacion)
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.Parent = caja

local titulo = ElementosInterfaz.crearTexto("Titulo", "", Estilo.TamanoTitulo, caja)
titulo.Size = UDim2.new(1, 0, 0, Estilo.TamanoTitulo + 8)
titulo.LayoutOrder = 0

-- ── Votación ─────────────────────────────────────────────────────────────────

local function botonVoto(voto: string, orden: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = voto
	b.LayoutOrder = orden
	b.Size = UDim2.new(1, 0, 0, Estilo.AltoBoton)
	b.BackgroundColor3 = Estilo.ColorBoton
	b.Font = Enum.Font.GothamBold
	b.TextSize = Estilo.TamanoTexto
	b.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	b.TextStrokeTransparency = 0
	b.Parent = caja
	local e = Instance.new("UICorner")
	e.Parent = b
	local borde = Instance.new("UIStroke")
	borde.Name = "Borde"
	borde.Color = Estilo.ColorElegido
	borde.Thickness = 3
	borde.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borde.Parent = b
	b.Activated:Connect(function()
		VotarModo:FireServer(voto)
	end)
	return b
end

local botonCarrera = botonVoto("Carrera", 1)
local botonCopa = botonVoto("Copa", 2)

-- ── Tabla ────────────────────────────────────────────────────────────────────

local filas: { Frame } = {}
for i = 1, Estilo.MaximoFilas do
	local fila = Instance.new("Frame")
	fila.Name = "Fila" .. i
	fila.LayoutOrder = 10 + i
	fila.Size = UDim2.new(1, 0, 0, Estilo.AltoFila)
	fila.BackgroundColor3 = Estilo.ColorFilaMia
	fila.BackgroundTransparency = 1
	fila.Parent = caja
	local e = Instance.new("UICorner")
	e.CornerRadius = UDim.new(0, 6)
	e.Parent = fila
	local function columna(nombre: string, x: number, ancho: number, alineacion: Enum.TextXAlignment)
		local t = ElementosInterfaz.crearTexto(nombre, "", Estilo.TamanoTexto, fila)
		t.Position = UDim2.new(x, 0, 0, 0)
		t.Size = UDim2.new(ancho, 0, 1, 0)
		t.TextXAlignment = alineacion
		t.TextTruncate = Enum.TextTruncate.AtEnd
	end
	columna("Puesto", 0, 0.14, Enum.TextXAlignment.Center)
	columna("Nombre", 0.15, 0.5, Enum.TextXAlignment.Left)
	columna("Puntos", 0.65, 0.18, Enum.TextXAlignment.Right)
	columna("Nuevos", 0.84, 0.16, Enum.TextXAlignment.Right)
	filas[i] = fila
end

local function texto(fila: Frame, nombre: string): TextLabel
	return fila:FindFirstChild(nombre) :: TextLabel
end

-- La copa que publica el servidor, revisada (puede no haber).
type FilaCopa = { Nombre: string, Puntos: number, Ultimos: number, Presente: boolean }
type Copa = { Carrera: number, Hechas: number, Total: number, Tabla: { FilaCopa } }

local function leerCopa(): Copa?
	local crudo = EstadoPartida:GetAttribute("Copa")
	if typeof(crudo) ~= "string" then
		return nil
	end
	local bien, datos = pcall(function()
		return HttpService:JSONDecode(crudo)
	end)
	if not bien or typeof(datos) ~= "table" or typeof(datos.Carrera) ~= "number" or typeof(datos.Tabla) ~= "table" then
		return nil
	end
	local tabla: { FilaCopa } = {}
	for _, f in datos.Tabla do
		if typeof(f) == "table" and typeof(f.Nombre) == "string" and typeof(f.Puntos) == "number" then
			table.insert(tabla, {
				Nombre = f.Nombre,
				Puntos = f.Puntos,
				Ultimos = if typeof(f.Ultimos) == "number" then f.Ultimos else 0,
				Presente = f.Presente ~= false,
			})
		end
	end
	return {
		Carrera = datos.Carrera,
		Hechas = if typeof(datos.Hechas) == "number" then datos.Hechas else 0,
		Total = if typeof(datos.Total) == "number" then datos.Total else ConfiguracionCopa.Carreras,
		Tabla = tabla,
	}
end

local function numero(nombre: string): number
	local v = EstadoPartida:GetAttribute(nombre)
	return if typeof(v) == "number" then v else 0
end

local function actualizar()
	local fase = EstadoPartida:GetAttribute("Fase")
	local copa = leerCopa()
	-- Solo en el lobby. Sin copa y con la copa apagada, no hay nada que votar.
	caja.Visible = fase == Nombres.Fases.Lobby and (copa ~= nil or ConfiguracionCopa.Activada)
	if not caja.Visible then
		return
	end

	if copa == nil then
		titulo.Text = "¿Qué corremos?"
		local voto = jugador:GetAttribute("VotoModo")
		botonCarrera.Visible = true
		botonCopa.Visible = true
		botonCarrera.Text = string.format("Carrera suelta (%d)", numero("VotosCarrera"))
		botonCopa.Text = string.format("Copa: %d pistas (%d)", ConfiguracionCopa.Carreras, numero("VotosCopa"))
		;(botonCarrera:FindFirstChild("Borde") :: UIStroke).Enabled = voto ~= "Copa"
		;(botonCopa:FindFirstChild("Borde") :: UIStroke).Enabled = voto == "Copa"
		for _, fila in filas do
			fila.Visible = false
		end
		return
	end

	botonCarrera.Visible = false
	botonCopa.Visible = false
	titulo.Text = string.format("Copa · carrera %d de %d", copa.Carrera, copa.Total)
	local miNombre = jugador.DisplayName
	for i, fila in filas do
		local f = copa.Tabla[i]
		fila.Visible = f ~= nil
		if f == nil then
			continue
		end
		local mia = f.Nombre == miNombre
		fila.BackgroundTransparency = if mia then Estilo.TransparenciaFilaMia else 1
		texto(fila, "Puesto").Text = Formato.ordinal(i)
		local nombre = texto(fila, "Nombre")
		nombre.Text = if f.Presente then f.Nombre else f.Nombre .. " (se fue)"
		nombre.TextColor3 = if f.Presente then ConfiguracionInterfaz.ColorTextoComun else Estilo.ColorAusente
		texto(fila, "Puntos").Text = tostring(f.Puntos)
		local nuevos = texto(fila, "Nuevos")
		nuevos.Text = if copa.Hechas > 0 and f.Ultimos > 0 then "+" .. f.Ultimos else ""
		nuevos.TextColor3 = Estilo.ColorPuntosNuevos
	end
end

EstadoPartida.AttributeChanged:Connect(actualizar)
jugador:GetAttributeChangedSignal("VotoModo"):Connect(actualizar)
actualizar()
