--!strict
-- Partida
-- El ciclo de juego, que se repite para siempre:
--   1. Lobby: espera a que alguien se apunte ("¡ME APUNTO!") y hace una
--      cuenta. Sin apuntados no hay cuenta ni carrera.
--   2. Cuenta regresiva: las mulitas, congeladas en la parrilla, esperan el 3-2-1.
--   3. Carrera: hasta que todos terminen (o se acabe el tiempo).
--   4. Fin: resultados en pantalla, y de vuelta al lobby.
-- Una copa (ServicioCopa) son varias de estas vueltas seguidas, con puntos:
-- se decide al terminar el lobby, por votación.
-- Todo lo decide el servidor. Los clientes solo leen la fase en
-- ReplicatedStorage.EstadoPartida (atributos "Fase" y "FinFase") y dibujan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionCopa = require(ReplicatedStorage.Compartido.ConfiguracionCopa)
local ConfiguracionIA = require(ReplicatedStorage.Compartido.ConfiguracionIA)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConfiguracionTienda = require(ReplicatedStorage.Compartido.ConfiguracionTienda)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local AmbientePista = require(script.Parent.AmbientePista)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ControladorIA = require(script.Parent.ControladorIA)
local ControlGalope = require(script.Parent.ControlGalope)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local Pilotos = require(script.Parent.Pilotos)
local ReglasCopa = require(script.Parent.ReglasCopa)
local ReglasParticipantes = require(script.Parent.ReglasParticipantes)
local ReglasSala = require(script.Parent.ReglasSala)
local ServicioSala = require(script.Parent.ServicioSala)
local ServicioCopa = require(script.Parent.ServicioCopa)
local ReglasTienda = require(script.Parent.ReglasTienda)
local ServicioDatos = require(script.Parent.ServicioDatos)
local EventosProgreso = require(script.Parent.EventosProgreso)
local ServicioMulitas = require(script.Parent.ServicioMulitas)
local TiposCarrera = require(ReplicatedStorage.Compartido.TiposCarrera)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local ResultadosCarrera = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ResultadosCarrera") :: RemoteEvent

type Piloto = Pilotos.Piloto

local Partida = {}

-- Se llenan en iniciar(). Los guardamos aparte con su tipo para no tener que
-- comprobar "nil" en cada función.
local mundo: ConstruirPista.Mundo
-- La pista de la próxima carrera (o de la actual). Rotan en orden.
local datos: ConstruirPista.DatosPista
local numeroPista = 1

-- Jugadores de la carrera actual y su lugar en la parrilla.
-- Vacía mientras se está en el lobby.
local participantes: { [Piloto]: number? } = {}

-- Carreras que corrió cada jugador. Con más de 8 jugadores, corren primero los
-- que corrieron menos. Ver ReglasParticipantes.
local carrerasCorridas: { [Player]: number } = {}

-- Los resultados de la última carrera (para quien entra durante la fase Fin).
local ultimosResultados: { TiposCarrera.Resultado }? = nil

local ahora = Reloj.ahora

-- Hora en que termina la cuenta regresiva en curso (nil = no hay). La usa la
-- salida lanzada para saber dónde va cada mulita en cada momento.
local finCuentaRegresiva: number? = nil

-- Publica la fase para los clientes. "finFase" es la hora (del reloj compartido)
-- en que termina la cuenta de esta fase, o 0 si no hay cuenta.
local function ponerFase(fase: string, finFase: number)
	EstadoPartida:SetAttribute("Fase", fase)
	EstadoPartida:SetAttribute("FinFase", finFase)
end

-- Pone un atributo en el jugador del piloto (los ven todos los clientes, para la
-- pantalla). Las IA no tienen pantalla: no hace nada.
local function ponerEnJugador(piloto: Piloto, nombre: string, valor: any)
	local jugador = piloto.jugador
	if jugador ~= nil then
		jugador:SetAttribute(nombre, valor)
	end
end

-- El último tramo va al jugador (para su pantalla y su música) y a
-- ServicioMulitas (para el sonido chistoso de un golpe, también de las IA).
local function ponerTramoFinal(piloto: Piloto, valor: boolean?)
	ponerEnJugador(piloto, "TramoFinal", valor)
	ServicioMulitas.marcarTramoFinal(piloto, valor == true)
end

