--!strict
-- ControlDuelo
-- El duelo de tiempo en el servidor (las reglas están en ReglasDuelo y los
-- números en ConfiguracionDuelo).
--   - Recibe "quiero duelo" (PedirDuelo) de jugadores y de las IA.
--   - Pone la cámara lenta para toda la carrera (atributo LentoHasta de
--     EstadoPartida, que lee ManejoArcade).
--   - Manda la combinación solo a los que están en el duelo, recibe sus teclas
--     (TeclaDuelo) y las juzga con la hora del servidor.
--   - Al final da el turbo al ganador (ControlGalope.darTurbo) y avisa a todos.
-- El cliente nunca dice cuántos aciertos tuvo: solo manda cada tecla.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionDuelo = require(ReplicatedStorage.Compartido.ConfiguracionDuelo)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ControlGalope = require(script.Parent.ControlGalope)
local EventosProgreso = require(script.Parent.EventosProgreso)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Pilotos = require(script.Parent.Pilotos)
local ReglasDuelo = require(script.Parent.ReglasDuelo)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local C = ConfiguracionDuelo
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local PedirDuelo = Remotos:WaitForChild("PedirDuelo") :: RemoteEvent
local TeclaDuelo = Remotos:WaitForChild("TeclaDuelo") :: RemoteEvent
local AvisoDuelo = Remotos:WaitForChild("AvisoDuelo") :: RemoteEvent

local ControlDuelo = {}

local azar = Random.new()
local function aleatorio(): number
	return azar:NextNumber()
end

-- El duelo en curso (solo hay uno a la vez), y cuándo puede empezar otro.
local duelo: ReglasDuelo.Duelo<Piloto>? = nil
local proximoDuelo = 0
-- Cuándo puede volver a pedir duelo cada corredor.
local esperaDe: { [Piloto]: number } = {}
-- Teclas que van a "apretar" las IA en este duelo: { hora, piloto, símbolo }.
local teclasIA: { { hora: number, piloto: Piloto, simbolo: string } } = {}

-- ¿Puede este piloto pedir o unirse a un duelo ahora?
local function puedeParticipar(piloto: Piloto, ahora: number): boolean
	if not C.Activado or EstadoPartida:GetAttribute("Fase") ~= Nombres.Fases.Carrera then
		return false
	end
	local corredor = SeguimientoCarrera.obtener(piloto)
	if corredor == nil or corredor.terminado then
		return false
	end
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita == nil or mulita.Anchored then
		return false
	end
	return ahora >= (esperaDe[piloto] or 0)
end

-- Marca (o desmarca) la mulita como "en duelo": su manejo deja de leer las
-- flechas mientras aprieta la combinación (ver ManejoMulita).
local function marcar(piloto: Piloto, valor: boolean)
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita ~= nil then
		mulita:SetAttribute("EnDuelo", if valor then true else nil)
	end
end

local function nombresParticipantes(d: ReglasDuelo.Duelo<Piloto>): { string }
	local lista = {}
	for piloto in d.participantes do
		table.insert(lista, piloto.nombre)
	end
	return lista
end

-- Planea las teclas de una IA que acaba de entrar al duelo.
local function planearIA(d: ReglasDuelo.Duelo<Piloto>, piloto: Piloto)
	local datos = C.IA[piloto.dificultad or "Normal"] or C.IA.Normal
	local plan = ReglasDuelo.planIA(C.LargoCombinacion, datos.Acierto, datos.TiempoMinimo, datos.TiempoMaximo, aleatorio)
	for i, paso in plan do
		local correcto = d.secuencia[i]
		local simbolo = correcto
		if not paso.acierta then
			-- Una flecha equivocada cualquiera.
			for _, otro in C.Simbolos do
				if otro ~= correcto then
					simbolo = otro
					break
				end
			end
		end
		table.insert(teclasIA, { hora = d.revela + C.ReaccionMinima + paso.espera, piloto = piloto, simbolo = simbolo })
	end
end

-- Mete a un piloto al duelo en curso (o empieza uno). Cobra la estamina.
local function participar(piloto: Piloto)
	local ahora = Reloj.ahora()
	if not puedeParticipar(piloto, ahora) then
		return
	end
	local d = duelo
	if d ~= nil then
		if not ReglasDuelo.puedeUnirse(d, piloto, ahora) then
			return
		end
		if not ControlGalope.gastarEstamina(piloto, C.CostoEstamina) then
			return
		end
		ReglasDuelo.unir(d, piloto, ahora)
	else
		if ahora < proximoDuelo then
			return
		end
		if not ControlGalope.gastarEstamina(piloto, C.CostoEstamina) then
			return
		end
		local nuevo = ReglasDuelo.nuevo(piloto, ahora, ReglasDuelo.secuencia(aleatorio, C), C)
		d = nuevo
		duelo = nuevo
		table.clear(teclasIA)
		-- Cámara lenta para todos hasta el final del duelo.
		EstadoPartida:SetAttribute("LentoHasta", ReglasDuelo.finLento(nuevo))
	end
	if d == nil then
		return
	end
	esperaDe[piloto] = ahora + C.EsperaCorredor
	marcar(piloto, true)
	if piloto.jugador == nil then
		planearIA(d, piloto)
	end
	-- Aviso a todos: quién está en el duelo y hasta cuándo se puede unir.
	AvisoDuelo:FireAllClients("Empieza", nombresParticipantes(d), d.cierraUnion, d.termina)
end

