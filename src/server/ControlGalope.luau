--!strict
-- ControlGalope
-- Lleva la estamina de cada piloto (jugador o IA) y decide si su galope sale perfecto, débil
-- o perdido.
-- Todo esto lo decide el servidor: si el cliente pudiera decir "tengo estamina"
-- o "me salió perfecto", un tramposo tendría turbo perfecto infinito.
--
-- Cómo funciona:
--   1. El cliente aprieta la barra espaciadora → envía IniciarGalope.
--      El servidor comprueba estamina y espera, cobra la estamina y anota la hora.
--   2. El cliente aprieta otra vez → envía ConfirmarGalope.
--      El servidor mide CUÁNTO tiempo pasó entre los dos mensajes (no le pregunta
--      al cliente) y elige el turbo.
--   3. El servidor escribe el turbo como atributos de la mulita; el cliente los
--      lee para ir más rápido y para dibujar la barra.
--
-- Es un módulo (no un script suelto) para que la partida pueda llamar a
-- reiniciarEstamina antes de cada largada. Lo arranca Principal con iniciar().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local EventosProgreso = require(script.Parent.EventosProgreso)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local ReglasEstamina = require(script.Parent.ReglasEstamina)
local ReglasGalope = require(script.Parent.ReglasGalope)
local ReglasSuperTurbo = require(script.Parent.ReglasSuperTurbo)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local Estamina = ConfiguracionMulita.Estamina
local Galope = ConfiguracionMulita.Galope
local SuperTurbo = ConfiguracionMulita.SuperTurbo

local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local IniciarGalope = Remotos:WaitForChild("IniciarGalope") :: RemoteEvent
local ConfirmarGalope = Remotos:WaitForChild("ConfirmarGalope") :: RemoteEvent
local ResultadoGalope = Remotos:WaitForChild("ResultadoGalope") :: RemoteEvent

-- Todo lo que el servidor recuerda del galope de un piloto.
type EstadoGalope = {
	estamina: number,
	-- Hora en que se abrió el anillo, o nil si no hay anillo abierto.
	inicioAnillo: number?,
	-- Hora en que termina el turbo actual (en el pasado si no hay turbo).
	turboTerminaEn: number,
	-- Velocidad extra del último turbo.
	velocidadExtra: number,
	-- Antes de esta hora no se puede empezar otro galope.
	esperaHasta: number,
	-- Galopes perfectos seguidos con la alfalfa activa (para el súper turbo).
	cadena: number,
}

local estados: { [Piloto]: EstadoGalope? } = {}

local ControlGalope = {}

-- Reloj compartido con los clientes (ver Reloj).
local ahora = Reloj.ahora

-- Cambia un atributo solo si el valor es distinto.
-- Cada cambio de atributo viaja por internet a todos los jugadores; si los
-- escribiéramos iguales 60 veces por segundo, gastaríamos red para nada.
local function ponerAtributo(objeto: Instance, nombre: string, valor: number)
	if objeto:GetAttribute(nombre) ~= valor then
		objeto:SetAttribute(nombre, valor)
	end
end

-- Le cuenta el resultado a la pantalla del jugador. Una IA no tiene pantalla:
-- se entera leyendo los atributos de su mulita.
local function avisar(piloto: Piloto, resultado: string)
	local jugador = piloto.jugador
	if jugador ~= nil then
		ResultadoGalope:FireClient(jugador, resultado)
	end
end

