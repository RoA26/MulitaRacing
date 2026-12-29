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
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local EventosProgreso = require(script.Parent.EventosProgreso)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local ReglasEstamina = require(script.Parent.ReglasEstamina)
local ReglasGalope = require(script.Parent.ReglasGalope)
local ReglasPique = require(script.Parent.ReglasPique)
local ReglasVive200 = require(script.Parent.ReglasVive200)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local Estamina = ConfiguracionMulita.Estamina
local Galope = ConfiguracionMulita.Galope
local SuperTurbo = ConfiguracionMulita.SuperTurbo
local Pique = ConfiguracionMulita.Pique
local Vive200 = ConfiguracionPoderes.Vive200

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
	-- La carga del pique (ver ReglasPique).
	pique: ReglasPique.Estado,
	-- ¿El último pique se cargó solo con perfectos?
	piquePelero: boolean,
	-- Vive200: hasta cuándo dura, el nivel de la racha y, en pausa (GO
	-- BEYOND), los segundos que quedaban.
	vive200Hasta: number,
	vive200Nivel: number,
	vive200Pausa: number?,
	-- ¿El anillo abierto se abrió con Vive200 activo? (Ese galope sigue
	-- sus reglas aunque el poder termine antes de confirmarlo.)
	anilloVive200: boolean,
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

-- La espera entre galopes: a la mitad con el pique activo.
local function esperaEntreGalopes(estado: EstadoGalope, t: number): number
	return ReglasPique.espera(Galope.EsperaEntreGalopes, ReglasPique.activo(estado.pique, t), Pique)
end

-- Publica la carga y el pique en la mulita. PiquePelero va antes que
-- PiqueHasta: quien vea cambiar PiqueHasta ya sabe si fue con pelos.
local function publicarPique(piloto: Piloto, estado: EstadoGalope)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		ponerAtributo(mulita, "PiqueCarga", estado.pique.carga)
		if mulita:GetAttribute("PiquePelero") ~= estado.piquePelero then
			mulita:SetAttribute("PiquePelero", estado.piquePelero)
		end
		ponerAtributo(mulita, "PiqueHasta", estado.pique.hasta)
	end
end

-- Publica Vive200 en la mulita. En pausa, Vive200Hasta queda como estaba
-- y Vive200Pausa dice cuánto quedaba (los clientes lo muestran quieto).
local function publicarVive200(piloto: Piloto, estado: EstadoGalope)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		ponerAtributo(mulita, "Vive200Hasta", estado.vive200Hasta)
		ponerAtributo(mulita, "Vive200Nivel", estado.vive200Nivel)
		if mulita:GetAttribute("Vive200Pausa") ~= estado.vive200Pausa then
			mulita:SetAttribute("Vive200Pausa", estado.vive200Pausa)
		end
	end
end

local function vive200Activo(estado: EstadoGalope, t: number): boolean
	return ReglasVive200.activo(estado.vive200Hasta, estado.vive200Pausa, t)
end

-- Suma el galope a la carga del pique; si se llena, se activa.
local function cargarPique(piloto: Piloto, estado: EstadoGalope, resultado: string, t: number, factor: number?)
	local config = Pique
	if factor ~= nil and factor ~= 1 then
		-- Vive200: cada galope carga una parte de lo normal.
		local copia = table.clone(Pique) :: any
		copia.PorPerfecto = Pique.PorPerfecto * factor
		copia.PorDebil = Pique.PorDebil * factor
		config = copia
	end
	local nuevo, seActivo, pelero = ReglasPique.sumar(estado.pique, resultado, t, config)
	estado.pique = nuevo
	if seActivo then
		estado.piquePelero = pelero
		-- La espera que ya corría (la de este galope, que se cuenta desde que
		-- termina su turbo) también queda a la mitad.
		estado.esperaHasta = math.min(estado.esperaHasta, estado.turboTerminaEn + esperaEntreGalopes(estado, t))
		RegistroVelocidad.anotar(piloto, if pelero then "pique (dejó el pelero)" else "pique")
		-- Misiones ("mete el pique").
		EventosProgreso.avisar(piloto.jugador, "Pique")
	end
	publicarPique(piloto, estado)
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
	-- Vive200: sin estamina, sin espera y sin esperar que termine el turbo.
	local conVive200 = vive200Activo(estado, t)
	if conVive200 then
		sinTurbo, yaEspero, alcanzaEstamina = true, true, true
	end

	if not (tieneMulita and anilloCerrado and sinTurbo and yaEspero and alcanzaEstamina) then
		-- Avisamos al cliente para que borre el anillo que ya empezó a dibujar.
		avisar(piloto, Nombres.Galope.Rechazado)
		return
	end

	-- Se cobra al empezar (ver ConfiguracionMulita: así no se puede cancelar
	-- gratis). Con Vive200 no se cobra.
	if not conVive200 then
		estado.estamina = ReglasEstamina.cobrar(estado.estamina, Estamina)
	end
	estado.inicioAnillo = t
	estado.anilloVive200 = conVive200
