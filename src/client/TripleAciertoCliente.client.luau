--!strict
-- TripleAciertoCliente
-- Lo que ve el jugador en el poder "MaxSpeed" (las tres pruebas de tiempo del
-- viejo "Triple acierto"): un dial redondo y violeta a la derecha, con la zona
-- marcada en dorado y una aguja que gira. Abajo, tres luces con el resultado.
-- Se aprieta con el mismo botón del poder (E, X del mando o PODER en el
-- celular): eso lo manda InterfazPoder. Aquí solo se dibuja; quien decide si
-- acertaste es el servidor (ControlTripleAcierto), que avisa por AvisoTriple.
-- La aguja se dibuja con el reloj del servidor (Reloj.ahora): así lo que ves
-- es lo mismo que juzga el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Dispositivo = require(script.Parent.Dispositivo)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.TripleAcierto
local Poder = ConfiguracionPoderes.MaxSpeed
local AvisoTriple = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoTriple") :: RemoteEvent

type Prueba = { Abre: number, Cierra: number, Centro: number, Ancho: number, Velocidad: number }

-- ── Pantalla ─────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "TripleAcierto"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Todo el conjunto (título, dial, luces), pegado al borde derecho.
local conjunto = Instance.new("Frame")
conjunto.Name = "Conjunto"
conjunto.AnchorPoint = Vector2.new(1, 0.5)
conjunto.Position = UDim2.new(1, -Estilo.Margen, Estilo.Altura, 0)
conjunto.Size = UDim2.fromOffset(Estilo.Tamano, Estilo.Tamano + 80)
conjunto.BackgroundTransparency = 1
conjunto.Visible = false
conjunto.Parent = pantalla

local titulo = ElementosInterfaz.crearTexto("Titulo", "TRIPLE ACIERTO", Estilo.TamanoTitulo, conjunto)
titulo.Size = UDim2.new(1, 40, 0, 24)
titulo.Position = UDim2.fromOffset(-20, 0)
titulo.TextColor3 = Poder.Color

local dial = Instance.new("Frame")
dial.Name = "Dial"
dial.Position = UDim2.fromOffset(0, 26)
dial.Size = UDim2.fromOffset(Estilo.Tamano, Estilo.Tamano)
dial.BackgroundColor3 = Estilo.ColorFondo
dial.BackgroundTransparency = Estilo.TransparenciaFondo
dial.Parent = conjunto
local redondo = Instance.new("UICorner")
redondo.CornerRadius = UDim.new(0.5, 0)
redondo.Parent = dial
local borde = Instance.new("UIStroke")
borde.Color = Poder.Color
borde.Thickness = 4
borde.Parent = dial

-- La zona: puntos dorados sobre el borde del dial (se rehacen en cada prueba).
local zona = Instance.new("Folder")
zona.Name = "Zona"
zona.Parent = dial

local radio = Estilo.Tamano / 2
local function dibujarZona(prueba: Prueba)
	zona:ClearAllChildren()
	local desde = prueba.Centro - prueba.Ancho / 2
	local pasos = math.max(1, math.floor(prueba.Ancho / Estilo.GradosPorPunto))
	for i = 0, pasos do
		local angulo = math.rad(desde + prueba.Ancho * i / pasos)
		local punto = Instance.new("Frame")
		punto.AnchorPoint = Vector2.new(0.5, 0.5)
		local r = radio - Estilo.TamanoPunto / 2 - 4
		-- Ángulo desde arriba en el sentido del reloj: x = sen, y = -cos.
		punto.Position = UDim2.fromOffset(radio + math.sin(angulo) * r, radio - math.cos(angulo) * r)
		punto.Size = UDim2.fromOffset(Estilo.TamanoPunto, Estilo.TamanoPunto)
		punto.BackgroundColor3 = Poder.ColorZona
		punto.BorderSizePixel = 0
		local esquinas = Instance.new("UICorner")
		esquinas.CornerRadius = UDim.new(0.5, 0)
		esquinas.Parent = punto
		punto.Parent = zona
	end
end

