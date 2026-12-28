--!strict
-- ManejoArcade
-- El cálculo del manejo de una mulita, en cada cuadro. Lo usan:
--   - el cliente (ManejoMulita), con las teclas del jugador;
--   - el servidor (ControladorIA), con las decisiones de la IA.
-- ¿Por qué compartido? Para que la IA maneje con EXACTAMENTE las mismas reglas
-- que un jugador: misma velocidad, mismo giro, mismo derrape. La dificultad de la
-- IA cambia cómo decide, nunca la física.
--
-- Idea del manejo arcade, en cada cuadro:
--   1. Calculamos la nueva rapidez (acelerar, frenar, roce, pendientes, turbo).
--   2. Giramos hacia donde apunta la mulita.
--   3. Derrape: la dirección en que VA se acerca de a poco a la dirección en que
--      APUNTA. Con poco agarre, se acerca lento y la mulita "patina" en la curva.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionDuelo = require(ReplicatedStorage.Compartido.ConfiguracionDuelo)
local ConfiguracionEventos = require(ReplicatedStorage.Compartido.ConfiguracionEventos)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local VientosPista = require(ReplicatedStorage.Compartido.VientosPista)

local Manejo = ConfiguracionMulita.Manejo
local Galope = ConfiguracionMulita.Galope
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")

local ManejoArcade = {}

-- Lo que el manejo recuerda de un cuadro al siguiente.
export type Estado = {
	-- Hacia dónde apunta la mulita, como un ángulo en radianes alrededor del eje
	-- vertical. Guardamos el ángulo (y no la pieza girada) porque es más fácil
	-- sumarle el giro de cada cuadro.
	rumbo: number,
	-- Sentido de marcha: 1 = adelante, -1 = marcha atrás.
	sentido: number,
}

-- Lo que quiere hacer quien maneja en este cuadro.
export type Entradas = {
	acelerar: boolean,
	frenar: boolean,
	-- 1 = izquierda, -1 = derecha, 0 = recto (valores intermedios para la IA).
	giro: number,
}

function ManejoArcade.nuevoEstado(): Estado
	return { rumbo = 0, sentido = 1 }
end

-- Toma como rumbo la dirección hacia donde mira la mulita ahora.
-- Se usa al aparecer y mientras está anclada (por ejemplo, cuando el servidor la
-- teletransporta al último checkpoint): si no, al soltarla la giraríamos de
-- vuelta hacia donde miraba antes.
-- math.atan2 convierte una dirección (x, z) en un ángulo.
function ManejoArcade.tomarRumboDe(estado: Estado, pieza: BasePart)
	local mirada = pieza.CFrame.LookVector
	estado.rumbo = math.atan2(-mirada.X, -mirada.Z)
	estado.sentido = 1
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
function ManejoArcade.direccionDeRumbo(angulo: number): Vector3
	return Vector3.new(-math.sin(angulo), 0, -math.cos(angulo))
end

