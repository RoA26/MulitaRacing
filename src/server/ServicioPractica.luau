--!strict
-- ServicioPractica
-- La práctica de la primera vez, en el corral del lobby (los pasos y los
-- textos los lleva el cliente, PracticaCliente; los números están en
-- ConfiguracionPractica). El servidor solo da las herramientas, y nunca
-- premios: ni monedas, ni misiones, ni turbo en la carrera.
--   - "Empezar": marca al jugador con el atributo EnPractica. Mientras
--     practica no cuenta para la sala (ServicioSala.presentes): ni para la
--     cuenta del lobby ni para la largada. Si los demás corren, practica
--     tranquilo en el corral y entra a la carrera siguiente.
--   - "Caja": pone una caja adelante de su mulita, dentro del corral. Al
--     pasar por ella (lo mide el servidor) su mulita recibe un poder de
--     práctica, que se gasta con el botón del poder sin hacer nada más.
--   - "Duelo": un GO BEYOND solo para él, con las mismas reglas que el de
--     verdad (ReglasDuelo y ConfiguracionDuelo), sin premio.
--   - "Cambiar": le da dos poderes de práctica (el activo y la reserva)
--     para que pruebe el botón de cambiar (Q). Al cambiarlos avisa al
--     cliente; no se usan.
--   - "Terminar": sale de la práctica y anota que ya la vio (también si la
--     saltó), para no ofrecerla otra vez. Se puede repetir desde Opciones.
-- Cada pedido se revisa: solo vale dentro de la práctica, uno a la vez.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionAyudas = require(ReplicatedStorage.Compartido.ConfiguracionAyudas)
local ConfiguracionDuelo = require(ReplicatedStorage.Compartido.ConfiguracionDuelo)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local ConfiguracionPractica = require(ReplicatedStorage.Compartido.ConfiguracionPractica)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ControlGalope = require(script.Parent.ControlGalope)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Pilotos = require(script.Parent.Pilotos)
local ReglasDuelo = require(script.Parent.ReglasDuelo)
local ServicioDatos = require(script.Parent.ServicioDatos)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local C = ConfiguracionPractica
local CD = ConfiguracionDuelo :: any
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local Practica = Remotos:WaitForChild("Practica") :: RemoteEvent
local AvisoDuelo = Remotos:WaitForChild("AvisoDuelo") :: RemoteEvent
local TeclaDuelo = Remotos:WaitForChild("TeclaDuelo") :: RemoteEvent
local UsarPoder = Remotos:WaitForChild("UsarPoder") :: RemoteEvent
local CambiarPoder = Remotos:WaitForChild("CambiarPoder") :: RemoteEvent

local ServicioPractica = {}

type Estado = {
	caja: Part?,
	-- Tiene el poder de práctica en la mulita.
	conPoder: boolean,
	-- Tiene los dos poderes del paso de cambiar.
	dosPoderes: boolean,
	duelo: ReglasDuelo.Duelo<Piloto>?,
	mandadas: number,
	marcadas: number,
}

local estados: { [Player]: Estado } = {}
local carpeta: Folder? = nil
-- El centro del corral y cuánto se puede alejar una caja de él.
local centroCorral = Vector3.zero
local mitadCorral = Vector2.new(ConfiguracionPista.Lobby.Ancho / 2, ConfiguracionPista.Lobby.Largo / 2)

local azar = Random.new()
local function aleatorio(): number
	return azar:NextNumber()
end

local function quitarCaja(estado: Estado)
	local caja = estado.caja
	if caja ~= nil then
		caja:Destroy()
		estado.caja = nil
	end
end

local function quitarPoder(jugador: Player, estado: Estado)
	if estado.conPoder or estado.dosPoderes then
		estado.conPoder = false
		estado.dosPoderes = false
		local piloto = Pilotos.deJugador(jugador)
		local mulita = if piloto ~= nil then ServicioMulitas.obtener(piloto) else nil
		if mulita ~= nil then
			mulita:SetAttribute("Poder", nil)
			mulita:SetAttribute("PoderReserva", nil)
		end
	end
end

-- Sale de la práctica (al terminar, al irse o si empieza a correr).
local function salir(jugador: Player)
	local estado = estados[jugador]
	if estado == nil then
		return
	end
	estados[jugador] = nil
	quitarCaja(estado)
	quitarPoder(jugador, estado)
	if estado.duelo ~= nil then
		AvisoDuelo:FireClient(jugador, "Cancelado")
	end
	if jugador.Parent == Players then
		jugador:SetAttribute("EnPractica", nil)
	end
end

-- ── Pedidos ──────────────────────────────────────────────────────────────────

