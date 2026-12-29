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
-- En un duelo de flechas sigues manejando mientras respondes: las teclas de
-- la opción "Manejo" manejan y las otras responden (PreferenciasManejo y
-- ReglasManejo); en el mando, la palanca maneja y la cruz responde; en el
-- celular, los botones de la izquierda manejan. Si no tocas la dirección, una
-- ayuda suave te mantiene en la pista.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ConfiguracionControles = require(ReplicatedStorage.Compartido.ConfiguracionControles)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local ManejoArcade = require(ReplicatedStorage.Compartido.ManejoArcade)
local MiLugar = require(script.Parent.MiLugar)
local MiMulita = require(script.Parent.MiMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local PreferenciasManejo = require(script.Parent.PreferenciasManejo)
local ReglasManejo = require(ReplicatedStorage.Compartido.ReglasManejo)
local RutaPista = require(ReplicatedStorage.Compartido.RutaPista)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Ayuda = ConfiguracionControles.AyudaDuelo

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

local Mando = ConfiguracionControles.Mando
local MANDO = Enum.UserInputType.Gamepad1

-- Lo que dice el mando: giro (-1 a 1, como el teclado: + = izquierda),
-- acelerar y frenar. Sin mando conectado, todo en cero. (La cruz se lee con
-- las teclas, en PreferenciasManejo: en un duelo responde en vez de girar.)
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
	return giro, acelerar, frenar
end

-- ── Cada cuadro ─────────────────────────────────────────────────────────────
-- PreSimulation se dispara justo ANTES de que Roblox calcule la física del
-- cuadro: es el mejor momento para decirle a la mulita qué velocidad tener.
-- ── Ayuda suave durante un duelo de flechas ──
-- Mientras respondes puede que no toques la dirección: entonces la mulita
-- gira hacia la línea central de la pista (la misma que sigue la IA), con un
-- tope, así no se va contra un muro. En cuanto giras, mandas tú. Los puntos
-- se leen de ConfiguracionPista (la pista actual la dice EstadoPartida.Pista)
-- y se guardan para no rearmarlos en cada cuadro.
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
local function giroHaciaPista(m: BasePart): number
	local lx, lz = lineaCentral()
	if #lx < 2 then
		return 0
	end
	local p = m.Position
	local tx, tz, lateral = RutaPista.objetivo(lx, lz, p.X, p.Z, Ayuda.DistanciaAdelante)
	if lateral > ConfiguracionPista.Ancho / 2 then
		return 0
	end
	return RutaPista.giro(estado.rumbo, RutaPista.angulo(tx - p.X, tz - p.Z), Ayuda.GananciaGiro)
end

local function alSimular(dt: number)
	local m = mulita
	local o = orientador
	if m == nil or o == nil or m.Parent == nil then
		return
	end

	-- Las teclas (y la cruz del mando), según la opción "Manejo" y si estás
	-- en un duelo. Mientras escribes en el chat, ninguna.
	local enDuelo = PreferenciasManejo.enDuelo(m)
	local giro, acelerar, frenar = PreferenciasManejo.teclas(enDuelo)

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

	-- En un duelo, si no tocas la dirección, la ayuda suave gira hacia la
	-- pista (con tope: nunca mejor que manejar bien).
	if enDuelo and math.abs(giro) < 1e-3 then
		giro = ReglasManejo.ayuda(0, giroHaciaPista(m), Ayuda.GiroMaximo)
	end
	-- Al empezar un duelo, las franjas grandes tapan la pantalla un instante
	-- (TapadoHasta, lo pone ControlDuelo): no ves la pista, así que maneja
	-- la ayuda entera, sin tope, y tus teclas no cuentan. Al destaparse,
	-- vuelves a manejar tú.
	if Mulitas.efectoActivo(m, "TapadoHasta") then
		giro = giroHaciaPista(m)
	end

	-- En el menú la mulita no se mueve: las teclas son del menú (y en el
	-- celular dejaría de acelerar sola).
	if MiLugar.enMenu() then
		giro, acelerar, frenar = 0, false, false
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

-- Tecla Retroceso (ConfiguracionControles.Teclas; antes era la R): pedir reaparecer en el último checkpoint (por si quedaste atascado
-- y no quieres esperar a que el servidor lo note). El servidor decide si se puede.
local function alPedirReaparecer(_nombreAccion: string, estadoTecla: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	if estadoTecla == Enum.UserInputState.Begin then
		PedirReaparecer:FireServer()
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindAction(
	"Reaparecer",
	alPedirReaparecer,
	false,
	(Enum.KeyCode :: any)[ConfiguracionControles.Teclas.Reaparecer],
	Enum.KeyCode.ButtonY
)
ControlesTactiles.alTocar("Reaparecer", function()
	PedirReaparecer:FireServer()
end)