-- Un cuadro de manejo. "parametrosRayo" debe ignorar a la propia mulita (si no,
-- el rayo que busca el suelo chocaría con ella misma).
-- Se llama justo ANTES de que Roblox calcule la física del cuadro.
function ManejoArcade.paso(
	estado: Estado,
	mulita: BasePart,
	orientador: AlignOrientation,
	entradas: Entradas,
	dt: number,
	parametrosRayo: RaycastParams
)
	-- Anclada = el servidor la está moviendo o la tiene congelada (cuenta
	-- regresiva, teletransporte). No la manejamos; solo copiamos su rumbo.
	if mulita.Anchored then
		ManejoArcade.tomarRumboDe(estado, mulita)
		return
	end

	-- Viento hacia arriba (los saltos del Cielo): empuja también en el aire y
	-- con el control quitado. Solo cambia la velocidad vertical; fuera de un
	-- viento no hace nada.
	VientosPista.empujar(mulita, dt)

	-- Empujada o lanzada por un poder: por un momento no responde al manejo
	-- (lo decide el servidor, ver ServicioMulitas.aplicarImpulso).
	local sinControlHasta = mulita:GetAttribute("SinControlHasta")
	if typeof(sinControlHasta) == "number" and Reloj.ahora() < sinControlHasta then
		return
	end

	local acelerar, frenar, giro = entradas.acelerar, entradas.frenar, entradas.giro
	-- Nube de pulgas: el volante invertido (lo decide el servidor).
	local invertidosHasta = mulita:GetAttribute("ControlesInvertidosHasta")
	if typeof(invertidosHasta) == "number" and Reloj.ahora() < invertidosHasta then
		giro = -giro
	end

	-- ¿Hay turbo? Lo decide el servidor (ControlGalope) y lo leemos de la mulita.
	local enTurbo, velocidadExtra = Mulitas.turboActivo(mulita)
	local velocidadMaxima = Manejo.VelocidadMaxima
	if enTurbo then
		velocidadMaxima += velocidadExtra
	end
	-- Rebufo: detrás de un rival, un poco más (lo decide el servidor en
	-- RebufoHasta, ver ControlRebufo).
	if Mulitas.efectoActivo(mulita, "RebufoHasta") then
		velocidadMaxima += ConfiguracionEventos.Rebufo.VelocidadExtra
	end
	-- Bostezo contagioso: con sueño, la mulita va más lento (lo decide el
	-- servidor en SuenoHasta). Ir más lento nunca molesta a la validación.
	if Mulitas.efectoActivo(mulita, "SuenoHasta") then
		velocidadMaxima *= ConfiguracionPoderes.Bostezo.FactorVelocidad
	end
	-- Duelo de flechas: cámara lenta para TODOS mientras dura (lo decide el
	-- servidor en LentoHasta). El tope baja y nadie puede ir más rápido, ni con
	-- turbo. Ir más lento nunca molesta a la validación de velocidad.
	local lentoHasta = EstadoPartida:GetAttribute("LentoHasta")
	local lento = typeof(lentoHasta) == "number" and Reloj.ahora() < lentoHasta
	if lento then
		velocidadMaxima = Manejo.VelocidadMaxima * ConfiguracionDuelo.FactorLento
	end

	-- ¿Toca el suelo? Lanzamos un rayo hacia abajo desde el centro de la mulita.
	local largoRayo = mulita.Size.Y / 2 + Manejo.DistanciaSuelo
	local golpe = Workspace:Raycast(mulita.Position, Vector3.new(0, -largoRayo, 0), parametrosRayo)
	if golpe == nil then
		-- En el aire no hay de dónde empujar: dejamos que la física la haga caer.
		return
	end
	-- La "normal" es la flecha perpendicular al suelo: en plano apunta hacia
	-- arriba; en una rampa se inclina hacia el lado de la bajada.
	local normal = golpe.Normal

	-- Velocidad actual, solo la parte horizontal. La leemos de la física (y no
	-- de una variable nuestra) para que los choques sí la afecten.
	local velocidad = mulita.AssemblyLinearVelocity
	local horizontal = Vector3.new(velocidad.X, 0, velocidad.Z)
	local adelante = ManejoArcade.direccionDeRumbo(estado.rumbo)

	-- ¿Va hacia adelante o hacia atrás? Solo cambiamos de opinión si casi toda la
	-- velocidad va a lo largo de la mulita (ver ProporcionCambioSentido).
	local haciaAdelante = horizontal:Dot(adelante)
	if
		math.abs(haciaAdelante) >= horizontal.Magnitude * Manejo.ProporcionCambioSentido
		and math.abs(haciaAdelante) > Manejo.VelocidadCasiQuieta
	then
		estado.sentido = if haciaAdelante > 0 then 1 else -1
	end
	-- rapidez: velocidad con signo (+ adelante, - marcha atrás).
	local rapidez = horizontal.Magnitude * estado.sentido

	-- 1. Nueva rapidez.
	if enTurbo and not frenar then
		-- El galope empuja aunque no aprietes W: es una arrancada de la mula.
		rapidez = acercar(rapidez, velocidadMaxima, Galope.AceleracionTurbo * dt)
	elseif acelerar and not frenar then
		-- Si iba marcha atrás, primero frena (más fuerte); si no, acelera.
		-- Si venía más rápido que el máximo (porque terminó un turbo), esto la
		-- baja de a poco en vez de cortarla de golpe.
		-- Importante: el frenado puede pasar de largo el 0 en el mismo cuadro.
		-- Antes se detenía justo en 0, y en una subida la gravedad la volvía a
		-- poner marcha atrás antes del cuadro siguiente: con W apretada, una
		-- mulita detenida en la rampa se quedaba resbalando para siempre.
		local ritmo = if rapidez < 0 then Manejo.Frenado else Manejo.Aceleracion
		rapidez = acercar(rapidez, velocidadMaxima, ritmo * dt)
	elseif frenar and not acelerar then
		-- Lo mismo al revés: frena y, al llegar a 0, sigue marcha atrás.
		local ritmo = if rapidez > 0 then Manejo.Frenado else Manejo.Aceleracion
		rapidez = acercar(rapidez, -Manejo.VelocidadMaximaReversa, ritmo * dt)
	else
		-- Sin teclas (o con las dos a la vez): el roce la va frenando.
		rapidez = acercar(rapidez, 0, Manejo.Friccion * dt)
	end

	-- Pendientes: si el suelo se inclina hacia adelante (bajada), la normal
	-- apunta un poco hacia "adelante" y el producto da positivo: acelera.
	-- En subida da negativo: frena.
	-- Ojo: la mulita no tiene roce, así que la gravedad de Roblox ya la empuja
	-- cuesta abajo con TODA su fuerza en cada cuadro (unos Gravity × normal.Y ×
	-- inclinación). Si no la descontáramos, la pendiente se sentiría dos veces:
	-- en la rampa de la Pradera una mulita sin turbo no llegaba arriba y se
	-- quedaba resbalando para atrás. Por eso aquí se resta lo que pone Roblox y
	-- se suma solo lo que pide EmpujePendientes (0 = las pendientes no afectan).
	local inclinacion = normal:Dot(adelante)
	rapidez += Workspace.Gravity * inclinacion * (Manejo.EmpujePendientes - normal.Y) * dt
	-- En la cámara lenta, la velocidad queda dentro del tope de golpe (si no,
	-- una mulita que venía rápido tardaría en frenar y no se notaría).
	if lento then
		rapidez = math.clamp(rapidez, -velocidadMaxima, velocidadMaxima)
	end

	-- 2. Giro. Despacio gira menos (y quieta no gira); marcha atrás el giro se
	-- invierte, como en un auto.
	local factorGiro = math.clamp(math.abs(rapidez) / Manejo.VelocidadParaGiroCompleto, 0, 1)
	local signoGiro = if rapidez < 0 then -1 else 1
	estado.rumbo += math.rad(Manejo.VelocidadGiro) * math.clamp(giro, -1, 1) * factorGiro * signoGiro * dt
	adelante = ManejoArcade.direccionDeRumbo(estado.rumbo)

	-- 3. Derrape. La dirección en que va se acerca a la dirección en que apunta.
	-- "mezcla" es qué fracción del camino recorre en este cuadro: con más agarre,
	-- más fracción. Usamos math.exp para que dé lo mismo a 30 o a 144 cuadros
	-- por segundo.
	local direccionObjetivo = if rapidez >= 0 then adelante else -adelante
	-- Si iba para el lado contrario (por ejemplo, resbalando marcha atrás en una
	-- subida y ahora acelera), no hay derrape que mezclar: va directo hacia
	-- donde apunta. Si mezcláramos, la nueva rapidez se aplicaría casi toda
	-- hacia atrás y la mulita nunca lograría darse vuelta en la subida.
	local direccionActual = if horizontal.Magnitude > Manejo.VelocidadCasiQuieta
			and horizontal:Dot(direccionObjetivo) > 0
		then horizontal.Unit
		else direccionObjetivo
	local mezcla = 1 - math.exp(-Manejo.Agarre * dt)
	local nuevaDireccion = direccionActual:Lerp(direccionObjetivo, mezcla)
	if nuevaDireccion.Magnitude < Manejo.LargoMinimoDireccion then
		-- Pasa si iba exactamente al revés: elegimos directamente la nueva dirección.
		nuevaDireccion = direccionObjetivo
	end
	local nuevaHorizontal = nuevaDireccion.Unit * math.abs(rapidez)

	-- Aplicamos la velocidad. La parte vertical (Y) la dejamos como estaba para
	-- que la gravedad y los saltos sigan funcionando.
	mulita.AssemblyLinearVelocity = Vector3.new(nuevaHorizontal.X, velocidad.Y, nuevaHorizontal.Z)

	-- Orientamos la mulita: mira hacia "adelante" y se acuesta sobre el suelo
	-- (en una rampa se inclina con ella). fromMatrix arma una rotación a partir de
	-- la flecha "derecha" y la flecha "arriba".
	local mirar = (adelante - normal * adelante:Dot(normal)).Unit
	local derecha = mirar:Cross(normal)
	orientador.CFrame = CFrame.fromMatrix(Vector3.zero, derecha, normal)
end

return ManejoArcade