-- Estela arcoíris detrás de la mulita durante el súper turbo (la ven todos).
-- Los colores están quietos a lo largo de la estela: no parpadea.
local function ponerEstela(mulita: BasePart, duracion: number)
	-- Sale de atrás de la carreta (su punto "PuntoEstela", ver ArmarCarreta),
	-- o de atrás de la mulita si no tiene carreta.
	local base: BasePart = mulita
	local centro = Vector3.new(0, -mulita.Size.Y / 4, mulita.Size.Z / 2)
	local carreta = mulita:FindFirstChild("Carreta")
	local raiz = carreta and carreta:FindFirstChild("Raiz")
	local punto = raiz and raiz:FindFirstChild("PuntoEstela")
	if raiz ~= nil and raiz:IsA("BasePart") and punto ~= nil and punto:IsA("Attachment") then
		base = raiz
		centro = punto.Position
	end
	local arriba = Instance.new("Attachment")
	arriba.Position = centro + Vector3.new(0, SuperTurbo.AnchoEstela / 2, 0)
	arriba.Parent = base
	local abajo = Instance.new("Attachment")
	abajo.Position = centro - Vector3.new(0, SuperTurbo.AnchoEstela / 2, 0)
	abajo.Parent = base
	local estela = Instance.new("Trail")
	estela.Attachment0 = arriba
	estela.Attachment1 = abajo
	estela.Lifetime = SuperTurbo.DuracionEstela
	estela.LightEmission = 0.5
	estela.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.7, 1)),
		ColorSequenceKeypoint.new(0.2, Color3.fromHSV(0.1, 0.7, 1)),
		ColorSequenceKeypoint.new(0.4, Color3.fromHSV(0.17, 0.7, 1)),
		ColorSequenceKeypoint.new(0.6, Color3.fromHSV(0.35, 0.7, 1)),
		ColorSequenceKeypoint.new(0.8, Color3.fromHSV(0.6, 0.7, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV(0.8, 0.7, 1)),
	})
	estela.Transparency = NumberSequence.new(0.2, 1)
	estela.Parent = base
	task.delay(duracion, function()
		estela:Destroy()
		arriba:Destroy()
		abajo:Destroy()
	end)
end

-- ── Paso 1: empezar el galope ───────────────────────────────────────────────
-- Pública para que la IA galope con exactamente las mismas reglas.
function ControlGalope.empezar(piloto: Piloto)
	local estado = estados[piloto]
	if estado == nil then
		return
	end

	local t = ahora()
	-- Cada condición es una regla del juego. Si alguna falla, rechazamos el pedido.
	local mulita = ServicioMulitas.obtener(piloto)
	-- Anclada = congelada (por ejemplo, en la cuenta regresiva): no se galopa.
	local tieneMulita = mulita ~= nil and not mulita.Anchored
	local anilloCerrado = estado.inicioAnillo == nil
	local sinTurbo = t >= estado.turboTerminaEn
	local yaEspero = t >= estado.esperaHasta
	local alcanzaEstamina = ReglasEstamina.alcanza(estado.estamina, Estamina)

	if not (tieneMulita and anilloCerrado and sinTurbo and yaEspero and alcanzaEstamina) then
		-- Avisamos al cliente para que borre el anillo que ya empezó a dibujar.
		avisar(piloto, Nombres.Galope.Rechazado)
		return
	end

	-- Se cobra al empezar (ver ConfiguracionMulita: así no se puede cancelar gratis).
	estado.estamina = ReglasEstamina.cobrar(estado.estamina, Estamina)
	estado.inicioAnillo = t
end