end

-- ── Galope con Vive200 ───────────────────────────────────────────────────────
-- Sin espera: el siguiente anillo se puede abrir ya. Perfecto sube el
-- nivel (y su turbo); débil o perdido lo vuelven a 0. Un débil nunca baja
-- un turbo más fuerte que siga andando.
local function confirmarVive200(piloto: Piloto, estado: EstadoGalope, resultado: string, t: number)
	estado.vive200Nivel = ReglasVive200.nivelSiguiente(estado.vive200Nivel, resultado, Vive200)
	estado.esperaHasta = t
	if resultado ~= Nombres.Galope.Perdido then
		local extra, duracion
		if resultado == Nombres.Galope.Perfecto then
			extra, duracion = ReglasVive200.turboDe(estado.vive200Nivel, Vive200), Vive200.DuracionTurbo
			EventosProgreso.avisar(piloto.jugador, "Perfectos")
		else
			extra, duracion = Galope.Debil.VelocidadExtra, Galope.Debil.Duracion
		end
		estado.velocidadExtra, estado.turboTerminaEn =
			ReglasVive200.combinar(estado.velocidadExtra, estado.turboTerminaEn, extra, t + duracion, t)
		RegistroVelocidad.anotar(piloto, string.format("Vive200 %s (nivel %d): +%.0f", resultado, estado.vive200Nivel, estado.velocidadExtra))
		cargarPique(piloto, estado, resultado, t, Vive200.FactorPique)
		-- Desde el nivel 3, la estela arcoíris (dura lo que el turbo).
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita ~= nil and estado.vive200Nivel >= Vive200.NivelEstela and resultado == Nombres.Galope.Perfecto then
			ponerEstela(mulita, duracion)
		end
	end
	-- Un anillo abierto con Vive200 que se confirma cuando el poder ya
	-- terminó: da su turbo, pero no deja nivel colgado.
	if not vive200Activo(estado, t) then
		estado.vive200Nivel = 0
	end
	publicarVive200(piloto, estado)
	avisar(piloto, resultado)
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
	if estado.anilloVive200 then
		estado.anilloVive200 = false
		confirmarVive200(piloto, estado, resultado, t)
		return
	end
	if resultado == Nombres.Galope.Perdido then
		-- Doble toque demasiado rápido, o demasiado tarde (normalmente el bucle de
		-- abajo ya lo habría dado por perdido, pero el mensaje pudo llegar justo
		-- entre dos vueltas del bucle). La estamina ya se cobró al empezar.
		estado.esperaHasta = t + esperaEntreGalopes(estado, t)
		avisar(piloto, resultado)
		return
	end

	local turbo = if resultado == Nombres.Galope.Perfecto then Galope.Perfecto else Galope.Debil
	if resultado == Nombres.Galope.Perfecto then
		-- Misiones diarias ("haz 10 galopes perfectos").
		EventosProgreso.avisar(piloto.jugador, "Perfectos")
	end
	local duracion, extra = turbo.Duracion, turbo.VelocidadExtra

	estado.turboTerminaEn = t + duracion
	estado.velocidadExtra = extra
	RegistroVelocidad.anotar(
		piloto,
		string.format("%s: +%.0f por %.1f s", "galope " .. resultado, extra, duracion)
	)
	-- La espera se cuenta desde que TERMINA el turbo, para no poder encadenarlos.
	estado.esperaHasta = estado.turboTerminaEn + esperaEntreGalopes(estado, t)
	cargarPique(piloto, estado, resultado, t)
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
			if estado.anilloVive200 then
				-- Perdido con Vive200: nivel 0, sin espera.
				estado.anilloVive200 = false
				confirmarVive200(piloto, estado, Nombres.Galope.Perdido, t)
			else
				estado.esperaHasta = t + esperaEntreGalopes(estado, t)
				avisar(piloto, Nombres.Galope.Perdido)
			end
		end

		-- Vive200: en pausa mientras corre GO BEYOND (EnDuelo), y al
		-- terminar el tiempo, nivel 0 y vuelve la espera de siempre.
		local mulitaVive = ServicioMulitas.obtener(piloto)
		if estado.vive200Hasta > 0 then
			local enDuelo = mulitaVive ~= nil and mulitaVive:GetAttribute("EnDuelo") == true
			local pausa = estado.vive200Pausa
			if enDuelo and pausa == nil and t < estado.vive200Hasta then
				estado.vive200Pausa = estado.vive200Hasta - t
				publicarVive200(piloto, estado)
			elseif not enDuelo and pausa ~= nil then
				estado.vive200Hasta = t + pausa
				estado.vive200Pausa = nil
				publicarVive200(piloto, estado)
			elseif pausa == nil and t >= estado.vive200Hasta then
				estado.vive200Hasta = 0
				estado.vive200Nivel = 0
				estado.esperaHasta = math.max(estado.esperaHasta, estado.turboTerminaEn + esperaEntreGalopes(estado, t))
				publicarVive200(piloto, estado)
			end
		end

		-- No se recarga mientras galopa (ver ReglasEstamina.recargar).
		local galopando = estado.inicioAnillo ~= nil or t < estado.turboTerminaEn
		-- Con el pique activo se recarga al doble (como si pasara el doble de
		-- tiempo).
		local factor = ReglasPique.factorRecarga(ReglasPique.activo(estado.pique, t), Pique)
		estado.estamina = ReglasEstamina.recargar(estado.estamina, dt * factor, galopando, Estamina)

		-- Publicamos el estado en la mulita para que el cliente lo vea.
		-- La estamina va redondeada hacia abajo: alcanza para la barra y cambia
		-- muchas menos veces (menos mensajes por internet).
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita ~= nil then
			ponerAtributo(mulita, "Estamina", math.floor(estado.estamina))
			ponerAtributo(mulita, "EsperaHasta", estado.esperaHasta)
			ponerAtributo(mulita, "TurboHasta", estado.turboTerminaEn)
			ponerAtributo(mulita, "TurboVelocidadExtra", estado.velocidadExtra)
		end
		-- Si la mulita se creó de nuevo (cayó del mapa), recupera el pique.
		if mulita ~= nil and mulita:GetAttribute("PiqueHasta") == nil then
			publicarPique(piloto, estado)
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
		pique = ReglasPique.nuevo(),
		piquePelero = false,
		vive200Hasta = 0,
		vive200Nivel = 0,
		vive200Pausa = nil,
		anilloVive200 = false,
	}
