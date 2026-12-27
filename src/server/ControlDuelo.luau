--!strict
-- ControlDuelo
-- Los duelos de flechas en el servidor (las reglas están en ReglasDuelo y los
-- números en ConfiguracionDuelo). Hay dos, y nunca a la vez:
--   - El evento "LAS PALABRAS NO IMPORTAN": una vez por carrera, cuando el
--     que va primero pasa un punto al azar de la mitad de la carrera. Entran
--     todos los que siguen corriendo.
--   - El poder "¡PIQUE!": ControlPoderes llama a ControlDuelo.retar, que mete
--     al que lo usó y a hasta 3 rivales cercanos.
-- Mientras dura un duelo:
--   - cámara lenta para toda la carrera (atributo LentoHasta de EstadoPartida,
--     que lee ManejoArcade);
--   - los participantes tienen el atributo EnDuelo en su mulita: no reciben
--     golpes (Mulitas.protegida), su manejo va solo por la pista (ManejoMulita)
--     y el control de velocidad no castiga (ValidarVelocidad);
--   - cada flecha se manda a los jugadores recién cuando sale, y se juzga con
--     la hora del servidor. El cliente solo dice "en la flecha 3 apreté ▶".
-- Ningún duelo empieza mientras alguien juega un "Triple acierto" (el evento
-- espera a que termine; el pique queda guardado): nunca van a la vez.
-- Al final da los premios (ControlGalope) y avisa a todos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionDuelo = require(ReplicatedStorage.Compartido.ConfiguracionDuelo)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ControlGalope = require(script.Parent.ControlGalope)
local ControlTripleAcierto = require(script.Parent.ControlTripleAcierto)
local EventosProgreso = require(script.Parent.EventosProgreso)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local ReglasDuelo = require(script.Parent.ReglasDuelo)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto
type Tipo = "Evento" | "Pique"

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
local tipo: Tipo = "Evento"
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

-- ¿Hay un duelo en curso? (ControlPoderes no deja empezar un triple acierto.)
function ControlDuelo.enCurso(): boolean
	return duelo ~= nil
end

local function marcar(piloto: Piloto, valor: boolean)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		mulita:SetAttribute("EnDuelo", if valor then true else nil)
	end
end