-- ── Dónde aparece cada uno ──────────────────────────────────────────────────

-- Un lugar del lobby donde no haya otra mulita. Antes se usaba el número del
-- jugador en la lista, pero cuando alguien se va los números se corren y dos
-- jugadores podían aparecer uno dentro del otro.
local function lugarEnLobby(piloto: Piloto): CFrame
	local distanciaLibre = ConfiguracionPista.Lobby.Separacion / 2
	for _, lugar in mundo.lobby do
		local libre = true
		for _, otro in Pilotos.lista() do
			local mulita = ServicioMulitas.obtener(otro)
			if otro ~= piloto and mulita ~= nil and (mulita.Position - lugar.Position).Magnitude < distanciaLibre then
				libre = false
				break
			end
		end
		if libre then
			return lugar
		end
	end
	-- Todos ocupados (más jugadores que lugares): uno al azar.
	return mundo.lobby[math.random(1, #mundo.lobby)]
end

-- Le dice a ServicioMulitas dónde reaparece cada jugador según la fase:
-- los participantes en la pista, el resto en el lobby.
local function puntoDeReaparicion(piloto: Piloto): CFrame
	local lugar = participantes[piloto]
	if lugar == nil then
		return lugarEnLobby(piloto)
	end
	-- Durante la carrera, su último checkpoint. Antes (en la cuenta regresiva)
	-- todavía no hay seguimiento: su lugar en la parrilla.
	local corredor = SeguimientoCarrera.obtener(piloto)
	if corredor ~= nil then
		return corredor.ultimoPunto
	end
	return datos.parrilla[lugar]
end

-- ── 1. Lobby ────────────────────────────────────────────────────────────────

-- Elige la pista de la próxima carrera y lo publica (la pantalla del lobby
-- muestra cuál toca).
local function elegirPista(numero: number)
	numeroPista = ((numero - 1) % #mundo.pistas) + 1
	datos = mundo.pistas[numeroPista]
	EstadoPartida:SetAttribute("Pista", datos.nombre)
	-- Luz, aire y nubes del tema: ya en el lobby, así se nota a qué pista se va.
	AmbientePista.aplicar(datos.tema)
end

-- Los nombres de todas las pistas, en orden.
local function nombresPistas(): { string }
	local lista = {}
	for _, pista in mundo.pistas do
		table.insert(lista, pista.nombre)
	end
	return lista
end

-- El número de una pista por su nombre (nil si no existe).
local function numeroDePista(nombre: string): number?
	for i, pista in mundo.pistas do
		if pista.nombre == nombre then
			return i
		end
	end
	return nil
end

-- Espera hasta que alguien se apunte y termine la cuenta del lobby.
-- La pista también se vota en la sala (solo cuentan los votos de los
-- apuntados): la que va ganando se muestra (y su ambiente se pone) mientras
-- se espera. Con una copa en curso no se vota: la copa sigue la rotación.
local function esperarEnLobby()
	local finCuenta: number? = nil
	-- La que toca por turno: si los votos se emparejan, se vuelve a ella.
	local porTurno = datos.nombre
	while true do
		local t = ahora()
		local resumen = ServicioSala.resumen()
		-- Una copa sin nadie apuntado se cancela (si no, quedaría trabada).
		if ReglasSala.copaAbandonada(ServicioCopa.enCurso(), resumen) then
			ServicioCopa.cancelar()
		end
		if not ServicioCopa.enCurso() then
			local ganadora = ServicioSala.pistaGanadora(porTurno)
			local numero = numeroDePista(ganadora)
			if ganadora ~= datos.nombre and numero ~= nil then
				elegirPista(numero)
			end
		end

		-- La cuenta (ver ReglasSala.finCuenta): empieza con el primer apuntado,
		-- se cancela si se retiran todos y se acorta si la carrera se llena o
		-- si ya no falta nadie por responder. Entre dos carreras de una copa es
		-- más corta (los jugadores ya están) y no se vota pista.
		local enCopa = ServicioCopa.enCurso()
		local espera = if enCopa then ConfiguracionCopa.TiempoLobbyEntreCarreras else ConfiguracionCarrera.TiempoLobby
		finCuenta = ReglasSala.finCuenta(t, finCuenta, espera, resumen, not enCopa, ConfiguracionCarrera)
		if finCuenta ~= nil and t >= finCuenta then
			return
		end

		ponerFase(Nombres.Fases.Lobby, finCuenta or 0)
		task.wait(ConfiguracionCarrera.IntervaloRevisionLobby)
	end
end

-- ── 2. Largada ──────────────────────────────────────────────────────────────

-- Dónde va el lugar "lugar" de la parrilla ahora. Normalmente es su lugar fijo.
-- Con salida lanzada (Óvalo), las mulitas ruedan hacia la línea durante la
-- cuenta regresiva y llegan a su lugar justo con la bandera verde: antes de
-- eso, van tantos studs más atrás como les falta rodar.
local function lugarDeSalida(lugar: number): CFrame
	local fijo = datos.parrilla[lugar]
	local lanzada = datos.tema.SalidaLanzada
	if lanzada == nil then
		return fijo
	end
	local falta = if finCuentaRegresiva ~= nil
		then math.max(finCuentaRegresiva - ahora(), 0)
		else ConfiguracionCarrera.CuentaRegresiva
	-- En el espacio de la parrilla, +Z es "atrás".
	return fijo * CFrame.new(0, 0, lanzada.Velocidad * falta)
end

-- Salida lanzada: en cada cuadro, las mulitas que ruedan van derecho hacia la
-- línea a la velocidad del tema (la parte vertical se la deja a la gravedad).
local function empujarRodando()
	local lanzada = datos.tema.SalidaLanzada
	if lanzada == nil then
		return
	end
	local adelante = datos.parrilla[1].LookVector
	for piloto in participantes do
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita ~= nil and mulita:GetAttribute("Rodando") == true then
			local v = mulita.AssemblyLinearVelocity
			mulita.AssemblyLinearVelocity = Vector3.new(adelante.X * lanzada.Velocidad, v.Y, adelante.Z * lanzada.Velocidad)
		end
	end
end

-- Publica el orden de los corredores, de primero a último, para la pantalla
-- gigante del Óvalo (los clientes no saben los nombres de las IA de otra
-- forma). Un nombre por renglón.
local function publicarOrden(nombres: { string })
	EstadoPartida:SetAttribute("Orden", table.concat(nombres, "\n"))
end

-- Elige a los participantes, los lleva a la parrilla congelados y llena su
-- estamina. Devuelve la lista en orden de parrilla.
local function prepararLargada(): { Piloto }
	local cupo = math.min(ConfiguracionCarrera.MaximoJugadores, #datos.parrilla)
	-- Solo corren los apuntados. Con más apuntados que lugares, corren
	-- primero los que corrieron menos; los demás siguen apuntados para la
	-- siguiente (ServicioSala.reiniciar no los toca).
	local candidatos = ServicioSala.apuntados()
	local elegidos = ReglasParticipantes.elegir(candidatos, carrerasCorridas, cupo)
	carrerasCorridas = ReglasParticipantes.actualizarCorridas(candidatos, elegidos, carrerasCorridas)
	local lista: { Piloto } = {}
	for _, jugador in elegidos do
		local piloto = Pilotos.deJugador(jugador)
		if piloto ~= nil then
			table.insert(lista, piloto)
		end
	end

	-- Los lugares vacíos se llenan con IA (solo si corre al menos un jugador).
	-- Primero se les dice qué pista seguir: empiezan a manejar apenas existen.
	-- En una copa, las IA son las mismas en todas sus carreras (así su fila de
	-- la tabla sigue siendo suya); en una carrera suelta, nombres al azar.
	ControladorIA.definirPista(datos)
	local esCopa = false
	if #lista > 0 then
		local faltan = math.max(math.min(ConfiguracionIA.LlenarHasta, cupo) - #lista, 0)
		local nombres = ControladorIA.nombresMezclados()
		local dificultades = ConfiguracionIA.DificultadesRelleno
		esCopa = ServicioCopa.decidir(datos.nombre, nombresPistas())
		local alineacion = if esCopa
			then ServicioCopa.alineacion(faltan, nombres, dificultades)
			else ReglasCopa.alineacionNueva(faltan, nombres, dificultades)
		for _, ia in ControladorIA.crear(alineacion) do
			table.insert(lista, ia)
		end
	end

	participantes = {}
	-- Las respuestas y los votos de quienes corren eran para esta carrera (en
	-- una copa, la respuesta vale para todas sus carreras).
	ServicioSala.reiniciar(elegidos, esCopa)
	EstadoPartida:SetAttribute("CantidadCorredores", #lista)
	EstadoPartida:SetAttribute("GanadorEn", nil)
	local nombres = {}
	for _, piloto in lista do
		table.insert(nombres, piloto.nombre)
	end
	publicarOrden(nombres)
	for lugar, piloto in lista do
		participantes[piloto] = lugar
		-- Atributos en el jugador: los ven todos los clientes (para la pantalla).
		ponerEnJugador(piloto, "Corriendo", true)
		ponerEnJugador(piloto, "Posicion", lugar)
		ponerEnJugador(piloto, "Vuelta", 1)
		ponerTramoFinal(piloto, nil)
		ponerEnJugador(piloto, "TiempoFinal", nil)

		-- Primero congelar y después colocar: así, al terminar de colocarla,
		-- la mulita se queda quieta hasta el "¡YA!".
		ServicioMulitas.congelar(piloto, true)
		ServicioMulitas.colocar(piloto, lugarDeSalida(lugar))
		ControlGalope.reiniciarEstamina(piloto)
	end
	return lista
end

-- Alguien que se apunta durante la cuenta regresiva toma el lugar de la IA
-- que sale más atrás (ver ReglasSala.lugarParaRecienLlegado).
-- Si no hay IA (puestos llenos de personas), mira la carrera y corre la
-- siguiente.
local function entrarEnCuenta(jugador: Player)
	local piloto = Pilotos.deJugador(jugador)
	if piloto == nil or participantes[piloto] ~= nil then
		return
	end
	local ocupantes: { [number]: boolean } = {}
	local iaEn: { [number]: Piloto } = {}
	for otro, lugar in participantes do
		if lugar ~= nil then
			local esIA = Pilotos.esIA(otro)
			ocupantes[lugar] = esIA
			if esIA then
				iaEn[lugar] = otro
			end
		end
	end
	local lugar = ReglasSala.lugarParaRecienLlegado(ocupantes)
	if lugar == nil then
		return
	end
	-- Quitar la IA la saca también de "participantes" (alQuitarPiloto) y
	-- borra su mulita.
	Pilotos.quitar(iaEn[lugar])
	participantes[piloto] = lugar
	ServicioSala.reiniciar({ jugador }, ServicioCopa.enCurso())
	carrerasCorridas[jugador] = (carrerasCorridas[jugador] or 0) + 1
	ponerEnJugador(piloto, "Corriendo", true)
	ponerEnJugador(piloto, "Posicion", lugar)
	ponerEnJugador(piloto, "Vuelta", 1)
	ponerTramoFinal(piloto, nil)
	ponerEnJugador(piloto, "TiempoFinal", nil)
	ServicioMulitas.congelar(piloto, true)
	ServicioMulitas.colocar(piloto, lugarDeSalida(lugar))
	ControlGalope.reiniciarEstamina(piloto)
	-- Con salida lanzada, se suma rodando junto a los demás. (Rodar le da la
	-- física al servidor: la computadora del jugador no puede pisar la nueva
	-- posición, así que no hace falta esperar como en colocar.)
	if datos.tema.SalidaLanzada ~= nil and finCuentaRegresiva ~= nil then
		ServicioMulitas.rodar(piloto)
	end
end

local function hacerCuentaRegresiva()
	local fin = ahora() + ConfiguracionCarrera.CuentaRegresiva
	finCuentaRegresiva = fin
	ponerFase(Nombres.Fases.CuentaRegresiva, fin)
	-- Salida lanzada: todas a rodar, cada una desde donde le toca ahora (la
	-- colocamos de nuevo por si pasó un momento desde prepararLargada).
	local empuje: RBXScriptConnection? = nil
	if datos.tema.SalidaLanzada ~= nil then
		for piloto, lugar in participantes do
			if lugar ~= nil then
				ServicioMulitas.colocar(piloto, lugarDeSalida(lugar))
				ServicioMulitas.rodar(piloto)
			end
		end
		empuje = RunService.Heartbeat:Connect(empujarRodando)
	end
	-- Mientras tanto, quien se apunte reemplaza a una IA.
	while ahora() < fin do
		for _, jugador in ServicioSala.apuntados() do
			entrarEnCuenta(jugador)
		end
		task.wait(math.min(ConfiguracionCarrera.IntervaloRevisionLobby, math.max(fin - ahora(), 0)))
	end
	if empuje ~= nil then
		empuje:Disconnect()
	end
	finCuentaRegresiva = nil
end

-- ── 3. Carrera ──────────────────────────────────────────────────────────────

-- Copia el progreso de cada corredor a sus atributos, para la pantalla.
-- Los atributos solo viajan por internet cuando cambian, así que escribirlos en
-- cada cuadro no gasta red de más.
local function publicarProgreso()
	local orden = SeguimientoCarrera.ordenados()
	EstadoPartida:SetAttribute("CantidadCorredores", #orden)
	local nombres = {}
	for _, corredor in orden do
		table.insert(nombres, corredor.piloto.nombre)
	end
	publicarOrden(nombres)
	-- La mulita que va primera: la sigue la cámara de quien mira la carrera
	-- desde afuera (llegó tarde o no hubo lugar).
	local primero = orden[1]
	EstadoPartida:SetAttribute("Primero", if primero ~= nil then Mulitas.nombreDeId(primero.piloto.id) else nil)
	for posicion, corredor in orden do
		ponerEnJugador(corredor.piloto, "Posicion", posicion)
		ponerEnJugador(corredor.piloto, "Vuelta", SeguimientoCarrera.vueltaActual(corredor))
		ponerTramoFinal(corredor.piloto, if SeguimientoCarrera.tramoFinal(corredor) then true else nil)
		ponerEnJugador(corredor.piloto, "TiempoFinal", corredor.tiempoFinal)
	end
end

-- Corre la carrera. Devuelve true si se cortó porque todos los jugadores ya
-- terminaron (las IA que seguían corriendo no llegaron a la meta, pero no
-- por lentas: ver terminarCarrera).
local function correr(): boolean
	local inicio = ahora()
	EstadoPartida:SetAttribute("InicioCarrera", inicio)
	-- Le pasamos "participantes" y no la lista que armó prepararLargada: si alguien
	-- se fue durante la cuenta regresiva, alSalirJugador ya lo sacó de aquí. Con
	-- la lista vieja quedaría un corredor fantasma que nunca termina, y la carrera
	-- esperaría el tiempo límite (o 5 minutos si se fueron todos).
	SeguimientoCarrera.empezar(datos, participantes, inicio)
	ponerFase(Nombres.Fases.Carrera, 0)

	-- ¡YA!
	for piloto in participantes do
		ServicioMulitas.congelar(piloto, false)
	end

	local finPorGanador: number? = nil
	while true do
		local dt = task.wait()
		local t = ahora()
		SeguimientoCarrera.actualizar(t, dt)
		publicarProgreso()

		-- Se mira solo a los jugadores: cuando todos terminaron (o se fueron), no
		-- tiene sentido esperar a las IA; las que no llegaron salen "No terminó".
		local corredores = SeguimientoCarrera.lista()
		local quedanJugadores = false
		local jugadoresTerminaron = true
		local algunoTermino = false
		for _, corredor in corredores do
			if corredor.terminado then
				algunoTermino = true
			end
			if corredor.piloto.jugador ~= nil then
				quedanJugadores = true
				if not corredor.terminado then
					jugadoresTerminaron = false
				end
			end
		end

		-- Cuando llega el primero, empieza el tiempo límite para los demás.
		-- Lo publicamos como FinFase para que la pantalla lo muestre.
		if algunoTermino and finPorGanador == nil then
			-- Para los fuegos artificiales del Óvalo (EstadioCliente).
			EstadoPartida:SetAttribute("GanadorEn", t)
			local pista = EstadoPartida:GetAttribute("Pista")
			local limite = (if typeof(pista) == "string" then ConfiguracionCarrera.TiempoLimitePorPista[pista] else nil)
				or ConfiguracionCarrera.TiempoLimiteTrasGanador
			finPorGanador = t + limite
			ponerFase(Nombres.Fases.Carrera, t + limite)
		end

		local seAcaboElLimite = finPorGanador ~= nil and t >= finPorGanador
		local seAcaboElMaximo = t - inicio >= ConfiguracionCarrera.TiempoMaximoCarrera
		if quedanJugadores and jugadoresTerminaron and not seAcaboElLimite and not seAcaboElMaximo then
			return true
		end
		if not quedanJugadores or seAcaboElLimite or seAcaboElMaximo then
			return false
		end
	end
end

-- ── 4. Fin ──────────────────────────────────────────────────────────────────

-- Arma la tabla de resultados y, de paso, paga los premios en monedas (una sola
-- vez por carrera: se llama solo desde terminarCarrera).
local function armarResultadosYPagar(): { TiposCarrera.Resultado }
	local resultados: { TiposCarrera.Resultado } = {}
	for posicion, corredor in SeguimientoCarrera.ordenados() do
		-- Premio en monedas, solo para los jugadores (lo decide el servidor).
		local jugador = corredor.piloto.jugador
		local monedas: number? = nil
		if jugador ~= nil then
			monedas = ReglasTienda.monedasPorCarrera(posicion, corredor.terminado, corredor.cruces, ConfiguracionTienda.Premios)
			ServicioDatos.sumarMonedas(jugador, monedas or 0)
			-- Récord personal, tabla de tiempos y misiones: solo si terminó, con
			-- el tiempo que midió el servidor (SeguimientoCarrera).
			local pista = EstadoPartida:GetAttribute("Pista")
			local tiempo = corredor.tiempoFinal
			if corredor.terminado and typeof(pista) == "string" then
				if tiempo ~= nil then
					ServicioDatos.registrarTiempo(jugador, pista, tiempo)
				end
				EventosProgreso.avisar(jugador, "Carreras", 1, pista)
				if posicion <= 3 then
					EventosProgreso.avisar(jugador, "Podio", 1, pista)
				end
				if posicion == 1 then
					EventosProgreso.avisar(jugador, "Ganar", 1, pista)
				end
			end
		end
		table.insert(resultados, {
			Nombre = corredor.piloto.nombre,
			Posicion = posicion,
			Tiempo = corredor.tiempoFinal,
			Monedas = monedas,
		})
	end
	return resultados
end

-- Borra la carrera y manda a los corredores al lobby, descongelados.
-- Se usa al terminar cada carrera y también si algo falló a mitad de camino.
local function devolverAlLobby()
	SeguimientoCarrera.terminar()
	EstadoPartida:SetAttribute("Primero", nil)
	-- Vaciamos la lista ANTES de reaparecer: así puntoDeReaparicion los manda
	-- al lobby y no a la parrilla.
	local anteriores = participantes
	participantes = {}
	for piloto in anteriores do
		ponerEnJugador(piloto, "Corriendo", nil)
		ponerEnJugador(piloto, "Posicion", nil)
		ponerEnJugador(piloto, "Vuelta", nil)
		ponerTramoFinal(piloto, nil)
		ponerEnJugador(piloto, "TiempoFinal", nil)
		if piloto.jugador ~= nil then
			ServicioMulitas.congelar(piloto, false)
			ServicioMulitas.reaparecer(piloto)
		end
	end
	-- Las IA solo existen durante la carrera.
	ControladorIA.quitarTodas()
end

local function terminarCarrera(cortadaPorJugadores: boolean)
	ponerFase(Nombres.Fases.Fin, ahora() + ConfiguracionCarrera.TiempoPantallaFinal)
	-- El pique se borra al terminar (no pasa de una carrera a otra).
	for piloto in participantes do
		ControlGalope.borrarPique(piloto)
	end
	-- A TODOS los clientes, también a quienes miraban desde el lobby.
	ultimosResultados = armarResultadosYPagar()
	ResultadosCarrera:FireAllClients(ultimosResultados)
	-- Si es una carrera de copa, se suman sus puntos (con el orden que midió
	-- el servidor, el mismo de los resultados). Si la carrera se cortó porque
	-- los jugadores ya habían llegado, las IA que seguían corriendo suman por
	-- el puesto en que iban: si no, sacaban 0 sin culpa (visto en Studio: en
	-- 3 de 4 carreras de una copa, 6 IA quedaron "No terminó"). El 0 queda
	-- para quien no llegó en el tiempo límite.
	local copaTerminada = false
	if ServicioCopa.enCurso() then
		local orden = {}
		for _, corredor in SeguimientoCarrera.ordenados() do
			table.insert(orden, { piloto = corredor.piloto, terminado = corredor.terminado or cortadaPorJugadores })
		end
		copaTerminada = ServicioCopa.sumarCarrera(orden)
	end
	-- Terminó la copa: la respuesta valía para sus carreras; la próxima se
	-- pide otra vez.
	if copaTerminada then
		local corrieron: { Player } = {}
		for piloto in participantes do
			local jugador = piloto.jugador
			if jugador ~= nil then
				table.insert(corrieron, jugador)
			end
		end
		ServicioSala.borrarRespuestas(corrieron)
	end
	-- Congelamos a todos mientras se ven los resultados.
	for piloto in participantes do
		ServicioMulitas.congelar(piloto, true)
	end
	task.wait(ConfiguracionCarrera.TiempoPantallaFinal)
	-- La última carrera de la copa: premios y podio de la copa.
	if copaTerminada then
		ponerFase(Nombres.Fases.Fin, ahora() + ConfiguracionCopa.TiempoPodio)
		ServicioCopa.terminar()
		task.wait(ConfiguracionCopa.TiempoPodio)
	end
	devolverAlLobby()
end

-- ── Arranque ────────────────────────────────────────────────────────────────

-- Una vuelta completa del ciclo: lobby, largada, carrera y fin.
local function jugarUnaPartida()
	ponerFase(Nombres.Fases.Lobby, 0)
	esperarEnLobby()
	local lista = prepararLargada()
	if #lista > 0 then
		hacerCuentaRegresiva()
		local cortada = correr()
		terminarCarrera(cortada)
		-- La próxima carrera, en la pista siguiente; en una copa, la que le
		-- toca según su sorteo. (Si no hubo carrera, se queda la misma.)
		local deLaCopa = ServicioCopa.proximaPista()
		local numero = if deLaCopa ~= nil then numeroDePista(deLaCopa) else nil
		elegirPista(numero or (numeroPista + 1))
	end
end

-- Quien entra mientras se ven los resultados también los ve (B9 de la
-- auditoría: antes se mandaban una sola vez, al terminar).
local function alEntrarJugador(jugador: Player)
	if EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Fin and ultimosResultados ~= nil then
		ResultadosCarrera:FireClient(jugador, ultimosResultados)
	end
end

local function alQuitarPiloto(piloto: Piloto)
	participantes[piloto] = nil
	SeguimientoCarrera.quitar(piloto)
	local jugador = piloto.jugador
	if jugador ~= nil then
		carrerasCorridas[jugador] = nil
	end
end

-- Arranca el ciclo. Se llama una sola vez, desde Principal, ANTES de crear las
-- mulitas (para que ya sepan dónde aparecer).
function Partida.iniciar(mundoConstruido: ConstruirPista.Mundo)
	mundo = mundoConstruido
	elegirPista(1)
	local nombres: { string } = {}
	for _, pista in mundo.pistas do
		table.insert(nombres, pista.nombre)
	end
	ServicioSala.iniciar(nombres, #datos.parrilla)
	ServicioMulitas.definirPuntoDeReaparicion(puntoDeReaparicion)
	Pilotos.alQuitar(alQuitarPiloto)
	Players.PlayerAdded:Connect(alEntrarJugador)

	-- task.spawn corre el ciclo "en paralelo": si no, este while true nunca
	-- terminaría y Principal se quedaría trabado aquí.
	task.spawn(function()
		while true do
			-- xpcall ("llamada protegida") corre la función y, si da error, en vez
			-- de matar este hilo llama a la segunda función con el error y
			-- devuelve false. Sin esto, un solo error en cualquier parte de la
			-- carrera dejaba al servidor sin carreras para siempre.
			-- debug.traceback agrega al mensaje la lista de funciones por las que
			-- pasó, para encontrar dónde falló.
			local mensaje = ""
			local bien = xpcall(jugarUnaPartida, function(problema: any)
				mensaje = debug.traceback(tostring(problema))
			end)
			if not bien then
				warn("Error en la partida; se vuelve al lobby.\n" .. mensaje)
				-- La limpieza también va protegida: si el error viene de un
				-- jugador en mal estado, podría repetirse aquí.
				pcall(devolverAlLobby)
				-- Una pausa antes de reintentar: si el error se repite siempre, así
				-- no se repite miles de veces por segundo trabando el servidor.
				task.wait(ConfiguracionCarrera.EsperaTrasError)
			end
		end
	end)
end

return Partida