-- Al terminar la ventana para unirse: la combinación, solo a los jugadores que
-- están en el duelo (los demás no la necesitan).
local function revelar(d: ReglasDuelo.Duelo<Piloto>)
	for piloto in d.participantes do
		local jugador = piloto.jugador
		if jugador ~= nil then
			AvisoDuelo:FireClient(jugador, "Combinacion", d.secuencia, d.termina)
		end
	end
end

local function cerrar(d: ReglasDuelo.Duelo<Piloto>)
	local resultado = ReglasDuelo.resultado(d, C)
	local ganador = resultado.ganador
	if resultado.solo then
		-- Nadie se unió: no hubo duelo. Se devuelve lo que costó.
		for piloto in d.participantes do
			ControlGalope.devolverEstamina(piloto, C.CostoEstamina)
		end
	end
	if ganador ~= nil and Pilotos.existe(ganador) then
		ControlGalope.darTurbo(ganador, C.DuracionTurbo, resultado.extra)
		-- Misiones diarias ("gana un duelo de tiempo").
		EventosProgreso.avisar(ganador.jugador, "Duelos")
	end
	for piloto in d.participantes do
		marcar(piloto, false)
	end
	AvisoDuelo:FireAllClients(
		"Resultado",
		if ganador ~= nil then ganador.nombre else nil,
		resultado.aciertos,
		resultado.empate,
		resultado.solo
	)
	duelo = nil
	table.clear(teclasIA)
	proximoDuelo = Reloj.ahora() + C.EsperaEntreDuelos
end

local revelado = false
local function alPasarCuadro(dt: number)
	local ahora = Reloj.ahora()
	local d = duelo
	if d ~= nil then
		if not revelado and ahora >= d.revela then
			revelado = true
			revelar(d)
		end
		-- Las teclas planeadas de las IA, a su hora.
		local i = 1
		while i <= #teclasIA do
			local t = teclasIA[i]
			if ahora >= t.hora then
				ReglasDuelo.tecla(d, t.piloto, t.simbolo, ahora, C)
				table.remove(teclasIA, i)
			else
				i += 1
			end
		end
		if ReglasDuelo.terminado(d, ahora, C) then
			revelado = false
			cerrar(d)
		end
		return
	end
	-- Sin duelo: alguna IA puede empezar uno.
	if not C.Activado or ahora < proximoDuelo or EstadoPartida:GetAttribute("Fase") ~= Nombres.Fases.Carrera then
		return
	end
	for _, piloto in Pilotos.lista() do
		if piloto.jugador == nil then
			local datos = C.IA[piloto.dificultad or "Normal"] or C.IA.Normal
			if aleatorio() < datos.IniciarPorSegundo * dt and puedeParticipar(piloto, ahora) then
				participar(piloto)
				-- Al empezar, las demás IA deciden si se unen.
				local nuevo = duelo
				if nuevo ~= nil then
					for _, otra in Pilotos.lista() do
						if otra.jugador == nil and otra ~= piloto then
							local suyos = C.IA[otra.dificultad or "Normal"] or C.IA.Normal
							if aleatorio() < suyos.ProbabilidadUnirse then
								participar(otra)
							end
						end
					end
				end
				return
			end
		end
	end
end

-- Un jugador pidió duelo: participa, y si recién empieza, las IA deciden si
-- se unen.
local function alPedir(jugador: Player)
	local piloto = Pilotos.deJugador(jugador)
	if piloto == nil then
		return
	end
	local habia = duelo ~= nil
	participar(piloto)
	local d = duelo
	if not habia and d ~= nil then
		for _, otra in Pilotos.lista() do
			if otra.jugador == nil then
				local datos = C.IA[otra.dificultad or "Normal"] or C.IA.Normal
				if aleatorio() < datos.ProbabilidadUnirse then
					participar(otra)
				end
			end
		end
	end
end

local function alTecla(jugador: Player, simbolo: any)
	local d = duelo
	local piloto = Pilotos.deJugador(jugador)
	if d == nil or piloto == nil then
		return
	end
	local que = ReglasDuelo.tecla(d, piloto, simbolo, Reloj.ahora(), C)
	if que == "acierto" or que == "error" then
		-- Para que la pantalla marque la flecha en verde o en rojo.
		local p = d.participantes[piloto]
		AvisoDuelo:FireClient(jugador, "Tecla", que, if p then p.aciertos else 0)
	end
end

-- Al terminar la carrera (o cambiar de fase), no queda ningún duelo a medias.
local function alCambiarFase()
	local d = duelo
	if d ~= nil then
		for piloto in d.participantes do
			marcar(piloto, false)
		end
	end
	duelo = nil
	revelado = false
	table.clear(teclasIA)
	table.clear(esperaDe)
	proximoDuelo = 0
	EstadoPartida:SetAttribute("LentoHasta", nil)
end

function ControlDuelo.iniciar()
	LimiteMensajes.conectar(PedirDuelo, alPedir)
	LimiteMensajes.conectar(TeclaDuelo, alTecla)
	RunService.Heartbeat:Connect(alPasarCuadro)
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
	-- Si alguien se va en medio de un duelo, sale del duelo: sus aciertos no
	-- cuentan y el duelo sigue para los demás.
	Pilotos.alQuitar(function(piloto: Piloto)
		local d = duelo
		if d ~= nil then
			ReglasDuelo.quitar(d, piloto)
		end
		esperaDe[piloto] = nil
		for i = #teclasIA, 1, -1 do
			if teclasIA[i].piloto == piloto then
				table.remove(teclasIA, i)
			end
		end
	end)
end

return ControlDuelo
