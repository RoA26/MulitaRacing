--!strict
-- DueloCliente
-- Lo que ve y aprieta el jugador en un duelo de tiempo:
--   - Q, botón B del mando o el botón DUELO (celular) pide duelo o se une;
--   - el aviso "¡DUELO!" con quiénes están;
--   - la combinación de flechas (▲ ▶ ▼ ◀), que se aprieta con las flechas,
--     WASD, la cruz del mando o los botones de flecha en el celular;
--   - el resultado.
-- Durante la cámara lenta la pantalla pierde un poco de color (despacio, sin
-- destellos; con efectos reducidos, no).
-- Cada tecla se manda al servidor, que es quien decide si vale.

local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ConfiguracionDuelo = require(ReplicatedStorage.Compartido.ConfiguracionDuelo)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

if not ConfiguracionDuelo.Activado then
	return
end

local C = ConfiguracionDuelo
local Estilo = ConfiguracionInterfaz.Duelo
local jugador = Players.LocalPlayer
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local PedirDuelo = Remotos:WaitForChild("PedirDuelo") :: RemoteEvent
local TeclaDuelo = Remotos:WaitForChild("TeclaDuelo") :: RemoteEvent
local AvisoDuelo = Remotos:WaitForChild("AvisoDuelo") :: RemoteEvent

-- Cómo se dibuja cada flecha. Triángulos: la letra GothamBold los tiene (las
-- flechas finas "↑" podrían salir como un cuadradito vacío).
local DIBUJO: { [string]: string } = { Arriba = "▲", Derecha = "▶", Abajo = "▼", Izquierda = "◀" }
-- Qué teclas son cada flecha.
local TECLAS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Up] = "Arriba",
	[Enum.KeyCode.W] = "Arriba",
	[Enum.KeyCode.DPadUp] = "Arriba",
	[Enum.KeyCode.Right] = "Derecha",
	[Enum.KeyCode.D] = "Derecha",
	[Enum.KeyCode.DPadRight] = "Derecha",
	[Enum.KeyCode.Down] = "Abajo",
	[Enum.KeyCode.S] = "Abajo",
	[Enum.KeyCode.DPadDown] = "Abajo",
	[Enum.KeyCode.Left] = "Izquierda",
	[Enum.KeyCode.A] = "Izquierda",
	[Enum.KeyCode.DPadLeft] = "Izquierda",
}

-- ── Pantalla ─────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Duelo"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local aviso = ElementosInterfaz.crearTexto("Aviso", "", Estilo.TamanoTextoAviso, pantalla)
aviso.AnchorPoint = Vector2.new(0.5, 0.5)
aviso.Position = UDim2.fromScale(0.5, Estilo.AlturaAviso)
aviso.Size = UDim2.fromOffset(Estilo.AnchoAviso, Estilo.TamanoTextoAviso + 10)
aviso.TextColor3 = Estilo.ColorAviso

local fila = Instance.new("Frame")
fila.Name = "Combinacion"
fila.AnchorPoint = Vector2.new(0.5, 0.5)
fila.Position = UDim2.fromScale(0.5, Estilo.AlturaCombinacion)
fila.Size = UDim2.fromOffset(
	C.LargoCombinacion * Estilo.TamanoFlecha + (C.LargoCombinacion - 1) * Estilo.SeparacionFlechas,
	Estilo.TamanoFlecha
)
fila.BackgroundTransparency = 1
fila.Visible = false
fila.Parent = pantalla
local orden = Instance.new("UIListLayout")
orden.FillDirection = Enum.FillDirection.Horizontal
orden.Padding = UDim.new(0, Estilo.SeparacionFlechas)
orden.SortOrder = Enum.SortOrder.LayoutOrder
orden.Parent = fila

local casillas: { TextLabel } = {}
for i = 1, C.LargoCombinacion do
	local casilla = ElementosInterfaz.crearTexto("Flecha" .. i, "", Estilo.TamanoTextoFlecha, fila)
	casilla.LayoutOrder = i
	casilla.Size = UDim2.fromOffset(Estilo.TamanoFlecha, Estilo.TamanoFlecha)
	casilla.BackgroundColor3 = Estilo.ColorFlecha
	casilla.BackgroundTransparency = 0.15
	local esquinas = Instance.new("UICorner")
	esquinas.Parent = casilla
	casillas[i] = casilla
