--!strict
-- InterfazPoder
-- La parte de los poderes que vive en la pantalla del jugador:
--   - el recuadro con el poder que tienes (abajo a la derecha),
--   - la tecla E (o el botón X del mando) para usarlo,
--   - avisos cuando te tocan las pulgas, tienes o tienes la gorra,
--   - el giro de las cajas (solo adorno: girarlas en el servidor gastaría red).
-- Aquí no se decide nada: el servidor sabe qué poder tienes y si puedes usarlo.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local Dispositivo = require(script.Parent.Dispositivo)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local MiMulita = require(script.Parent.MiMulita)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.Poder
local UsarPoder = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("UsarPoder") :: RemoteEvent
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

-- Un peñón viene hacia ti (lo avisa el servidor): el cartel se ve un rato.
local avisoPenonHasta = 0
AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulitaAvisada: any)
	if tipo == "PenonAviso" and typeof(mulitaAvisada) == "Instance" and mulitaAvisada.Name == "Mulita_" .. tostring(Players.LocalPlayer.UserId) then
		avisoPenonHasta = os.clock() + ConfiguracionPoderes.Penon.DuracionCartelAviso
	end
end)

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- ── Pantalla ─────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "InterfazPoder"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local recuadro = Instance.new("Frame")
recuadro.Name = "Recuadro"
-- AnchorPoint (1, 1) = la esquina de abajo a la derecha del recuadro es la que
-- se coloca en Position; así queda pegado a esa esquina de la pantalla.
recuadro.AnchorPoint = Vector2.new(1, 1)
recuadro.Position = UDim2.new(1, -Estilo.Margen, 1, -Estilo.Margen)
-- En el celular, esa esquina es de los botones: el recuadro va encima de ellos.
if ControlesTactiles.activos() then
	recuadro.Position = UDim2.new(1, -Estilo.Margen, 1, -ControlesTactiles.altoOcupado())
end
recuadro.Size = UDim2.fromOffset(Estilo.Ancho, Estilo.Alto)
recuadro.BackgroundColor3 = Estilo.ColorFondo
recuadro.BackgroundTransparency = Estilo.TransparenciaFondo
recuadro.Visible = false
recuadro.Parent = pantalla
local esquinas = Instance.new("UICorner")
esquinas.Parent = recuadro

local textoNombre = ElementosInterfaz.crearTexto("Nombre", "", Estilo.TamanoTextoNombre, recuadro)
textoNombre.Size = UDim2.new(1, 0, 0.6, 0)
-- Los nombres largos ("La gorra del difunto Pupi", "Martillo del Trueno") no
-- entran a ese tamaño: la letra se achica sola hasta que entren, sin pasar
-- del tamaño normal.
textoNombre.TextScaled = true
local tamanoNombre = Instance.new("UITextSizeConstraint")
tamanoNombre.MaxTextSize = Estilo.TamanoTextoNombre
tamanoNombre.Parent = textoNombre
local margenNombre = Instance.new("UIPadding")
margenNombre.PaddingLeft = UDim.new(0, 8)
margenNombre.PaddingRight = UDim.new(0, 8)
margenNombre.PaddingTop = UDim.new(0, 4)
margenNombre.Parent = textoNombre
local textoTecla = ElementosInterfaz.crearTexto(
	"Tecla",
	"",
	Estilo.TamanoTextoTecla,
	recuadro
)
textoTecla.Position = UDim2.fromScale(0, 0.6)
textoTecla.Size = UDim2.new(1, 0, 0.4, 0)

local aviso = ElementosInterfaz.crearTexto("Aviso", "", Estilo.TamanoTextoAviso, pantalla)
aviso.AnchorPoint = Vector2.new(0.5, 0.5)
aviso.Position = UDim2.fromScale(0.5, Estilo.AlturaAviso)
aviso.Size = UDim2.fromOffset(Estilo.AnchoAviso, Estilo.AltoAviso)

-- Nombre visible de un poder ("Rebuzno" → "Rebuzno sónico").
local function nombreVisible(poder: string): string
	local datos = (ConfiguracionPoderes :: any)[poder]
	if typeof(datos) == "table" and typeof(datos.Nombre) == "string" then
		return datos.Nombre
	end
	return poder
end

-- ¿Sigue activo un efecto que dura "hasta" ese momento (atributo de la mulita)?
local function activo(m: BasePart, atributo: string): boolean
	local hasta = m:GetAttribute(atributo)
	return typeof(hasta) == "number" and Reloj.ahora() < hasta
end

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
local function actualizar(dt: number)
	local m = mulita
	local poder = if m ~= nil then m:GetAttribute("Poder") else nil
	if typeof(poder) == "string" then
		recuadro.Visible = true
		-- La varilla muestra cuántas cargas le quedan ("×3").
		local cargas = if m ~= nil then m:GetAttribute("Cargas") else nil
		textoNombre.Text = if typeof(cargas) == "number"
			then nombreVisible(poder) .. " ×" .. tostring(cargas)
			else nombreVisible(poder)
		-- El botón según con qué se juega (cambia solo si agarras el mando).
		textoTecla.Text = Dispositivo.elegir({ teclado = "E para usar", mando = "X para usar", tactil = "Toca PODER" })
	else
		recuadro.Visible = false
	end

	if os.clock() < avisoPenonHasta then
		-- Lo más urgente primero: hay que esquivar ya.
		aviso.Text = "¡Cuidado! Un peñón va hacia ti"
		aviso.TextColor3 = Estilo.ColorAvisoPenon
	elseif m ~= nil and activo(m, "ControlesInvertidosHasta") then
		aviso.Text = "¡Pulgas! Volante invertido"
		aviso.TextColor3 = Estilo.ColorAvisoPulgas
	elseif m ~= nil and activo(m, "SuenoHasta") then
		aviso.Text = "¡Bostezo! Te dio sueño: vas más lento"
		aviso.TextColor3 = Estilo.ColorAvisoSueno
	elseif m ~= nil and activo(m, "ProtegidaHasta") and m:GetAttribute("EnDuelo") ~= true then
		aviso.Text = "Gorra del difunto Pupi: intocable"
		aviso.TextColor3 = Estilo.ColorAvisoGorra
	elseif m ~= nil and activo(m, "RebufoHasta") then
		-- Detrás de un rival: el rebufo (lo decide el servidor).
		aviso.Text = "¡Rebufo! Aprovecha y pásalo"
		aviso.TextColor3 = Estilo.ColorAvisoRebufo
	else
		aviso.Text = ""
	end

	-- Las cajas giran sobre su eje vertical.
	local carpeta = Workspace:FindFirstChild("CajasPoder")
	if carpeta ~= nil then
		local giro = CFrame.Angles(0, ConfiguracionPoderes.Cajas.GiroPorSegundo * 2 * math.pi * dt, 0)
		for _, caja in carpeta:GetChildren() do
			if caja:IsA("BasePart") then
				caja.CFrame *= giro
			end
		end
	end
end
RunService.RenderStepped:Connect(actualizar)

-- ── Tecla ────────────────────────────────────────────────────────────────────
-- Se manda la hora (del reloj del servidor) en que apretaste: el triple
-- acierto usa el mismo botón y la necesita para juzgar el toque con lag. El
-- servidor no se la cree del todo (ver ReglasTripleAcierto.responder).
local function apretar()
	UsarPoder:FireServer(Reloj.ahora())
end
local function alUsar(_nombre: string, estado: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	if estado == Enum.UserInputState.Begin then
		apretar()
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindAction("UsarPoder", alUsar, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
ControlesTactiles.alTocar("Poder", apretar)