-- La aguja: una barra que sale del centro. AnchorPoint (0.5, 1) = gira desde
-- su punta de abajo, que está en el centro del dial.
local aguja = Instance.new("Frame")
aguja.Name = "Aguja"
aguja.AnchorPoint = Vector2.new(0.5, 1)
aguja.Position = UDim2.fromScale(0.5, 0.5)
aguja.Size = UDim2.fromOffset(Estilo.GrosorAguja, radio - 6)
aguja.BackgroundColor3 = ConfiguracionInterfaz.ColorTextoComun
aguja.BorderSizePixel = 0
aguja.ZIndex = 2
aguja.Parent = dial
local centro = Instance.new("Frame")
centro.AnchorPoint = Vector2.new(0.5, 0.5)
centro.Position = UDim2.fromScale(0.5, 0.5)
centro.Size = UDim2.fromOffset(14, 14)
centro.BackgroundColor3 = Poder.Color
centro.ZIndex = 3
centro.Parent = dial
local centroRedondo = Instance.new("UICorner")
centroRedondo.CornerRadius = UDim.new(0.5, 0)
centroRedondo.Parent = centro

-- El número de la prueba, en el centro, abajo de la aguja.
local numero = ElementosInterfaz.crearTexto("Numero", "", Estilo.TamanoTecla, dial)
numero.Position = UDim2.new(0, 0, 0.62, 0)
numero.Size = UDim2.new(1, 0, 0, 20)

-- Las tres luces.
local luces: { TextLabel? } = {}
for i = 1, #Poder.Pruebas do
	local luz = ElementosInterfaz.crearTexto("Luz" .. i, "•", Estilo.TamanoResultado, conjunto)
	luz.Size = UDim2.fromOffset(Estilo.Tamano / 3, 28)
	luz.Position = UDim2.fromOffset((i - 1) * Estilo.Tamano / 3, Estilo.Tamano + 28)
	table.insert(luces, luz)
end

local tecla = ElementosInterfaz.crearTexto(
	"Tecla",
	"",
	Estilo.TamanoTecla,
	conjunto
)
tecla.Size = UDim2.new(1, 40, 0, 20)
tecla.Position = UDim2.fromOffset(-20, Estilo.Tamano + 56)

-- ── Estado ───────────────────────────────────────────────────────────────────
local pruebas: { Prueba } = {}
local dibujada = 0
local finHasta = 0

local function reiniciarLuces()
	for _, luz in luces do
		if luz ~= nil then
			luz.Text = "•"
			luz.TextColor3 = Estilo.ColorPendiente
		end
	end
end

AvisoTriple.OnClientEvent:Connect(function(tipo: string, a: any, b: any)
	if tipo == "Empieza" and typeof(a) == "table" then
		pruebas = a
		dibujada = 0
		finHasta = 0
		reiniciarLuces()
		titulo.Text = "MAXSPEED"
		-- El botón según con qué se juega.
		tecla.Text = Dispositivo.elegir({ teclado = "E en la zona", mando = "X en la zona", tactil = "Toca PODER en la zona" })
		tecla.Visible = true
		conjunto.Visible = true
	elseif tipo == "Respuesta" and typeof(a) == "number" then
		local luz = luces[a]
		if luz ~= nil then
			local bien = b == "acierto"
			luz.Text = if bien then "✓" else "✗"
			luz.TextColor3 = if bien then Estilo.ColorAcierto else Estilo.ColorFallo
		end
	elseif tipo == "Fin" and typeof(a) == "number" then
		local textos = { [0] = "Sin turbo", "Turbo chico", "Turbo medio", "¡SÚPER TURBO!" }
		titulo.Text = string.format("%d/%d · %s", a, #Poder.Pruebas, textos[a] or "")
		tecla.Visible = false
		pruebas = {}
		finHasta = os.clock() + Estilo.DuracionFin
	end
end)

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
RunService.RenderStepped:Connect(function()
	if #pruebas == 0 then
		if conjunto.Visible and os.clock() > finHasta then
			conjunto.Visible = false
		end
		return
	end
	local ahora = Reloj.ahora()
	-- La prueba que toca: la abierta o la próxima por abrir.
	local actual = #pruebas
	for i, prueba in pruebas do
		if ahora <= prueba.Cierra then
			actual = i
			break
		end
	end
	local prueba = pruebas[actual]
	if dibujada ~= actual then
		dibujada = actual
		dibujarZona(prueba)
		numero.Text = string.format("%d de %d", actual, #pruebas)
	end
	local pasado = math.clamp(ahora - prueba.Abre, 0, prueba.Cierra - prueba.Abre)
	aguja.Rotation = (pasado * prueba.Velocidad) % 360
	-- Antes de abrir, la aguja espera un poco transparente.
	aguja.BackgroundTransparency = if ahora < prueba.Abre then 0.6 else 0
end)