end

-- ── Estado ───────────────────────────────────────────────────────────────────
local enCombinacion = false
local secuencia: { string } = {}
local aciertos = 0
local mensajeHasta = 0

local function pintar(fallo: boolean)
	for i, casilla in casillas do
		casilla.Text = DIBUJO[secuencia[i] or ""] or ""
		if i <= aciertos then
			casilla.BackgroundColor3 = Estilo.ColorAcierto
		elseif i == aciertos + 1 and fallo then
			casilla.BackgroundColor3 = Estilo.ColorError
		elseif i == aciertos + 1 and enCombinacion then
			casilla.BackgroundColor3 = Estilo.ColorSiguiente
		else
			casilla.BackgroundColor3 = Estilo.ColorFlecha
		end
	end
end

local function mostrar(texto: string, segundos: number)
	aviso.Text = texto
	mensajeHasta = os.clock() + segundos
end

-- ── Color de la cámara lenta ─────────────────────────────────────────────────
local filtro = Instance.new("ColorCorrectionEffect")
filtro.Name = "DueloLento"
filtro.Parent = Lighting
local info = TweenInfo.new(C.TiempoTransicion)
local lentoHasta = 0

-- ── Teclas ───────────────────────────────────────────────────────────────────
local function mandar(simbolo: string)
	if enCombinacion then
		TeclaDuelo:FireServer(simbolo)
	end
end

local function alTeclaCombinacion(_accion: string, estado: Enum.UserInputState, entrada: InputObject): Enum.ContextActionResult
	if estado == Enum.UserInputState.Begin then
		local simbolo = TECLAS[entrada.KeyCode]
		if simbolo ~= nil then
			mandar(simbolo)
		end
	end
	-- Sink: mientras dura la combinación, estas teclas no hacen otra cosa.
	return Enum.ContextActionResult.Sink
end

local function escucharFlechas(si: boolean)
	if si then
		local lista = {}
		for tecla in TECLAS do
			table.insert(lista, tecla)
		end
		ContextActionService:BindActionAtPriority(
			"CombinacionDuelo",
			alTeclaCombinacion,
			false,
			Enum.ContextActionPriority.High.Value,
			table.unpack(lista)
		)
	else
		ContextActionService:UnbindAction("CombinacionDuelo")
	end
end

-- Botones de flecha para el celular (solo durante la combinación).
local botonesTactiles: { TextButton } = {}
if ControlesTactiles.activos() then
	local simbolos = C.Simbolos
	local ancho = #simbolos * Estilo.TamanoBotonTactil + (#simbolos - 1) * Estilo.SeparacionFlechas
	for i, simbolo in simbolos do
		local b = Instance.new("TextButton")
		b.Name = "Tactil" .. simbolo
		b.AnchorPoint = Vector2.new(0, 0.5)
		b.Position = UDim2.new(0.5, -ancho / 2 + (i - 1) * (Estilo.TamanoBotonTactil + Estilo.SeparacionFlechas), Estilo.AlturaBotonesTactiles, 0)
		b.Size = UDim2.fromOffset(Estilo.TamanoBotonTactil, Estilo.TamanoBotonTactil)
		b.BackgroundColor3 = Estilo.ColorFlecha
		b.BackgroundTransparency = 0.2
		b.Font = Enum.Font.GothamBold
		b.TextSize = Estilo.TamanoTextoFlecha
		b.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
		b.Text = DIBUJO[simbolo]
		b.Visible = false
		local esquinas = Instance.new("UICorner")
		esquinas.Parent = b
		b.Parent = pantalla
		-- InputBegan responde apenas se apoya el dedo (Activated espera a que se
		-- levante, y en un duelo cada décima cuenta).
		b.InputBegan:Connect(function(entrada: InputObject)
			local tipo = entrada.UserInputType
			if tipo == Enum.UserInputType.Touch or tipo == Enum.UserInputType.MouseButton1 then
				mandar(simbolo)
			end
		end)
		table.insert(botonesTactiles, b)
	end
