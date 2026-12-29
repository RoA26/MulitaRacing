--!strict
-- ControlDuelo
-- El duelo de flechas "GO BEYOND" en el servidor (las reglas están en
-- ReglasDuelo y los números en ConfiguracionDuelo): una vez por carrera,
-- cuando el que va primero pasa un punto al azar de la mitad de la carrera.
-- Entran todos los que siguen corriendo. (Antes había también un poder
-- "¡Pique!" que retaba a 3 rivales; ahora el pique es una pasiva del galope,
-- ver ReglasPique.)
-- Mientras dura:
--   - se corre a velocidad normal: la cámara lenta (LentoHasta de
--     EstadoPartida) solo se pone si FactorLento es menor que 1;
--   - los participantes tienen el atributo EnDuelo en su mulita: el control
--     de velocidad no castiga (ValidarVelocidad), el rebufo no cuenta y, si
--     no tocan la dirección, una ayuda suave los mantiene en la pista;
--   - cada flecha se manda a los jugadores recién cuando sale, y se juzga con
--     la hora del servidor. El cliente solo dice "en la flecha 3 apreté ▶".
-- Al final da los premios (ControlGalope) y avisa a todos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionDuelo = require(ReplicatedStorage.Compartido.ConfiguracionDuelo)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ControlGalope = require(script.Parent.ControlGalope)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local ReglasDuelo = require(script.Parent.ReglasDuelo)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local C = ConfiguracionDuelo
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local TeclaDuelo = Remotos:WaitForChild("TeclaDuelo") :: RemoteEvent
local AvisoDuelo = Remotos:WaitForChild("AvisoDuelo") :: RemoteEvent

local ControlDuelo = {}

local azar = Random.new()
local function aleatorio(): number
	return azar:NextNumber()
end

-- El duelo en curso (solo uno a la vez) y sus datos.
local duelo: ReglasDuelo.Duelo<Piloto>? = nil
-- Cuántas flechas ya se mandaron a los jugadores y de cuántas se avisó el
-- marcador (para hacerlo una sola vez cada una).
local mandadas = 0
local marcadas = 0
-- Respuestas que van a dar las IA: { hora, piloto, indice, simbolo }.
local respuestasIA: { { hora: number, piloto: Piloto, indice: number, simbolo: string } } = {}
-- Cuándo puede empezar otro duelo.
local proximoDuelo = 0
-- El evento de esta carrera: en qué fracción ocurre y si ya pasó.
local momentoEvento = 0.5
local eventoHecho = false
-- Cuándo terminó el último duelo (os.clock).
local finDuelo = -math.huge

local function enCarrera(): boolean
	return EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera
end

-- ¿Puede entrar a un duelo? Corre, no terminó y su mulita está en juego.
local function puedeParticipar(piloto: Piloto): boolean
	local corredor = SeguimientoCarrera.obtener(piloto)
	if corredor == nil or corredor.terminado then
		return false
	end
	local mulita = ServicioMulitas.obtener(piloto)
	return mulita ~= nil and not mulita.Anchored
end

-- ¿Hay un duelo en curso? (ControlPoderes no deja empezar un MaxSpeed.)
function ControlDuelo.enCurso(): boolean
	return duelo ~= nil
end

-- Segundos desde que terminó el último duelo (enorme si no hubo ninguno).
-- El Doom no se puede usar justo después de un GO BEYOND.
function ControlDuelo.segundosDesdeFin(): number
	return os.clock() - finDuelo
end

-- Marca (o desmarca) a un participante. "tapadoHasta": hasta qué hora su
-- pantalla queda tapada por las franjas grandes.
local function marcar(piloto: Piloto, valor: boolean, tapadoHasta: number?)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		mulita:SetAttribute("EnDuelo", if valor then true else nil)
		mulita:SetAttribute("TapadoHasta", if valor then tapadoHasta else nil)
	end
end

-- Lo que ven los clientes de cada participante: nombre, si es jugador (su
-- UserId, para la foto del avatar), el nombre de su mulita (para copiar su
-- carromula en las franjas y ponerle la marca sobre la cabeza) y aciertos.
local function participantesEnDatos(d: ReglasDuelo.Duelo<Piloto>): { { Nombre: string, UserId: number?, Mulita: string?, Aciertos: number } }
	local lista = {}
	for piloto, p in d.participantes do
		local jugador = piloto.jugador
		local mulita = ServicioMulitas.obtener(piloto)
		table.insert(lista, {
			Nombre = piloto.nombre,
			UserId = if jugador ~= nil then jugador.UserId else nil,
			Mulita = if mulita ~= nil then mulita.Name else nil,
			Aciertos = p.aciertos,
		})
	end
	table.sort(lista, function(a, b)
		return a.Nombre < b.Nombre
	end)
	return lista
end

