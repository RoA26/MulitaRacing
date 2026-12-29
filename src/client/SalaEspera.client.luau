--!strict
-- SalaEspera
-- El panel de la sala de espera (el lobby), abajo a la derecha:
--   - quién va a correr (los jugadores, con una marca si están listos) y
--     cuántas IA llenan los lugares que sobran;
--   - "¡Listo!" (si todos lo aprietan, la cuenta se acorta) e "Invitar"
--     (la invitación oficial de Roblox a tus amigos);
--   - la votación de pista y la de modo (carrera suelta o copa);
--   - con una copa en curso, en vez de las votaciones, la tabla de la copa.
-- Todo lo decide el servidor (ServicioSala y ServicioCopa): aquí se piden las
-- cosas y se dibuja lo que él publica. Durante la carrera no se ve.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local ConfiguracionCopa = require(ReplicatedStorage.Compartido.ConfiguracionCopa)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local MiLugar = require(script.Parent.MiLugar)
local Formato = require(ReplicatedStorage.Compartido.Formato)

local Estilo = ConfiguracionInterfaz.Sala
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local VotarModo = Remotos:WaitForChild("VotarModo") :: RemoteEvent
local AccionSala = Remotos:WaitForChild("AccionSala") :: RemoteEvent
local jugador = Players.LocalPlayer

local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "SalaEspera"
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

-- ── Piezas ───────────────────────────────────────────────────────────────────

local function texto(nombre: string, orden: number, alto: number, tamano: number, padre: Instance): TextLabel
	local t = ElementosInterfaz.crearTexto(nombre, "", tamano, padre)
	t.Size = UDim2.new(1, 0, 0, alto)
	t.LayoutOrder = orden
	t.TextTruncate = Enum.TextTruncate.AtEnd
	return t
end

-- Una fila horizontal (para poner botones uno al lado del otro).
local function fila(nombre: string, orden: number, alto: number): Frame
	local f = Instance.new("Frame")
	f.Name = nombre
	f.LayoutOrder = orden
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, alto)
	f.Parent = caja
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, Estilo.Separacion)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = f
	return f
end