end

local function alQuitarPiloto(piloto: Piloto)
	estados[piloto] = nil
end

-- Llena la estamina (la práctica, para que nadie se quede sin galope).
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
	RegistroVelocidad.anotar(piloto, string.format("turbo (duelo o MaxSpeed): +%.0f por %.1f s", extra, duracion))
end

-- Activa Vive200 por "duracion" segundos (el poder). El nivel empieza en 0.
function ControlGalope.activarVive200(piloto: Piloto, duracion: number)
	local estado = estados[piloto]
	if estado == nil then
		return
	end
	estado.vive200Hasta = ahora() + duracion
	estado.vive200Nivel = 0
	estado.vive200Pausa = nil
	RegistroVelocidad.anotar(piloto, string.format("Vive200 por %.0f s", duracion))
	publicarVive200(piloto, estado)
end

-- ¿Tiene Vive200 activo (y no en pausa)?
function ControlGalope.vive200Activo(piloto: Piloto): boolean
	local estado = estados[piloto]
	return estado ~= nil and vive200Activo(estado, ahora())
end

-- El turbo que lleva ahora (velocidad extra y hasta cuándo). Solo los
-- turbos de aquí (galope, MaxSpeed, súper turbo): Johnatan lo mira para
-- saber si se le escapó.
function ControlGalope.turboDe(piloto: Piloto): (number, number)
	local estado = estados[piloto]
	if estado == nil then
		return 0, 0
	end
	return estado.velocidadExtra, estado.turboTerminaEn
end

-- Un súper turbo (premio de MaxSpeed con los 3 aciertos y del evento de
-- duelo): el mismo turbo de arriba, más la estela arcoíris y los efectos de
-- pantalla del súper turbo (atributo SuperTurboHasta).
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
	-- El pique empieza en 0 en cada carrera.
	estado.pique = ReglasPique.nuevo()
	estado.piquePelero = false
	publicarPique(piloto, estado)
	estado.vive200Hasta, estado.vive200Nivel, estado.vive200Pausa = 0, 0, nil
	estado.anilloVive200 = false
	publicarVive200(piloto, estado)
end

-- Borra el pique (al terminar la carrera).
function ControlGalope.borrarPique(piloto: Piloto)
	local estado = estados[piloto]
	if estado == nil then
		return
	end
	estado.pique = ReglasPique.nuevo()
	estado.piquePelero = false
	publicarPique(piloto, estado)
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
