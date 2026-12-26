--!strict
-- ManejoMulita
-- Lee el teclado y mueve la mulita de este jugador con manejo arcade.
-- Corre en el cliente porque el jugador es el dueño de la física de su mulita
-- (ver ServicioMulitas): así responde al instante, sin esperar al servidor.
-- El cálculo del manejo está en ManejoArcade (compartido con la IA); aquí solo
-- se leen las teclas.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ManejoArcade = require(ReplicatedStorage.Compartido.ManejoArcade)
local MiMulita = require(script.Parent.MiMulita)

local PedirReaparecer = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("PedirReaparecer") :: RemoteEvent

-- ── Estado ──────────────────────────────────────────────────────────────────
local mulita: BasePart? = nil
local orientador: AlignOrientation? = nil
local estado = ManejoArcade.nuevoEstado()

-- El rayo que busca el suelo debe ignorar a la propia mulita; si no, chocaría
-- con ella misma y creería que siempre hay suelo.
local parametrosRayo = RaycastParams.new()
parametrosRayo.FilterType = Enum.RaycastFilterType.Exclude

MiMulita.alAparecer(function(nueva: BasePart)
	-- Esperamos al orientador que el servidor puso dentro de la mulita.
	orientador = nueva:WaitForChild("Orientador") :: AlignOrientation
	ManejoArcade.tomarRumboDe(estado, nueva)
	parametrosRayo.FilterDescendantsInstances = { nueva }
	mulita = nueva
end)

-- ¿Está apretada alguna de las dos teclas? (por ejemplo W o flecha arriba)
local function apretada(tecla1: Enum.KeyCode, tecla2: Enum.KeyCode): boolean
	return UserInputService:IsKeyDown(tecla1) or UserInputService:IsKeyDown(tecla2)
end

-- ── Cada cuadro ─────────────────────────────────────────────────────────────
-- PreSimulation se dispara justo ANTES de que Roblox calcule la física del
-- cuadro: es el mejor momento para decirle a la mulita qué velocidad tener.
local function alSimular(dt: number)
	local m = mulita
	local o = orientador
	if m == nil or o == nil or m.Parent == nil then
		return
	end

	-- Si el jugador está escribiendo en el chat, ignoramos las teclas (si no,
	-- escribir "sow" movería la mulita).
	local escribiendo = UserInputService:GetFocusedTextBox() ~= nil
	local giro = 0
	if not escribiendo and apretada(Enum.KeyCode.A, Enum.KeyCode.Left) then
		giro += 1
	end
	if not escribiendo and apretada(Enum.KeyCode.D, Enum.KeyCode.Right) then
		giro -= 1
	end
	local entradas: ManejoArcade.Entradas = {
		acelerar = not escribiendo and apretada(Enum.KeyCode.W, Enum.KeyCode.Up),
		frenar = not escribiendo and apretada(Enum.KeyCode.S, Enum.KeyCode.Down),
		giro = giro,
	}
	ManejoArcade.paso(estado, m, o, entradas, dt, parametrosRayo)
end

RunService.PreSimulation:Connect(alSimular)

-- Tecla R: pedir reaparecer en el último checkpoint (por si quedaste atascado
-- y no quieres esperar a que el servidor lo note). El servidor decide si se puede.
local function alPedirReaparecer(_nombreAccion: string, estadoTecla: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	if estadoTecla == Enum.UserInputState.Begin then
		PedirReaparecer:FireServer()
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindAction("Reaparecer", alPedirReaparecer, false, Enum.KeyCode.R, Enum.KeyCode.ButtonY)