-- Lo que ven los clientes de cada participante: nombre, si es jugador (su
-- UserId, para la foto del avatar) y aciertos.
local function participantesEnDatos(d: ReglasDuelo.Duelo<Piloto>): { { Nombre: string, UserId: number?, Aciertos: number } }
	local lista = {}
	for piloto, p in d.participantes do
		local jugador = piloto.jugador
		table.insert(lista, {
			Nombre = piloto.nombre,
			UserId = if jugador ~= nil then jugador.UserId else nil,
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

-- Empieza un duelo con estos participantes (ya revisados).
local function empezar(nuevoTipo: Tipo, quienes: { Piloto }, retador: Piloto?)
	local ahora = Reloj.ahora()
	local aviso = if nuevoTipo == "Evento" then C.Evento.Aviso else C.Pique.Aviso
	local d = ReglasDuelo.nuevo(quienes, ahora, aviso, ReglasDuelo.secuencia(aleatorio, C), C)
	duelo = d
	tipo = nuevoTipo
	mandadas = 0
	marcadas = 0
	table.clear(respuestasIA)
	-- Cámara lenta para todos desde el aviso hasta el final.
	EstadoPartida:SetAttribute("LentoHasta", d.termina + C.MargenLagMaximo)
	for _, piloto in quienes do
		marcar(piloto, true)
		RegistroVelocidad.anotar(piloto, if nuevoTipo == "Evento" then "entra al evento de duelo" else "entra a un pique")
		if piloto.jugador == nil then
			planearIA(d, piloto)
		end
	end
	local tiempos = ReglasDuelo.tiempos(C)
	AvisoDuelo:FireAllClients("Empieza", {
		Tipo = nuevoTipo,
		Retador = if retador ~= nil then retador.nombre else nil,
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
	local resultado: { [string]: any } = { Tipo = tipo }
	local tabla: { { [string]: any } } = {}
	if tipo == "Evento" then
		local premios = ReglasDuelo.premiosEvento(d, #C.Evento.Premios)
		for _, fila in ReglasDuelo.puestos(d) do
			local piloto = fila.quien
			local numero = premios[piloto]
			if numero ~= nil and Pilotos.existe(piloto) then
				local premio = C.Evento.Premios[numero]
				ControlGalope.darSuperTurbo(piloto, premio.Duracion, premio.VelocidadExtra)
				if numero == 1 then
					-- Misiones diarias ("gana un duelo").
					EventosProgreso.avisar(piloto.jugador, "Duelos")
				end
			end
			table.insert(tabla, { Nombre = piloto.nombre, Aciertos = fila.aciertos, Puesto = fila.puesto, Premio = numero })
		end
	else
		local ganadores, aciertos, perfecto = ReglasDuelo.ganadoresPique(d)
		local nombres = {}
		for _, piloto in ganadores do
			if Pilotos.existe(piloto) then
				ControlGalope.darTurbo(piloto, C.Pique.Premio.Duracion, C.Pique.Premio.VelocidadExtra)
				EventosProgreso.avisar(piloto.jugador, "Duelos")
			end
			table.insert(nombres, piloto.nombre)
		end
		for _, fila in ReglasDuelo.puestos(d) do
			table.insert(tabla, { Nombre = fila.quien.nombre, Aciertos = fila.aciertos, Puesto = fila.puesto })
		end
		resultado.Ganadores = nombres
		resultado.Aciertos = aciertos
		resultado.Perfecto = perfecto
	end
	resultado.Tabla = tabla
	resultado.Flechas = #d.flechas
	for piloto in d.participantes do
		marcar(piloto, false)
	end
	AvisoDuelo:FireAllClients("Resultado", resultado)
	duelo = nil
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
	-- Alguien juega un triple acierto: el evento espera a que termine.
	if ControlTripleAcierto.alguno() then
		return
	end
	-- Si se pasó (había un pique y esperó demasiado), se suspende: nunca
	-- cerca de la meta.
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
		empezar("Evento", quienes, nil)
	end
end

-- ── Pique ────────────────────────────────────────────────────────────────────

-- El poder "¡PIQUE!": reta a los rivales más cercanos (hasta MaximoRivales,
-- dentro de Radio). Devuelve si empezó: si no hay nadie cerca, u otro duelo
-- está en curso, el poder no se gasta (ControlPoderes lo deja guardado).
function ControlDuelo.retar(piloto: Piloto): boolean
	if not C.Pique.Activado or not enCarrera() or duelo ~= nil or Reloj.ahora() < proximoDuelo then
		return false
	end
	if ControlTripleAcierto.alguno() then
		return false
	end
	if not puedeParticipar(piloto) then
		return false
	end
	local suya = ServicioMulitas.obtener(piloto)
	if suya == nil then
		return false
	end
	local cerca: { { piloto: Piloto, distancia: number } } = {}
	for _, corredor in SeguimientoCarrera.lista() do
		local otro = corredor.piloto
		if otro ~= piloto and puedeParticipar(otro) then
			local mulita = ServicioMulitas.obtener(otro)
			if mulita ~= nil then
				local distancia = (mulita.Position - suya.Position).Magnitude
				if distancia <= C.Pique.Radio then
					table.insert(cerca, { piloto = otro, distancia = distancia })
				end
			end
		end
	end
	if #cerca == 0 then
		return false
	end
	table.sort(cerca, function(a, b)
		return a.distancia < b.distancia
	end)
	local quienes = { piloto }
	for i = 1, math.min(#cerca, C.Pique.MaximoRivales) do
		table.insert(quienes, cerca[i].piloto)
	end
	empezar("Pique", quienes, piloto)
	return true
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
	-- Al cerrarse cada flecha: el marcador (los aciertos de todos), para las
	-- franjas del pique.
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
	table.clear(respuestasIA)
	proximoDuelo = 0
	momentoEvento = ReglasDuelo.momentoEvento(C.Evento.DesdeFraccion, C.Evento.HastaFraccion, aleatorio)
	eventoHecho = false
	EstadoPartida:SetAttribute("LentoHasta", nil)
end

-- Solo en Studio, para probar: poner el atributo PruebaDuelo de
-- EstadoPartida en "Evento" hace que el evento ocurra ya; en "Pique", que el
-- primer jugador use un pique (sin gastar poder). En el juego publicado no
-- hace nada.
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
	elseif que == "Pique" then
		proximoDuelo = 0
		for _, jugador in Players:GetPlayers() do
			local piloto = Pilotos.deJugador(jugador)
			if piloto ~= nil and ControlDuelo.retar(piloto) then
				return
			end
		end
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
