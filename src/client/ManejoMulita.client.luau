--!strict
-- ManejoMulita
-- Lee el teclado y el mando y mueve la mulita de este jugador con manejo arcade.
-- Corre en el cliente porque el jugador es el dueño de la física de su mulita
-- (ver ServicioMulitas): así responde al instante, sin esperar al servidor.
-- El cálculo del manejo está en ManejoArcade (compartido con la IA); aquí solo
-- se leen las teclas.
--   Teclado: W/S o flechas para acelerar y frenar, A/D o flechas para girar.
--   Mando: gatillo derecho acelera, gatillo izquierdo frena, palanca izquierda
--   (o la cruz) gira. La palanca gira más o menos según cuánto la inclines.
--   Celular: botones en pantalla (ControlesTactiles); acelera sola.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ConfiguracionControles = require(ReplicatedStorage.Compartido.ConfiguracionControles)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local ManejoArcade = require(ReplicatedStorage.Compartido.ManejoArcade)
local MiMulita = require(script.Parent.MiMulita)
local RutaPista = require(ReplicatedStorage.Compartido.RutaPista)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Automatico = ConfiguracionControles.DueloAutomatico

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

local Mando = ConfiguracionControles.Mando
local MANDO = Enum.UserInputType.Gamepad1

-- Lo que dice el mando: giro (-1 a 1, como el teclado: + = izquierda),
-- acelerar y frenar. Sin mando conectado, todo en cero.
local function leerMando(): (number, boolean, boolean)
	if not UserInputService:GetGamepadConnected(MANDO) then
		return 0, false, false
	end
	local giro = 0
	local acelerar, frenar = false, false
	-- GetGamepadState da un InputObject por cada palanca, gatillo y botón.
	for _, entrada in UserInputService:GetGamepadState(MANDO) do
		local codigo = entrada.KeyCode
		if codigo == Enum.KeyCode.Thumbstick1 then
			local x = entrada.Position.X
			if math.abs(x) > Mando.ZonaMuerta then
				-- Volvemos a repartir de 0 a 1 lo que queda fuera de la zona
				-- muerta, para que el giro arranque suave y no "a saltos".
				local fuera = (math.abs(x) - Mando.ZonaMuerta) / (1 - Mando.ZonaMuerta)
				-- Palanca a la derecha (x > 0) = girar a la derecha = giro negativo.
				giro -= math.sign(x) * fuera
			end
		elseif codigo == Enum.KeyCode.ButtonR2 then
			-- En los gatillos, Position.Z dice cuánto están apretados (0 a 1).
			acelerar = entrada.Position.Z > Mando.UmbralGatillo
		elseif codigo == Enum.KeyCode.ButtonL2 then
			frenar = entrada.Position.Z > Mando.UmbralGatillo
		end
	end
	if UserInputService:IsGamepadButtonDown(MANDO, Enum.KeyCode.DPadLeft) then
		giro += 1
	end
	if UserInputService:IsGamepadButtonDown(MANDO, Enum.KeyCode.DPadRight) then
		giro -= 1
	end
	return giro, acelerar, frenar
end

-- ── Cada cuadro ─────────────────────────────────────────────────────────────
-- PreSimulation se dispara justo ANTES de que Roblox calcule la física del
-- cuadro: es el mejor momento para decirle a la mulita qué velocidad tener.
-- ── Manejo automático durante un duelo de flechas ──
-- Mientras aprietas flechas no puedes manejar: la mulita sigue sola la línea
-- central de la pista (la misma que sigue la IA), así no se va contra un muro
-- ni se cae. Los puntos se leen de ConfiguracionPista (la pista actual la dice
-- EstadoPartida.Pista) y se guardan para no rearmarlos en cada cuadro.
local pistaGuardada: string? = nil
local xs: { number } = {}
local zs: { number } = {}
local function lineaCentral(): ({ number }, { number })
	local nombre = EstadoPartida:GetAttribute("Pista")
	if nombre ~= pistaGuardada then
		pistaGuardada = if typeof(nombre) == "string" then nombre else nil
		xs, zs = {}, {}
		for _, tema in ConfiguracionPista.Pistas do
			if tema.Nombre == nombre then
				for _, punto in tema.Puntos do
					table.insert(xs, tema.Origen.X + punto.X)
					table.insert(zs, tema.Origen.Z + punto.Z)
				end
			end
		end
	end
	return xs, zs
end

-- El giro para seguir la pista. Si la mulita está lejos de la línea central
-- (más que medio camino: va por un atajo, que es un puente recto), sigue
-- derecho en vez de doblar hacia la pista y caerse del puente.
local function giroAutomatico(m: BasePart): number
	local lx, lz = lineaCentral()
	if #lx < 2 then
		return 0
	end
	local p = m.Position
	local tx, tz, lateral = RutaPista.objetivo(lx, lz, p.X, p.Z, Automatico.DistanciaAdelante)
	if lateral > ConfiguracionPista.Ancho / 2 then
		return 0
	end
	return RutaPista.giro(estado.rumbo, RutaPista.angulo(tx - p.X, tz - p.Z), Automatico.GananciaGiro)
end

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
	local acelerar = not escribiendo and apretada(Enum.KeyCode.W, Enum.KeyCode.Up)
	local frenar = not escribiendo and apretada(Enum.KeyCode.S, Enum.KeyCode.Down)

	-- Se suma el mando: si alguien usa los dos a la vez, cuenta cualquiera.
	local giroMando, acelerarMando, frenarMando = leerMando()
	giro += giroMando
	acelerar = acelerar or acelerarMando
	frenar = frenar or frenarMando

	-- Y los botones táctiles. En el celular acelera sola mientras no frenes.
	if ControlesTactiles.activos() then
		giro += ControlesTactiles.giro()
		local frenarTactil = ControlesTactiles.apretado("Frenar")
		frenar = frenar or frenarTactil
		acelerar = acelerar or (ConfiguracionControles.Tactil.AceleraSola and not frenarTactil)
	end

	-- En un duelo de flechas las flechas y WASD responden el duelo (lo marca
	-- el servidor en el atributo EnDuelo): la mulita maneja sola.
	if m:GetAttribute("EnDuelo") == true then
		giro, acelerar, frenar = giroAutomatico(m), true, false
	end

	local entradas: ManejoArcade.Entradas = {
		acelerar = acelerar,
		frenar = frenar,
		-- math.clamp: teclado + mando no puede girar más que el máximo.
		giro = math.clamp(giro, -1, 1),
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
ControlesTactiles.alTocar("Reaparecer", function()
	PedirReaparecer:FireServer()
end)