end

local function terminarCombinacion()
	enCombinacion = false
	escucharFlechas(false)
	for _, b in botonesTactiles do
		b.Visible = false
	end
end

-- ── Pedir duelo ──────────────────────────────────────────────────────────────
local function alPedir(_accion: string, estado: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	-- Fuera de carrera la tecla sigue de largo (Pass): el botón B del mando
	-- también sirve para salir de los menús, y no hay que quitárselo.
	if jugador:GetAttribute("Corriendo") ~= true then
		return Enum.ContextActionResult.Pass
	end
	if estado == Enum.UserInputState.Begin then
		PedirDuelo:FireServer()
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindAction("PedirDuelo", alPedir, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
ControlesTactiles.alTocar("Duelo", function()
	PedirDuelo:FireServer()
end)

-- ── Avisos del servidor ──────────────────────────────────────────────────────
AvisoDuelo.OnClientEvent:Connect(function(tipo: any, a: any, b: any, c: any, d: any)
	if tipo == "Empieza" then
		-- a = nombres de los que están, b = hasta cuándo se puede unir, c = fin.
		local nombres = if typeof(a) == "table" then a else {}
		local estoy = table.find(nombres, jugador.DisplayName) ~= nil or table.find(nombres, jugador.Name) ~= nil
		if estoy then
			mostrar("¡DUELO! Prepárate…", 1.5)
		else
			mostrar("¡DUELO! (" .. table.concat(nombres, ", ") .. ") · Aprieta DUELO para unirte", 1.2)
		end
		if typeof(c) == "number" then
			lentoHasta = c
		end
	elseif tipo == "Combinacion" and typeof(a) == "table" then
		secuencia = a
		aciertos = 0
		enCombinacion = true
		fila.Visible = true
		escucharFlechas(true)
		for _, boton in botonesTactiles do
			boton.Visible = true
		end
		pintar(false)
		mostrar("¡Aprieta las flechas en orden!", 1)
	elseif tipo == "Tecla" then
		-- a = "acierto" o "error", b = aciertos.
		aciertos = if typeof(b) == "number" then b else aciertos
		if a == "error" then
			pintar(true)
			terminarCombinacion()
		else
			pintar(false)
			if aciertos >= #secuencia then
				terminarCombinacion()
			end
		end
	elseif tipo == "Resultado" then
		-- a = nombre del ganador (o nil), b = aciertos, c = empate, d = nadie se
		-- unió.
		terminarCombinacion()
		task.delay(0.6, function()
			if not enCombinacion then
				fila.Visible = false
			end
		end)
		if d == true then
			mostrar("Nadie se unió al duelo: se anula y recuperas la estamina", C.TiempoMensaje)
		elseif c == true then
			mostrar("Empate en el duelo: se anula", C.TiempoMensaje)
		elseif typeof(a) ~= "string" then
			mostrar("Nadie acertó en el duelo", C.TiempoMensaje)
		elseif a == jugador.DisplayName or a == jugador.Name then
			mostrar("¡Ganaste el duelo! Turbo de " .. tostring(b) .. " aciertos", C.TiempoMensaje)
		else
			mostrar("Ganó el duelo " .. a .. " (" .. tostring(b) .. " aciertos)", C.TiempoMensaje)
		end
	end
end)

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
local lentoAntes = false
RunService.RenderStepped:Connect(function()
	if os.clock() > mensajeHasta then
		aviso.Text = ""
	end
	-- Tinte de la cámara lenta: entra y sale con una transición suave.
	local lento = Reloj.ahora() < lentoHasta and not PreferenciasEfectos.reducidos()
	if lento ~= lentoAntes then
		lentoAntes = lento
		TweenService:Create(filtro, info, { Saturation = if lento then C.Desaturacion else 0 }):Play()
	end
	-- Fuera de carrera no queda nada a medias.
	if jugador:GetAttribute("Corriendo") ~= true and enCombinacion then
		terminarCombinacion()
		fila.Visible = false
	end
end)
