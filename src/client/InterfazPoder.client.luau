--!strict
-- InterfazPoder
-- La parte de los poderes que vive en la pantalla del jugador:
--   - (el poder que tienes se ve en la insignia del velocímetro, abajo a la
--     derecha: ver Velocimetro),
--   - la tecla E (o el botón X del mando) para usarlo,
--   - avisos cuando te tocan las pulgas, tienes o tienes la gorra,
--   - el giro de las cajas (solo adorno: girarlas en el servidor gastaría red).
-- Aquí no se decide nada: el servidor sabe qué poder tienes y si puedes usarlo.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionControles = require(ReplicatedStorage.Compartido.ConfiguracionControles)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local MiMulita = require(script.Parent.MiMulita)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.Poder
local UsarPoder = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("UsarPoder") :: RemoteEvent
local CambiarPoder = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("CambiarPoder") :: RemoteEvent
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

local aviso = ElementosInterfaz.crearTexto("Aviso", "", Estilo.TamanoTextoAviso, pantalla)
aviso.AnchorPoint = Vector2.new(0.5, 0.5)
aviso.Position = UDim2.fromScale(0.5, Estilo.AlturaAviso)
aviso.Size = UDim2.fromOffset(Estilo.AnchoAviso, Estilo.AltoAviso)

-- ¿Sigue activo un efecto que dura "hasta" ese momento (atributo de la mulita)?
local function activo(m: BasePart, atributo: string): boolean
	local hasta = m:GetAttribute(atributo)
	return typeof(hasta) == "number" and Reloj.ahora() < hasta
end

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
local function actualizar(dt: number)
	local m = mulita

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

-- Q (B en el mando, CAMBIAR en el celular): pide intercambiar el activo y
-- la reserva. Solo pide: el servidor intercambia (y si no hay dos, nada).
-- No toca el esquive del batazo, que va por la E.
local function alCambiar(_nombre: string, estado: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	if estado == Enum.UserInputState.Begin then
		CambiarPoder:FireServer()
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindAction(
	"CambiarPoder",
	alCambiar,
	false,
	(Enum.KeyCode :: any)[ConfiguracionControles.Teclas.CambiarPoder],
	(Enum.KeyCode :: any)[ConfiguracionControles.Mando.CambiarPoder]
)
ControlesTactiles.alTocar("Cambiar", function()
	CambiarPoder:FireServer()
end)
ControlesTactiles.mostrarSi("Cambiar", function()
	local m = mulita
	return m ~= nil and typeof(m:GetAttribute("PoderReserva")) == "string"
end)