-- Un botón; "fraccion" es qué parte del ancho de la fila ocupa.
local function boton(nombre: string, padre: Instance, orden: number, fraccion: number, alto: number, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = nombre
	b.LayoutOrder = orden
	b.Size = UDim2.new(fraccion, -Estilo.Separacion, 0, alto)
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.TextSize = Estilo.TamanoTexto
	b.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	b.TextStrokeTransparency = 0
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.Parent = padre
	local e = Instance.new("UICorner")
	e.Parent = b
	local borde = Instance.new("UIStroke")
	borde.Name = "Borde"
	borde.Color = Estilo.ColorElegido
	borde.Thickness = 3
	borde.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borde.Enabled = false
	borde.Parent = b
	return b
end

local function marcar(b: TextButton, elegido: boolean)
	(b:FindFirstChild("Borde") :: UIStroke).Enabled = elegido
end

-- ── Quién corre ──────────────────────────────────────────────────────────────

local titulo = texto("Titulo", 0, Estilo.TamanoTitulo + 8, Estilo.TamanoTitulo, caja)

-- Los nombres en dos columnas (8 personas entran en 4 filas).
local grilla = Instance.new("Frame")
grilla.Name = "Corredores"
grilla.LayoutOrder = 1
grilla.BackgroundTransparency = 1
grilla.Size = UDim2.new(1, 0, 0, 0)
grilla.AutomaticSize = Enum.AutomaticSize.Y
grilla.Parent = caja
local disposicion = Instance.new("UIGridLayout")
disposicion.CellSize = UDim2.new(0.5, -4, 0, Estilo.AltoNombre)
disposicion.CellPadding = UDim2.fromOffset(4, 2)
disposicion.SortOrder = Enum.SortOrder.LayoutOrder
disposicion.Parent = grilla
local nombres: { TextLabel } = {}
for i = 1, 8 do
	local t = ElementosInterfaz.crearTexto("Corredor" .. i, "", Estilo.TamanoNombres, grilla)
	t.LayoutOrder = i
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextTruncate = Enum.TextTruncate.AtEnd
	nombres[i] = t
end
local textoIA = texto("IA", 2, Estilo.AltoNombre, Estilo.TamanoNombres, caja)

-- ── Listo e invitar ──────────────────────────────────────────────────────────

local filaAcciones = fila("Acciones", 3, Estilo.AltoBoton)
local botonListo = boton("Listo", filaAcciones, 1, 0.5, Estilo.AltoBoton, Estilo.ColorBotonListo)
local botonInvitar = boton("Invitar", filaAcciones, 2, 0.5, Estilo.AltoBoton, Estilo.ColorBotonInvitar)
botonInvitar.Text = "Invitar amigos"
botonInvitar.Visible = false

-- ¡ME APUNTO! / ME SALGO: el servidor decide si vale (ver ServicioSala).
botonListo.Activated:Connect(function()
	AccionSala:FireServer("Responder", if jugador:GetAttribute("Respuesta") == "Va" then "NoVa" else "Va")
end)

-- ¿Puede invitar desde este dispositivo? Lo dice Roblox (puede variar según
-- la plataforma o la cuenta); si no puede, el botón no aparece.
local function puedeInvitar(): boolean
	local bien, puede = pcall(function()
		return SocialService:CanSendGameInviteAsync(jugador)
	end)
	return bien and puede == true
end
task.spawn(function()
	botonInvitar.Visible = puedeInvitar()
end)
botonInvitar.Activated:Connect(function()
	if puedeInvitar() then
		SocialService:PromptGameInvite(jugador)
	end
end)

-- ── Votación de pista ────────────────────────────────────────────────────────

local tituloPista = texto("TituloPista", 4, Estilo.AltoNombre, Estilo.TamanoNombres, caja)
tituloPista.Text = "Vota la pista"
local filasPista = { fila("Pistas1", 5, Estilo.AltoBotonPista), fila("Pistas2", 6, Estilo.AltoBotonPista) }
local botonesPista: { [string]: TextButton } = {}
-- Las pistas, repartidas en dos filas: la primera mitad arriba (con 5, dos
-- arriba y tres abajo). Cada botón ocupa su parte de la fila.
local mitadPistas = math.floor(#ConfiguracionPista.Pistas / 2)
for i, pista in ConfiguracionPista.Pistas do
	local nombre = pista.Nombre
	local arriba = i <= mitadPistas
	local enFila = if arriba then mitadPistas else #ConfiguracionPista.Pistas - mitadPistas
	local b = boton(nombre, filasPista[if arriba then 1 else 2], i, 1 / enFila, Estilo.AltoBotonPista, Estilo.ColorBoton)
	b.Activated:Connect(function()
		AccionSala:FireServer("Pista", nombre)
	end)
	botonesPista[nombre] = b
end

-- ── Votación de modo ─────────────────────────────────────────────────────────

local filaModo = fila("Modo", 7, Estilo.AltoBoton)
local botonCarrera = boton("Carrera", filaModo, 1, 0.5, Estilo.AltoBoton, Estilo.ColorBoton)
local botonCopa = boton("Copa", filaModo, 2, 0.5, Estilo.AltoBoton, Estilo.ColorBoton)
botonCarrera.Activated:Connect(function()
	VotarModo:FireServer("Carrera")
end)
botonCopa.Activated:Connect(function()
	VotarModo:FireServer("Copa")
end)

-- ── Tabla de la copa ─────────────────────────────────────────────────────────

local tituloCopa = texto("TituloCopa", 9, Estilo.TamanoTitulo + 8, Estilo.TamanoTitulo, caja)
local filasCopa: { Frame } = {}
for i = 1, Estilo.MaximoFilas do
	local f = Instance.new("Frame")
	f.Name = "FilaCopa" .. i
	f.LayoutOrder = 10 + i
	f.Size = UDim2.new(1, 0, 0, Estilo.AltoFila)
	f.BackgroundColor3 = Estilo.ColorFilaMia
	f.BackgroundTransparency = 1
	f.Parent = caja
	local e = Instance.new("UICorner")
	e.CornerRadius = UDim.new(0, 6)
	e.Parent = f
	local function columna(nombre: string, x: number, ancho: number, alineacion: Enum.TextXAlignment)
		local t = ElementosInterfaz.crearTexto(nombre, "", Estilo.TamanoTexto, f)
		t.Position = UDim2.new(x, 0, 0, 0)
		t.Size = UDim2.new(ancho, 0, 1, 0)
		t.TextXAlignment = alineacion
		t.TextTruncate = Enum.TextTruncate.AtEnd
	end
	columna("Puesto", 0, 0.14, Enum.TextXAlignment.Center)
	columna("Nombre", 0.15, 0.5, Enum.TextXAlignment.Left)
	columna("Puntos", 0.65, 0.18, Enum.TextXAlignment.Right)
	columna("Nuevos", 0.84, 0.16, Enum.TextXAlignment.Right)
	filasCopa[i] = f
end

local function celda(f: Frame, nombre: string): TextLabel
	return f:FindFirstChild(nombre) :: TextLabel
end

-- ── Leer lo que publica el servidor ──────────────────────────────────────────

type FilaCopa = { Nombre: string, Puntos: number, Ultimos: number, Presente: boolean }
type Copa = { Carrera: number, Hechas: number, Total: number, Tabla: { FilaCopa } }

local function leerJSON(atributo: string): any
	local crudo = EstadoPartida:GetAttribute(atributo)
	if typeof(crudo) ~= "string" then
		return nil
	end
	local bien, datos = pcall(function()
		return HttpService:JSONDecode(crudo)
	end)
	return if bien then datos else nil
end

local function leerCopa(): Copa?
	local datos = leerJSON("Copa")
	if typeof(datos) ~= "table" or typeof(datos.Carrera) ~= "number" or typeof(datos.Tabla) ~= "table" then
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

local function numero(atributo: string): number
	local v = EstadoPartida:GetAttribute(atributo)
	return if typeof(v) == "number" then v else 0
end

-- ── Dibujar ──────────────────────────────────────────────────────────────────

local function actualizar()
	-- En el corral, sin correr: también mientras otros corren (se vota y se
	-- apunta para la próxima).
	caja.Visible = MiLugar.enLobby()
	if not caja.Visible then
		return
	end
	local copa = leerCopa()

	-- Quién corre (los primeros 8; con más, corren primero los que corrieron
	-- menos, lo decide el servidor).
	local personas = Players:GetPlayers()
	table.sort(personas, function(a: Player, b: Player): boolean
		return a.DisplayName < b.DisplayName
	end)
	for i, t in nombres do
		local p = personas[i]
		t.Visible = p ~= nil
		if p ~= nil then
			local listo = p:GetAttribute("Respuesta") == "Va"
			t.Text = (if listo then "✓ " else "· ") .. p.DisplayName
			t.TextColor3 = if listo then Estilo.ColorListo else ConfiguracionInterfaz.ColorTextoComun
		end
	end
	titulo.Text = string.format("Sala de espera · se apuntaron %d de %d", numero("Apuntados"), numero("EnLobby"))
	local ia = numero("CantidadIA")
	textoIA.Text = if ia > 0 then string.format("+ %d mulitas IA llenan los lugares", ia) else "Sin IA: todos los lugares son de personas"

	local listo = jugador:GetAttribute("Respuesta") == "Va"
	botonListo.Text = if listo then "¡VAS! · Me salgo" else "¡Me apunto!"
	marcar(botonListo, listo)

	-- Votaciones (sin copa en curso) o tabla de la copa.
	local votar = copa == nil
	tituloPista.Visible = votar
	for _, f in filasPista do
		f.Visible = votar
	end
	filaModo.Visible = votar and ConfiguracionCopa.Activada
	tituloCopa.Visible = not votar
	for _, f in filasCopa do
		f.Visible = false
	end

	if copa == nil then
		local votos = leerJSON("VotosPista")
		local miPista = jugador:GetAttribute("VotoPista")
		for nombre, b in botonesPista do
			local n = if typeof(votos) == "table" and typeof(votos[nombre]) == "number" then votos[nombre] else 0
			b.Text = if n > 0 then string.format("%s (%d)", nombre, n) else nombre
			marcar(b, miPista == nombre)
		end
		local voto = jugador:GetAttribute("VotoModo")
		botonCarrera.Text = string.format("Carrera (%d)", numero("VotosCarrera"))
		botonCopa.Text = string.format("Copa x%d (%d)", ConfiguracionCopa.Carreras, numero("VotosCopa"))
		marcar(botonCarrera, voto ~= "Copa")
		marcar(botonCopa, voto == "Copa")
		return
	end

	tituloCopa.Text = string.format("Copa · carrera %d de %d", copa.Carrera, copa.Total)
	local miNombre = jugador.DisplayName
	for i, f in filasCopa do
		local datos = copa.Tabla[i]
		f.Visible = datos ~= nil
		if datos == nil then
			continue
		end
		f.BackgroundTransparency = if datos.Nombre == miNombre then Estilo.TransparenciaFilaMia else 1
		celda(f, "Puesto").Text = Formato.ordinal(i)
		local nombre = celda(f, "Nombre")
		nombre.Text = if datos.Presente then datos.Nombre else datos.Nombre .. " (se fue)"
		nombre.TextColor3 = if datos.Presente then ConfiguracionInterfaz.ColorTextoComun else Estilo.ColorAusente
		celda(f, "Puntos").Text = tostring(datos.Puntos)
		local nuevos = celda(f, "Nuevos")
		nuevos.Text = if copa.Hechas > 0 and datos.Ultimos > 0 then "+" .. datos.Ultimos else ""
		nuevos.TextColor3 = Estilo.ColorPuntosNuevos
	end
end

EstadoPartida.AttributeChanged:Connect(actualizar)
-- Los atributos de cada jugador (listo, votos) también cambian lo que se ve.
local function seguirJugador(p: Player)
	p.AttributeChanged:Connect(actualizar)
end
Players.PlayerAdded:Connect(function(p: Player)
	seguirJugador(p)
	actualizar()
end)
Players.PlayerRemoving:Connect(function()
	task.defer(actualizar)
end)
for _, p in Players:GetPlayers() do
	seguirJugador(p)
end
actualizar()