-- Planea las respuestas de una IA (ver ReglasDuelo.planIA).
local function planearIA(d: ReglasDuelo.Duelo<Piloto>, piloto: Piloto)
	local datos = C.IA[piloto.dificultad or "Normal"] or C.IA.Normal
	for _, paso in ReglasDuelo.planIA(ReglasDuelo.tiempos(C), datos, aleatorio) do
		local flecha = d.flechas[paso.indice]
		local simbolo = flecha.simbolo
		if not paso.acierta then
			-- Una flecha equivocada cualquiera.
			local otras = {}
			for _, otro in C.Simbolos do
				if otro ~= flecha.simbolo then
					table.insert(otras, otro)
				end
			end
			simbolo = otras[azar:NextInteger(1, #otras)]
		end
		table.insert(respuestasIA, { hora = flecha.abre + paso.espera, piloto = piloto, indice = paso.indice, simbolo = simbolo })
	end
end

-- Empieza el duelo con estos participantes (ya revisados).
local function empezar(quienes: { Piloto })
	local ahora = Reloj.ahora()
	local d = ReglasDuelo.nuevo(quienes, ahora, C.Evento.Aviso, ReglasDuelo.secuencia(aleatorio, C), C)
	duelo = d
	mandadas = 0
	marcadas = 0
	table.clear(respuestasIA)
	-- Cámara lenta para todos desde el aviso hasta el final, solo si está
	-- encendida (FactorLento < 1). Hoy no: se responde corriendo.
	if C.FactorLento < 1 then
		EstadoPartida:SetAttribute("LentoHasta", d.termina + C.MargenLagMaximo)
	end
	-- Las franjas ya no tapan la pantalla (SegundosTapado 0): nadie maneja
	-- a ciegas ni queda protegido de golpes.
	local tapadoHasta = if C.Evento.SegundosTapado > 0 then ahora + C.Evento.SegundosTapado else nil
	for _, piloto in quienes do
		marcar(piloto, true, tapadoHasta)
		RegistroVelocidad.anotar(piloto, "entra al evento de duelo")
		if piloto.jugador == nil then
			planearIA(d, piloto)
		end
	end
	local tiempos = ReglasDuelo.tiempos(C)
	AvisoDuelo:FireAllClients("Empieza", {
		Tipo = "Evento",
		Participantes = participantesEnDatos(d),
		Revela = d.revela,
		Termina = d.termina,
		Flechas = #d.flechas,
		Tiempos = tiempos,
	})
end

-- Los jugadores que están en el duelo.
local function jugadoresEn(d: ReglasDuelo.Duelo<Piloto>): { Player }
	local lista = {}
	for piloto in d.participantes do
		if piloto.jugador ~= nil then
			table.insert(lista, piloto.jugador)
		end
	end
	return lista
end

local function cerrar(d: ReglasDuelo.Duelo<Piloto>)
	local resultado: { [string]: any } = { Tipo = "Evento" }
	local tabla: { { [string]: any } } = {}
	local premios = ReglasDuelo.premiosEvento(d, #C.Evento.Premios)
	for _, fila in ReglasDuelo.puestos(d) do
		local piloto = fila.quien
		local numero = premios[piloto]
		if numero ~= nil and Pilotos.existe(piloto) then
			local premio = C.Evento.Premios[numero]
			ControlGalope.darSuperTurbo(piloto, premio.Duracion, premio.VelocidadExtra)
		end
		table.insert(tabla, { Nombre = piloto.nombre, Aciertos = fila.aciertos, Puesto = fila.puesto, Premio = numero })
	end
	resultado.Tabla = tabla
	resultado.Flechas = #d.flechas
	for piloto in d.participantes do
		marcar(piloto, false)
	end
	AvisoDuelo:FireAllClients("Resultado", resultado)
	duelo = nil
	finDuelo = os.clock()
	table.clear(respuestasIA)
	proximoDuelo = Reloj.ahora() + C.EsperaEntreDuelos
end

-- ── Evento ───────────────────────────────────────────────────────────────────

local function revisarEvento()
	if not C.Evento.Activado or eventoHecho then
		return
	end
	local lista = SeguimientoCarrera.lista()
	local primero = 0
	for _, corredor in lista do
		primero = math.max(primero, SeguimientoCarrera.fraccion(corredor))
	end
	if primero < momentoEvento then
		return
	end
	-- Si se pasó (por ejemplo, no había nadie que pudiera participar), se
	-- suspende: nunca cerca de la meta.
	if primero > C.Evento.LimiteFraccion then
		eventoHecho = true
		return
	end
	local quienes = {}
	for _, corredor in lista do
		if puedeParticipar(corredor.piloto) then
			table.insert(quienes, corredor.piloto)
		end
	end
	eventoHecho = true
	if #quienes >= C.Evento.MinimoParticipantes then
		empezar(quienes)
	end
end

-- ── Cada cuadro ──────────────────────────────────────────────────────────────

local function alPasarCuadro()
	local ahora = Reloj.ahora()
	local d = duelo
	if d == nil then
		if enCarrera() and ahora >= proximoDuelo then
			revisarEvento()
		end
		return
	end
	-- Cada flecha, a los jugadores, recién cuando sale (antes no: así nadie
	-- puede saberla de antemano).
	while mandadas < #d.flechas and ahora >= d.flechas[mandadas + 1].abre do
		mandadas += 1
		local flecha = d.flechas[mandadas]
		for _, jugador in jugadoresEn(d) do
			AvisoDuelo:FireClient(jugador, "Flecha", mandadas, flecha.simbolo, flecha.cierra)
		end
	end
	-- Las respuestas de las IA, a su hora.
	local i = 1
	while i <= #respuestasIA do
		local r = respuestasIA[i]
		if ahora >= r.hora then
			ReglasDuelo.responder(d, r.piloto, r.indice, r.simbolo, ahora, ReglasDuelo.margen(nil, C), C)
			table.remove(respuestasIA, i)
		else
			i += 1
		end
	end
	-- Al cerrarse cada flecha: el marcador (los aciertos de todos).
	while marcadas < mandadas and ReglasDuelo.flechaCerrada(d, marcadas + 1, ahora, C) do
		marcadas += 1
		local datos = participantesEnDatos(d)
		for _, jugador in jugadoresEn(d) do
			AvisoDuelo:FireClient(jugador, "Marcador", marcadas, datos)
		end
	end
	if ReglasDuelo.terminado(d, ahora, C) then
		cerrar(d)
	end
end

-- Un jugador respondió una flecha.
local function alTecla(jugador: Player, indice: any, simbolo: any)
	local d = duelo
	local piloto = Pilotos.deJugador(jugador)
	if d == nil or piloto == nil then
		return
	end
	-- El margen por lag es su ping, con tope (ver ReglasDuelo.margen).
	local bien, ping = pcall(function()
		return jugador:GetNetworkPing()
	end)
	local margen = ReglasDuelo.margen(if bien then ping else nil, C)
	local que = ReglasDuelo.responder(d, piloto, indice, simbolo, Reloj.ahora(), margen, C)
	if que == "acierto" or que == "fallo" then
		-- Para que la pantalla marque la flecha en verde o en rojo.
		AvisoDuelo:FireClient(jugador, "Respuesta", indice, que)
	end
end

-- Al cambiar de fase: no queda ningún duelo a medias, y cada carrera elige
-- de nuevo el momento de su evento.
local function alCambiarFase()
	local d = duelo
	if d ~= nil then
		for piloto in d.participantes do
			marcar(piloto, false)
		end
		AvisoDuelo:FireAllClients("Cancelado")
	end
	duelo = nil
	finDuelo = os.clock()
	table.clear(respuestasIA)
	proximoDuelo = 0
	momentoEvento = ReglasDuelo.momentoEvento(C.Evento.DesdeFraccion, C.Evento.HastaFraccion, aleatorio)
	eventoHecho = false
	EstadoPartida:SetAttribute("LentoHasta", nil)
end

-- Solo en Studio, para probar: poner el atributo PruebaDuelo de
-- EstadoPartida en "Evento" hace que el evento ocurra ya. En el juego
-- publicado no hace nada.
local function alPedirPrueba()
	local que = EstadoPartida:GetAttribute("PruebaDuelo")
	if que == nil then
		return
	end
	EstadoPartida:SetAttribute("PruebaDuelo", nil)
	if que == "Evento" then
		momentoEvento = 0
		eventoHecho = false
		proximoDuelo = 0
	end
end

function ControlDuelo.iniciar()
	LimiteMensajes.conectar(TeclaDuelo, alTecla)
	RunService.Heartbeat:Connect(alPasarCuadro)
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
	if RunService:IsStudio() then
		EstadoPartida:GetAttributeChangedSignal("PruebaDuelo"):Connect(alPedirPrueba)
	end
	-- Si alguien se va o termina la carrera en medio de un duelo, sale del
	-- duelo: no cuenta para nada y el duelo sigue para los demás.
	Pilotos.alQuitar(function(piloto: Piloto)
		local d = duelo
		if d ~= nil then
			ReglasDuelo.quitar(d, piloto)
		end
		for i = #respuestasIA, 1, -1 do
			if respuestasIA[i].piloto == piloto then
				table.remove(respuestasIA, i)
			end
		end
	end)
	-- Players solo hace falta para el tipo de "jugador"; se lee para que un
	-- jugador que se fue no reciba mensajes (FireClient a alguien que ya no
	-- está daría error).
	Players.PlayerRemoving:Connect(function(jugador: Player)
		local piloto = Pilotos.deJugador(jugador)
		local d = duelo
		if piloto ~= nil and d ~= nil then
			ReglasDuelo.quitar(d, piloto)
		end
	end)
	alCambiarFase()
end

return ControlDuelo