-- ── Paso 2: confirmar el galope ─────────────────────────────────────────────
function ControlGalope.confirmar(piloto: Piloto)
	local estado = estados[piloto]
	if estado == nil then
		return
	end
	local inicio = estado.inicioAnillo
	if inicio == nil then
		-- No había anillo abierto: el pedido no tiene sentido, lo ignoramos.
		return
	end

	local t = ahora()
	estado.inicioAnillo = nil

	-- La regla (perfecto, débil o perdido) vive en ReglasGalope para poder
	-- probarla fuera de Studio.
	local resultado = ReglasGalope.clasificar(t - inicio, Galope)
	if resultado == Nombres.Galope.Perdido then
		-- Doble toque demasiado rápido, o demasiado tarde (normalmente el bucle de
		-- abajo ya lo habría dado por perdido, pero el mensaje pudo llegar justo
		-- entre dos vueltas del bucle). La estamina ya se cobró al empezar.
		estado.esperaHasta = t + Galope.EsperaEntreGalopes
		estado.cadena = 0
		avisar(piloto, resultado)
		return
	end

	local turbo = if resultado == Nombres.Galope.Perfecto then Galope.Perfecto else Galope.Debil
	if resultado == Nombres.Galope.Perfecto then
		-- Misiones diarias ("haz 10 galopes perfectos").
		EventosProgreso.avisar(piloto.jugador, "Perfectos")
	end
	local duracion, extra = turbo.Duracion, turbo.VelocidadExtra

	-- Súper turbo: la cadena de perfectos con la alfalfa activa. La alfalfa la
	-- da el servidor (ControlPoderes) en el atributo AlfalfaHasta de la mulita.
	local mulita = ServicioMulitas.obtener(piloto)
	local alfalfaHasta = if mulita ~= nil then mulita:GetAttribute("AlfalfaHasta") else nil
	local alfalfaActiva = typeof(alfalfaHasta) == "number" and t < alfalfaHasta
	local dispara
	estado.cadena, dispara = ReglasSuperTurbo.registrar(
		estado.cadena,
		resultado == Nombres.Galope.Perfecto,
		alfalfaActiva,
		SuperTurbo
	)
	if dispara and mulita ~= nil then
		duracion, extra = SuperTurbo.Duracion, SuperTurbo.VelocidadExtra
		-- La alfalfa se gasta: el próximo súper turbo necesita otra.
		mulita:SetAttribute("AlfalfaHasta", nil)
		-- Para los efectos de la pantalla de quien lo tiene.
		mulita:SetAttribute("SuperTurboHasta", t + duracion)
		ponerEstela(mulita, duracion)
	end

	-- El súper turbo usa los mismos atributos que el turbo normal: así la
	-- validación de velocidad y el seguimiento de la carrera ya lo aceptan.
	estado.turboTerminaEn = t + duracion
	estado.velocidadExtra = extra
	RegistroVelocidad.anotar(
		piloto,
		string.format("%s: +%.0f por %.1f s", if dispara then "súper turbo" else "galope " .. resultado, extra, duracion)
	)
	-- La espera se cuenta desde que TERMINA el turbo, para no poder encadenarlos.
	estado.esperaHasta = estado.turboTerminaEn + Galope.EsperaEntreGalopes
	avisar(piloto, resultado)
end

-- ── Cada cuadro: recargar, vencer anillos y publicar atributos ──────────────
-- Heartbeat se dispara unas 60 veces por segundo. "dt" son los segundos que
-- pasaron desde la vez anterior: multiplicar por dt hace que la recarga sea igual
-- aunque el servidor vaya más lento o más rápido.
local function alPasarCuadro(dt: number)
	local t = ahora()
	for piloto, estado in estados do
		if estado == nil then
			continue
		end

		-- Si el anillo lleva abierto demasiado tiempo, el galope se pierde.
		local inicio = estado.inicioAnillo
		if inicio ~= nil and t > inicio + Galope.DuracionAnillo + Galope.TiempoMaximoAtraso then
			estado.inicioAnillo = nil
			estado.esperaHasta = t + Galope.EsperaEntreGalopes
			estado.cadena = 0
			avisar(piloto, Nombres.Galope.Perdido)
		end

		-- No se recarga mientras galopa (ver ReglasEstamina.recargar).
		local galopando = estado.inicioAnillo ~= nil or t < estado.turboTerminaEn
		estado.estamina = ReglasEstamina.recargar(estado.estamina, dt, galopando, Estamina)

		-- Publicamos el estado en la mulita para que el cliente lo vea.
		-- La estamina va redondeada hacia abajo: alcanza para la barra y cambia
		-- muchas menos veces (menos mensajes por internet).
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita ~= nil then
			ponerAtributo(mulita, "Estamina", math.floor(estado.estamina))
			ponerAtributo(mulita, "EsperaHasta", estado.esperaHasta)
			ponerAtributo(mulita, "TurboHasta", estado.turboTerminaEn)
			ponerAtributo(mulita, "TurboVelocidadExtra", estado.velocidadExtra)
			ponerAtributo(mulita, "CadenaPerfectos", estado.cadena)
		end
	end
