--!strict
-- ManejoMulita
-- Lee el teclado y mueve la mulita de este jugador con manejo arcade.
-- Corre en el cliente porque el jugador es el dueño de la física de su mulita
-- (ver CrearMulitas): así responde al instante, sin esperar al servidor.
--
-- Idea del manejo arcade, en cada cuadro:
--   1. Leemos las teclas.
--   2. Calculamos la nueva rapidez (acelerar, frenar, roce, pendientes, turbo).
--   3. Giramos hacia donde apunta la mulita.
--   4. Derrape: la dirección en que VA se acerca de a poco a la dirección en que
--      APUNTA. Con poco agarre, se acerca lento y la mulita "patina" en la curva.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local MiMulita = require(script.Parent.MiMulita)

local Manejo = ConfiguracionMulita.Manejo
local Galope = ConfiguracionMulita.Galope

local PedirReaparecer = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("PedirReaparecer") :: RemoteEvent

-- ── Estado ──────────────────────────────────────────────────────────────────
local mulita: BasePart? = nil
local orientador: AlignOrientation? = nil

-- rumbo: hacia dónde apunta la mulita, como un ángulo en radianes alrededor del
-- eje vertical. Guardamos el ángulo (y no la pieza girada) porque es más fácil
-- sumarle el giro de cada cuadro.
local rumbo = 0

-- Sentido de marcha: 1 = adelante, -1 = marcha atrás.
local sentido = 1

-- El rayo que busca el suelo debe ignorar a la propia mulita; si no, chocaría
-- con ella misma y creería que siempre hay suelo.
local parametrosRayo = RaycastParams.new()
parametrosRayo.FilterType = Enum.RaycastFilterType.Exclude

-- Toma como rumbo la dirección hacia donde mira la mulita ahora.
-- Se usa al aparecer y mientras está anclada (por ejemplo, cuando el servidor la
-- teletransporta al último checkpoint): si no, al soltarla la giraríamos de
-- vuelta hacia donde miraba antes.
-- math.atan2 convierte una dirección (x, z) en un ángulo.
local function tomarRumboDe(pieza: BasePart)
	local mirada = pieza.CFrame.LookVector
	rumbo = math.atan2(-mirada.X, -mirada.Z)
	sentido = 1
end

MiMulita.alAparecer(function(nueva: BasePart)
	-- Esperamos al orientador que el servidor puso dentro de la mulita.
	orientador = nueva:WaitForChild("Orientador") :: AlignOrientation

	tomarRumboDe(nueva)

	parametrosRayo.FilterDescendantsInstances = { nueva }
	mulita = nueva
end)

-- ── Funciones de ayuda ──────────────────────────────────────────────────────

-- ¿Está apretada alguna de las dos teclas? (por ejemplo W o flecha arriba)
local function apretada(tecla1: Enum.KeyCode, tecla2: Enum.KeyCode): boolean
	return UserInputService:IsKeyDown(tecla1) or UserInputService:IsKeyDown(tecla2)
end

-- Mueve "valor" hacia "objetivo", pero como mucho "paso" por llamada.
-- Es la base de acelerar y frenar: la velocidad cambia de a poco, no de golpe.
local function acercar(valor: number, objetivo: number, paso: number): number
	if valor < objetivo then
		return math.min(valor + paso, objetivo)
	else
		return math.max(valor - paso, objetivo)
	end
end