local function empezar(jugador: Player, piloto: Piloto)
	-- Quien está corriendo una carrera practica después; quien está en el
	-- menú, al llegar al corral.
	if estados[jugador] ~= nil or jugador:GetAttribute("Corriendo") == true or jugador:GetAttribute("Lugar") ~= "Lobby" then
		return
	end
	estados[jugador] = { caja = nil, conPoder = false, dosPoderes = false, duelo = nil, mandadas = 0, marcadas = 0 }
	jugador:SetAttribute("EnPractica", true)
	ControlGalope.llenarEstamina(piloto)
end

local function ponerCaja(estado: Estado, mulita: BasePart)
	quitarCaja(estado)
	local mira = mulita.CFrame.LookVector
	local plana = Vector3.new(mira.X, 0, mira.Z)
	plana = if plana.Magnitude > 0.01 then plana.Unit else Vector3.zAxis
	local deseada = mulita.Position + plana * C.DistanciaCaja - centroCorral
	-- Dentro del corral, lejos de los muros.
	local x = math.clamp(deseada.X, -mitadCorral.X + C.MargenCaja, mitadCorral.X - C.MargenCaja)
	local z = math.clamp(deseada.Z, -mitadCorral.Y + C.MargenCaja, mitadCorral.Y - C.MargenCaja)
	local Cajas = ConfiguracionPoderes.Cajas
	local caja = Instance.new("Part")
	caja.Name = "CajaPractica"
	caja.Size = Vector3.one * Cajas.Tamano
	caja.Color = Cajas.Color
	caja.Material = Enum.Material.Glass
	caja.Transparency = Cajas.Transparencia
	caja.Anchored = true
	caja.CanCollide = false
	caja.CanQuery = false
	caja.CanTouch = false
	caja.Position = Vector3.new(centroCorral.X + x, mulita.Position.Y + Cajas.Altura - 1, centroCorral.Z + z)
	caja.Parent = carpeta
	estado.caja = caja
end

local function empezarDuelo(jugador: Player, piloto: Piloto, estado: Estado)
	if estado.duelo ~= nil then
		return
	end
	local ahora = Reloj.ahora()
	local d = ReglasDuelo.nuevo({ piloto }, ahora, CD.Evento.Aviso, ReglasDuelo.secuencia(aleatorio, CD), CD)
	estado.duelo = d
	estado.mandadas = 0
	estado.marcadas = 0
	AvisoDuelo:FireClient(jugador, "Empieza", {
		Tipo = "Evento",
		Practica = true,
		Participantes = { { Nombre = piloto.nombre, UserId = jugador.UserId, Aciertos = 0 } },
		Revela = d.revela,
		Termina = d.termina,
		Flechas = #d.flechas,
		Tiempos = ReglasDuelo.tiempos(CD),
	})
end

local function alPedido(jugador: Player, que: any)
	local piloto = Pilotos.deJugador(jugador)
	if piloto == nil or typeof(que) ~= "string" then
		return
	end
	if que == "Empezar" then
		empezar(jugador, piloto)
		return
	end
	local estado = estados[jugador]
	if estado == nil then
		return
	end
	local mulita = ServicioMulitas.obtener(piloto)
	if que == "Terminar" then
		salir(jugador)
		-- Hecha o saltada: no se vuelve a ofrecer sola.
		ServicioDatos.marcarAyuda(jugador, ConfiguracionAyudas.Practica)
	elseif que == "Galope" then
		ControlGalope.llenarEstamina(piloto)
	elseif que == "Caja" and mulita ~= nil and not estado.conPoder then
		ponerCaja(estado, mulita)
	elseif que == "Duelo" then
		empezarDuelo(jugador, piloto, estado)
	elseif que == "Cambiar" and mulita ~= nil and estado.duelo == nil then
		quitarPoder(jugador, estado)
		estado.dosPoderes = true
		mulita:SetAttribute("Poder", C.PoderesCambio[1])
		mulita:SetAttribute("PoderReserva", C.PoderesCambio[2])
	end
end

-- ── Cada cuadro ──────────────────────────────────────────────────────────────

local function revisarDuelo(jugador: Player, estado: Estado, ahora: number)
	local d = estado.duelo
	if d == nil then
		return
	end
	-- Cada flecha recién cuando sale, como en un duelo de verdad.
	while estado.mandadas < #d.flechas and ahora >= d.flechas[estado.mandadas + 1].abre do
		estado.mandadas += 1
		local flecha = d.flechas[estado.mandadas]
		AvisoDuelo:FireClient(jugador, "Flecha", estado.mandadas, flecha.simbolo, flecha.cierra)
	end
	if ReglasDuelo.terminado(d, ahora, CD) then
		estado.duelo = nil
		-- Como el resultado de un GO BEYOND, pero sin premio (Premio nil).
		local tabla = {}
		for _, fila in ReglasDuelo.puestos(d) do
			table.insert(tabla, { Nombre = fila.quien.nombre, Aciertos = fila.aciertos, Puesto = fila.puesto })
		end
		AvisoDuelo:FireClient(jugador, "Resultado", {
			Tipo = "Evento",
			Practica = true,
			Tabla = tabla,
			Flechas = #d.flechas,
		})
	end