end

-- ── Pilotos que entran y salen ──────────────────────────────────────────────
local function alAgregarPiloto(piloto: Piloto)
	-- Empieza con la barra llena para poder galopar en la largada.
	estados[piloto] = {
		estamina = Estamina.Maxima,
		inicioAnillo = nil,
		turboTerminaEn = 0,
		velocidadExtra = 0,
		esperaHasta = 0,
		cadena = 0,
	}
end

local function alQuitarPiloto(piloto: Piloto)
	estados[piloto] = nil
end

-- Llena la estamina (poder Alfalfa cósmica).
function ControlGalope.llenarEstamina(piloto: Piloto)
	local estado = estados[piloto]
	if estado ~= nil then
		estado.estamina = Estamina.Maxima
	end
end

-- Da un turbo de "extra" velocidad por "duracion" segundos (premio de los
-- duelos).
-- Usa los mismos atributos que el turbo del galope, así la validación de
-- velocidad y el seguimiento de la carrera ya lo aceptan. Si ya había un turbo
-- más fuerte, se queda el más fuerte.
function ControlGalope.darTurbo(piloto: Piloto, duracion: number, extra: number)
	local estado = estados[piloto]
	if estado == nil then
		return
	end
	local t = ahora()
	if t < estado.turboTerminaEn then
		extra = math.max(extra, estado.velocidadExtra)
	end
	estado.turboTerminaEn = math.max(estado.turboTerminaEn, t + duracion)
	estado.velocidadExtra = extra
	RegistroVelocidad.anotar(piloto, string.format("turbo del duelo: +%.0f por %.1f s", extra, duracion))
end

-- Un súper turbo de regalo (premio del evento de duelo): el mismo turbo de
-- arriba, más la estela arcoíris y los efectos de pantalla del súper turbo
-- (atributo SuperTurboHasta), como el que se gana con la alfalfa.
function ControlGalope.darSuperTurbo(piloto: Piloto, duracion: number, extra: number)
	ControlGalope.darTurbo(piloto, duracion, extra)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		mulita:SetAttribute("SuperTurboHasta", ahora() + duracion)
		ponerEstela(mulita, duracion)
	end
end

-- Llena la estamina y borra galopes a medias. La partida lo usa antes de cada
-- largada para que todos salgan en igualdad de condiciones.
function ControlGalope.reiniciarEstamina(piloto: Piloto)
	local estado = estados[piloto]
	if estado == nil then
		return
	end
	estado.estamina = Estamina.Maxima
	estado.inicioAnillo = nil
	estado.turboTerminaEn = 0
	estado.esperaHasta = 0
	estado.cadena = 0
end

-- Arranca el control del galope. Se llama una sola vez, desde Principal.
function ControlGalope.iniciar()
	-- Con límite de mensajes por segundo (ver LimiteMensajes).
	-- Lo que manda un jugador se traduce a su piloto.
	LimiteMensajes.conectar(IniciarGalope, function(jugador: Player)
		local piloto = Pilotos.deJugador(jugador)
		if piloto ~= nil then
			ControlGalope.empezar(piloto)
		end
	end)
	LimiteMensajes.conectar(ConfirmarGalope, function(jugador: Player)
		local piloto = Pilotos.deJugador(jugador)
		if piloto ~= nil then
			ControlGalope.confirmar(piloto)
		end
	end)
	RunService.Heartbeat:Connect(alPasarCuadro)
	Pilotos.alAgregar(alAgregarPiloto)
	Pilotos.alQuitar(alQuitarPiloto)
end

return ControlGalope