-- Dirección "adelante" (en el plano del suelo) para un rumbo dado.
-- Con rumbo 0 da (0, 0, -1), que es "adelante" en Roblox.
local function direccionDeRumbo(angulo: number): Vector3
	return Vector3.new(-math.sin(angulo), 0, -math.cos(angulo))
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

	-- Anclada = el servidor la está moviendo o la tiene congelada (cuenta
	-- regresiva, teletransporte). No la manejamos; solo copiamos su rumbo.
	if m.Anchored then
		tomarRumboDe(m)
		return
	end

	-- 1. Teclas. Si el jugador está escribiendo en el chat, ignoramos las
	-- teclas (si no, escribir "sow" movería la mulita).
	local escribiendo = UserInputService:GetFocusedTextBox() ~= nil
	local acelerar = not escribiendo and apretada(Enum.KeyCode.W, Enum.KeyCode.Up)
	local frenar = not escribiendo and apretada(Enum.KeyCode.S, Enum.KeyCode.Down)
	local giro = 0
	if not escribiendo and apretada(Enum.KeyCode.A, Enum.KeyCode.Left) then
		giro += 1
	end
	if not escribiendo and apretada(Enum.KeyCode.D, Enum.KeyCode.Right) then
		giro -= 1
	end

	-- ¿Hay turbo? Lo decide el servidor (ControlGalope) y lo leemos del atributo.
	-- typeof comprueba que el atributo exista y sea un número antes de usarlo.
	local turboHasta = m:GetAttribute("TurboHasta")
	local velocidadExtra = m:GetAttribute("TurboVelocidadExtra")
	local enTurbo = typeof(turboHasta) == "number" and Workspace:GetServerTimeNow() < turboHasta
	local velocidadMaxima = Manejo.VelocidadMaxima
	if enTurbo and typeof(velocidadExtra) == "number" then
		velocidadMaxima += velocidadExtra
	end

	-- ¿Toca el suelo? Lanzamos un rayo hacia abajo desde el centro de la mulita.
	local largoRayo = m.Size.Y / 2 + Manejo.DistanciaSuelo
	local golpe = Workspace:Raycast(m.Position, Vector3.new(0, -largoRayo, 0), parametrosRayo)
	if golpe == nil then
		-- En el aire no hay de dónde empujar: dejamos que la física la haga caer.
		return
	end
	-- La "normal" es la flecha perpendicular al suelo: en plano apunta hacia
	-- arriba; en una rampa se inclina hacia el lado de la bajada.
	local normal = golpe.Normal

	-- Velocidad actual, solo la parte horizontal. La leemos de la física (y no
	-- de una variable nuestra) para que los choques sí la afecten.
	local velocidad = m.AssemblyLinearVelocity
	local horizontal = Vector3.new(velocidad.X, 0, velocidad.Z)
	local adelante = direccionDeRumbo(rumbo)

	-- ¿Va hacia adelante o hacia atrás? Solo cambiamos de opinión si casi toda la
	-- velocidad va a lo largo de la mulita (ver ProporcionCambioSentido).
	local haciaAdelante = horizontal:Dot(adelante)
	if math.abs(haciaAdelante) >= horizontal.Magnitude * Manejo.ProporcionCambioSentido and math.abs(haciaAdelante) > Manejo.VelocidadCasiQuieta then
		sentido = if haciaAdelante > 0 then 1 else -1
	end
	-- rapidez: velocidad con signo (+ adelante, - marcha atrás).
	local rapidez = horizontal.Magnitude * sentido

	-- 2. Nueva rapidez.
	if enTurbo and not frenar then
		-- El galope empuja aunque no aprietes W: es una arrancada de la mula.
		rapidez = acercar(rapidez, velocidadMaxima, Galope.AceleracionTurbo * dt)
	elseif acelerar and not frenar then
		if rapidez < 0 then
			-- Iba marcha atrás: primero frena.
			rapidez = acercar(rapidez, 0, Manejo.Frenado * dt)
		else
			-- Si venía más rápido que el máximo (porque terminó un turbo), esto la
			-- baja de a poco en vez de cortarla de golpe.
			rapidez = acercar(rapidez, velocidadMaxima, Manejo.Aceleracion * dt)
		end
	elseif frenar and not acelerar then
		if rapidez > 0 then
			rapidez = acercar(rapidez, 0, Manejo.Frenado * dt)
		else
			rapidez = acercar(rapidez, -Manejo.VelocidadMaximaReversa, Manejo.Aceleracion * dt)
		end
	else
		-- Sin teclas (o con las dos a la vez): el roce la va frenando.
		rapidez = acercar(rapidez, 0, Manejo.Friccion * dt)
	end

	-- Pendientes: si el suelo se inclina hacia adelante (bajada), la normal
	-- apunta un poco hacia "adelante" y el producto da positivo: acelera.
	-- En subida da negativo: frena.
	rapidez += Workspace.Gravity * normal:Dot(adelante) * Manejo.EmpujePendientes * dt

	-- 3. Giro. Despacio gira menos (y quieta no gira); marcha atrás el giro se
	-- invierte, como en un auto.
	local factorGiro = math.clamp(math.abs(rapidez) / Manejo.VelocidadParaGiroCompleto, 0, 1)
	local signoGiro = if rapidez < 0 then -1 else 1
	rumbo += math.rad(Manejo.VelocidadGiro) * giro * factorGiro * signoGiro * dt
	adelante = direccionDeRumbo(rumbo)

	-- 4. Derrape. La dirección en que va se acerca a la dirección en que apunta.
	-- "mezcla" es qué fracción del camino recorre en este cuadro: con más agarre,
	-- más fracción. Usamos math.exp para que dé lo mismo a 30 o a 144 cuadros
	-- por segundo.
	local direccionObjetivo = if rapidez >= 0 then adelante else -adelante
	local direccionActual = if horizontal.Magnitude > Manejo.VelocidadCasiQuieta then horizontal.Unit else direccionObjetivo
	local mezcla = 1 - math.exp(-Manejo.Agarre * dt)
	local nuevaDireccion = direccionActual:Lerp(direccionObjetivo, mezcla)
	if nuevaDireccion.Magnitude < Manejo.LargoMinimoDireccion then
		-- Pasa si iba exactamente al revés: elegimos directamente la nueva dirección.
		nuevaDireccion = direccionObjetivo
	end
	local nuevaHorizontal = nuevaDireccion.Unit * math.abs(rapidez)

	-- Aplicamos la velocidad. La parte vertical (Y) la dejamos como estaba para
	-- que la gravedad y los saltos sigan funcionando.
	m.AssemblyLinearVelocity = Vector3.new(nuevaHorizontal.X, velocidad.Y, nuevaHorizontal.Z)

	-- Orientamos la mulita: mira hacia "adelante" y se acuesta sobre el suelo
	-- (en una rampa se inclina con ella). fromMatrix arma una rotación a partir de
	-- la flecha "derecha" y la flecha "arriba".
	local mirar = (adelante - normal * adelante:Dot(normal)).Unit
	local derecha = mirar:Cross(normal)
	o.CFrame = CFrame.fromMatrix(Vector3.zero, derecha, normal)
end

RunService.PreSimulation:Connect(alSimular)

-- Tecla R: pedir reaparecer en el último checkpoint (por si quedaste atascado
-- y no quieres esperar a que el servidor lo note). El servidor decide si se puede.
local function alPedirReaparecer(_nombreAccion: string, estado: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	if estado == Enum.UserInputState.Begin then
		PedirReaparecer:FireServer()
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindAction("Reaparecer", alPedirReaparecer, false, Enum.KeyCode.R, Enum.KeyCode.ButtonY)