end

local function alPasarCuadro()
	if next(estados) == nil then
		return
	end
	local ahora = Reloj.ahora()
	for jugador, estado in estados do
		-- Si empezó a correr (no debería: no cuenta para la sala), se corta.
		if jugador:GetAttribute("Corriendo") == true then
			salir(jugador)
			continue
		end
		local piloto = Pilotos.deJugador(jugador)
		local mulita = if piloto ~= nil then ServicioMulitas.obtener(piloto) else nil
		local caja = estado.caja
		if caja ~= nil and mulita ~= nil
			and (mulita.Position - caja.Position).Magnitude <= ConfiguracionPoderes.Cajas.RadioRecoger + 1
		then
			quitarCaja(estado)
			estado.conPoder = true
			mulita:SetAttribute("Poder", C.PoderCaja)
		end
		-- Si la fase cambió y ControlPoderes limpió los poderes, se puede pedir
		-- otra caja.
		if estado.conPoder and mulita ~= nil and mulita:GetAttribute("Poder") == nil then
			estado.conPoder = false
		end
		revisarDuelo(jugador, estado, ahora)
	end
end

-- Las respuestas del duelo de práctica (el de verdad las recibe ControlDuelo;
-- a quien no está en un duelo de verdad, ese las ignora).
local function alTecla(jugador: Player, indice: any, simbolo: any)
	local estado = estados[jugador]
	local piloto = Pilotos.deJugador(jugador)
	local d = if estado ~= nil then estado.duelo else nil
	if d == nil or piloto == nil then
		return
	end
	local bien, ping = pcall(function()
		return jugador:GetNetworkPing()
	end)
	local margen = ReglasDuelo.margen(if bien then ping else nil, CD)
	local que = ReglasDuelo.responder(d, piloto, indice, simbolo, Reloj.ahora(), margen, CD)
	if que == "acierto" or que == "fallo" then
		AvisoDuelo:FireClient(jugador, "Respuesta", indice, que)
	end
end

-- El botón del poder con el poder de práctica: se gasta y avisa al cliente.
-- (ControlPoderes también recibe el toque, pero fuera de la carrera no hace
-- nada.)
local function alUsarPoder(jugador: Player)
	local estado = estados[jugador]
	if estado == nil or not estado.conPoder then
		return
	end
	quitarPoder(jugador, estado)
	Practica:FireClient(jugador, "PoderUsado")
end

-- Q con los dos poderes de práctica: se cambian de lugar y avisa al
-- cliente. (ControlPoderes también lo recibe, pero fuera de la carrera no
-- hace nada.)
local function alCambiarPoder(jugador: Player)
	local estado = estados[jugador]
	local piloto = Pilotos.deJugador(jugador)
	local mulita = if piloto ~= nil then ServicioMulitas.obtener(piloto) else nil
	if estado == nil or not estado.dosPoderes or mulita == nil then
		return
	end
	local activo, reserva = mulita:GetAttribute("Poder"), mulita:GetAttribute("PoderReserva")
	mulita:SetAttribute("Poder", reserva)
	mulita:SetAttribute("PoderReserva", activo)
	Practica:FireClient(jugador, "PoderCambiado")
end

function ServicioPractica.iniciar(mundo: ConstruirPista.Mundo)
	-- El centro del corral: el promedio de sus lugares de aparición.
	local suma = Vector3.zero
	for _, lugar in mundo.lobby do
		suma += lugar.Position
	end
	if #mundo.lobby > 0 then
		centroCorral = suma / #mundo.lobby
	end
	local nueva = Instance.new("Folder")
	nueva.Name = "Practica"
	nueva.Parent = Workspace
	carpeta = nueva
	-- El cliente pone los arcos en el mismo lugar: se publica el centro.
	nueva:SetAttribute("CentroCorral", centroCorral)

	LimiteMensajes.conectar(Practica, alPedido)
	LimiteMensajes.conectar(TeclaDuelo, alTecla)
	LimiteMensajes.conectar(UsarPoder, alUsarPoder)
	LimiteMensajes.conectar(CambiarPoder, alCambiarPoder)
	RunService.Heartbeat:Connect(alPasarCuadro)
	Players.PlayerRemoving:Connect(salir)
end

return ServicioPractica
