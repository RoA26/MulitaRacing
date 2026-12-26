--!strict
-- Partida
-- El ciclo de juego, que se repite para siempre:
--   1. Lobby: espera jugadores y hace una cuenta regresiva.
--   2. Cuenta regresiva: las mulitas, congeladas en la parrilla, esperan el 3-2-1.
--   3. Carrera: hasta que todos terminen (o se acabe el tiempo).
--   4. Fin: resultados en pantalla, y de vuelta al lobby.
-- Todo lo decide el servidor. Los clientes solo leen la fase en
-- ReplicatedStorage.EstadoPartida (atributos "Fase" y "FinFase") y dibujan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ControlGalope = require(script.Parent.ControlGalope)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local ReglasParticipantes = require(script.Parent.ReglasParticipantes)
local ServicioMulitas = require(script.Parent.ServicioMulitas)
local TiposCarrera = require(ReplicatedStorage.Compartido.TiposCarrera)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local ResultadosCarrera = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ResultadosCarrera") :: RemoteEvent

local Partida = {}

-- Se llena en iniciar(). Lo guardamos aparte con su tipo para no tener que
-- comprobar "nil" en cada función.
local datos: ConstruirPista.DatosPista

-- Jugadores de la carrera actual y su lugar en la parrilla.
-- Vacía mientras se está en el lobby.
local participantes: { [Player]: number? } = {}

-- Carreras que corrió cada jugador. Con más de 8 jugadores, corren primero los
-- que corrieron menos. Ver ReglasParticipantes.
local carrerasCorridas: { [Player]: number } = {}

local ahora = Reloj.ahora

-- Publica la fase para los clientes. "finFase" es la hora (del reloj compartido)
-- en que termina la cuenta de esta fase, o 0 si no hay cuenta.
local function ponerFase(fase: string, finFase: number)
	EstadoPartida:SetAttribute("Fase", fase)
	EstadoPartida:SetAttribute("FinFase", finFase)
end

-- ── Dónde aparece cada uno ──────────────────────────────────────────────────

-- Un lugar del lobby donde no haya otra mulita. Antes se usaba el número del
-- jugador en la lista, pero cuando alguien se va los números se corren y dos
-- jugadores podían aparecer uno dentro del otro.
local function lugarEnLobby(jugador: Player): CFrame
	local distanciaLibre = ConfiguracionPista.Lobby.Separacion / 2
	for _, lugar in datos.lobby do
		local libre = true
		for _, otro in Players:GetPlayers() do
			local mulita = ServicioMulitas.obtener(otro)
			if otro ~= jugador and mulita ~= nil and (mulita.Position - lugar.Position).Magnitude < distanciaLibre then
				libre = false
				break
			end
		end
		if libre then
			return lugar
		end
	end
	-- Todos ocupados (más jugadores que lugares): uno al azar.
	return datos.lobby[math.random(1, #datos.lobby)]
end

-- Le dice a ServicioMulitas dónde reaparece cada jugador según la fase:
-- los participantes en la pista, el resto en el lobby.
local function puntoDeReaparicion(jugador: Player): CFrame
	local lugar = participantes[jugador]
	if lugar == nil then
		return lugarEnLobby(jugador)
	end
	-- Durante la carrera, su último checkpoint. Antes (en la cuenta regresiva)
	-- todavía no hay seguimiento: su lugar en la parrilla.
	local corredor = SeguimientoCarrera.obtener(jugador)
	if corredor ~= nil then
		return corredor.ultimoPunto
	end
	return datos.parrilla[lugar]
end

-- ── 1. Lobby ────────────────────────────────────────────────────────────────

-- Espera hasta que haya suficientes jugadores y termine la cuenta del lobby.
local function esperarEnLobby()
	local finCuenta: number? = nil
	while true do
		local t = ahora()
		local cantidad = #Players:GetPlayers()

		if cantidad < ConfiguracionCarrera.MinimoJugadores then
			-- No alcanza: se cancela la cuenta y seguimos esperando.
			finCuenta = nil
		else
			-- Hay suficientes: si la cuenta no había empezado, empieza ahora.
			local fin = finCuenta or (t + ConfiguracionCarrera.TiempoLobby)
			-- Si se llenó, se acorta.
			if cantidad >= ConfiguracionCarrera.MaximoJugadores then
				fin = math.min(fin, t + ConfiguracionCarrera.TiempoLobbyLleno)
			end
			finCuenta = fin
			if t >= fin then
				return
			end
		end

		ponerFase(Nombres.Fases.Lobby, finCuenta or 0)
		task.wait(ConfiguracionCarrera.IntervaloRevisionLobby)
	end
end

-- ── 2. Largada ──────────────────────────────────────────────────────────────

-- Elige a los participantes, los lleva a la parrilla congelados y llena su
-- estamina. Devuelve la lista en orden de parrilla.
local function prepararLargada(): { Player }
	local cupo = math.min(ConfiguracionCarrera.MaximoJugadores, #datos.parrilla)
	-- Con más jugadores que lugares, corren primero los que corrieron menos.
	local candidatos = Players:GetPlayers()
	local lista = ReglasParticipantes.elegir(candidatos, carrerasCorridas, cupo)
	carrerasCorridas = ReglasParticipantes.actualizarCorridas(candidatos, lista, carrerasCorridas)

	participantes = {}
	EstadoPartida:SetAttribute("CantidadCorredores", #lista)
	for lugar, jugador in lista do
		participantes[jugador] = lugar
		-- Atributos en el jugador: los ven todos los clientes (para la pantalla).
		jugador:SetAttribute("Corriendo", true)
		jugador:SetAttribute("Posicion", lugar)
		jugador:SetAttribute("Vuelta", 1)
		jugador:SetAttribute("TiempoFinal", nil)

		-- Primero congelar y después colocar: así, al terminar de colocarla,
		-- la mulita se queda quieta hasta el "¡YA!".
		ServicioMulitas.congelar(jugador, true)
		ServicioMulitas.colocar(jugador, datos.parrilla[lugar])
		ControlGalope.reiniciarEstamina(jugador)
	end
	return lista
end

local function hacerCuentaRegresiva()
	ponerFase(Nombres.Fases.CuentaRegresiva, ahora() + ConfiguracionCarrera.CuentaRegresiva)
	task.wait(ConfiguracionCarrera.CuentaRegresiva)
end

-- ── 3. Carrera ──────────────────────────────────────────────────────────────

-- Copia el progreso de cada corredor a sus atributos, para la pantalla.
-- Los atributos solo viajan por internet cuando cambian, así que escribirlos en
-- cada cuadro no gasta red de más.
local function publicarProgreso()
	local orden = SeguimientoCarrera.ordenados()
	EstadoPartida:SetAttribute("CantidadCorredores", #orden)
	for posicion, corredor in orden do
		corredor.jugador:SetAttribute("Posicion", posicion)
		corredor.jugador:SetAttribute("Vuelta", SeguimientoCarrera.vueltaActual(corredor))
		corredor.jugador:SetAttribute("TiempoFinal", corredor.tiempoFinal)
	end
end

local function correr()
	local inicio = ahora()
	EstadoPartida:SetAttribute("InicioCarrera", inicio)
	-- Le pasamos "participantes" y no la lista que armó prepararLargada: si alguien
	-- se fue durante la cuenta regresiva, alSalirJugador ya lo sacó de aquí. Con
	-- la lista vieja quedaría un corredor fantasma que nunca termina, y la carrera
	-- esperaría el tiempo límite (o 5 minutos si se fueron todos).
	SeguimientoCarrera.empezar(datos, participantes, inicio)
	ponerFase(Nombres.Fases.Carrera, 0)

	-- ¡YA!
	for jugador in participantes do
		ServicioMulitas.congelar(jugador, false)
	end

	local finPorGanador: number? = nil
	while true do
		local dt = task.wait()
		local t = ahora()
		SeguimientoCarrera.actualizar(t, dt)
		publicarProgreso()

		local corredores = SeguimientoCarrera.lista()
		local todosTerminaron = true
		local algunoTermino = false
		for _, corredor in corredores do
			if corredor.terminado then
				algunoTermino = true
			else
				todosTerminaron = false
			end
		end

		-- Cuando llega el primero, empieza el tiempo límite para los demás.
		-- Lo publicamos como FinFase para que la pantalla lo muestre.
		if algunoTermino and finPorGanador == nil then
			finPorGanador = t + ConfiguracionCarrera.TiempoLimiteTrasGanador
			ponerFase(Nombres.Fases.Carrera, t + ConfiguracionCarrera.TiempoLimiteTrasGanador)
		end

		local seAcaboElLimite = finPorGanador ~= nil and t >= finPorGanador
		local seAcaboElMaximo = t - inicio >= ConfiguracionCarrera.TiempoMaximoCarrera
		-- "#corredores == 0": se fueron todos del juego.
		if #corredores == 0 or todosTerminaron or seAcaboElLimite or seAcaboElMaximo then
			return
		end
	end
end

-- ── 4. Fin ──────────────────────────────────────────────────────────────────

-- Arma la tabla de resultados, en orden de llegada.
local function armarResultados(): { TiposCarrera.Resultado }
	local resultados: { TiposCarrera.Resultado } = {}
	for posicion, corredor in SeguimientoCarrera.ordenados() do
		table.insert(resultados, {
			-- DisplayName es el nombre que el jugador eligió mostrar.
			Nombre = corredor.jugador.DisplayName,
			Posicion = posicion,
			Tiempo = corredor.tiempoFinal,
		})
	end
	return resultados
end

-- Borra la carrera y manda a los corredores al lobby, descongelados.
-- Se usa al terminar cada carrera y también si algo falló a mitad de camino.
local function devolverAlLobby()
	SeguimientoCarrera.terminar()
	-- Vaciamos la lista ANTES de reaparecer: así puntoDeReaparicion los manda
	-- al lobby y no a la parrilla.
	local anteriores = participantes
	participantes = {}
	for jugador in anteriores do
		jugador:SetAttribute("Corriendo", nil)
		jugador:SetAttribute("Posicion", nil)
		jugador:SetAttribute("Vuelta", nil)
		jugador:SetAttribute("TiempoFinal", nil)
		ServicioMulitas.congelar(jugador, false)
		ServicioMulitas.reaparecer(jugador)
	end
end

local function terminarCarrera()
	ponerFase(Nombres.Fases.Fin, ahora() + ConfiguracionCarrera.TiempoPantallaFinal)
	-- A TODOS los clientes, también a quienes miraban desde el lobby.
	ResultadosCarrera:FireAllClients(armarResultados())
	-- Congelamos a todos mientras se ven los resultados.
	for jugador in participantes do
		ServicioMulitas.congelar(jugador, true)
	end
	task.wait(ConfiguracionCarrera.TiempoPantallaFinal)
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
		correr()
		terminarCarrera()
	end
end

local function alSalirJugador(jugador: Player)
	participantes[jugador] = nil
	carrerasCorridas[jugador] = nil
	SeguimientoCarrera.quitar(jugador)
end

-- Arranca el ciclo. Se llama una sola vez, desde Principal, ANTES de crear las
-- mulitas (para que ya sepan dónde aparecer).
function Partida.iniciar(datosPista: ConstruirPista.DatosPista)
	datos = datosPista
	ServicioMulitas.definirPuntoDeReaparicion(puntoDeReaparicion)
	Players.PlayerRemoving:Connect(alSalirJugador)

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
