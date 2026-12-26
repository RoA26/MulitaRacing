--!strict
-- ServicioMulitas
-- Crea la mulita de cada jugador y es el ÚNICO que la mueve desde el servidor:
-- teletransportar, congelar y devolver el control.
-- ¿Por qué uno solo? Porque varias partes del juego (la partida, la validación
-- de velocidad, las reapariciones) quieren tocar la mulita. Si cada una lo hiciera
-- a su manera, una podría devolver el control mientras otra la tiene congelada.
-- Con un único encargado, esas reglas viven en un solo lugar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local LimiteMensajes = require(script.Parent.LimiteMensajes)

local Apariencia = ConfiguracionMulita.Apariencia
local Fisica = ConfiguracionMulita.Fisica
local Aparicion = ConfiguracionMulita.Aparicion

local PedirReaparecer = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("PedirReaparecer") :: RemoteEvent

local ServicioMulitas = {}

-- {[Player]: BasePart?} = "para cada jugador, su pieza (o nil)".
local mulitaDe: { [Player]: BasePart? } = {}
-- Jugadores congelados a propósito (por ejemplo, en la cuenta regresiva).
-- Mientras estén aquí, nadie les devuelve el control.
local congelados: { [Player]: boolean? } = {}

local carpeta: Folder? = nil

-- Por debajo de esta altura, una mulita se cayó. Empieza en -infinito (nadie se
-- cae) hasta que Principal la defina con los datos de la pista.
local alturaCaida = -math.huge

-- Hora en que cada jugador podrá volver a pedir reaparecer con R.
local proximaReaparicionManual: { [Player]: number? } = {}

-- Cuántas veces se teletransportó cada mulita (ver colocar).
local turnoColocar: { [Player]: number? } = {}

-- Segundos seguidos que cada mulita lleva sobre el vacío (sin pista debajo).
local tiempoSobreVacio: { [Player]: number? } = {}

-- El rayo que busca pista debajo de cada mulita ignora a todas las mulitas: si
-- no, una mulita encima de otra creería que tiene suelo. Se completa en iniciar(),
-- cuando existe la carpeta de mulitas.
local parametrosVacio = RaycastParams.new()
parametrosVacio.FilterType = Enum.RaycastFilterType.Exclude

-- Función que dice dónde debe reaparecer cada jugador. La define la partida
-- (en el lobby, en la parrilla, en el último checkpoint…), así este módulo no
-- necesita saber nada de carreras. La de aquí es solo un respaldo por si nadie
-- definió otra.
local function puntoPorDefecto(_jugador: Player): CFrame
	return CFrame.new(Aparicion.PosicionDeRespaldo)
end
local puntoDeReaparicion: (Player) -> CFrame = puntoPorDefecto

local crearMulita: (jugador: Player) -> ()

-- ── Control de la física ────────────────────────────────────────────────────

-- Devuelve al jugador el control de la física de su mulita, si corresponde.
-- Se llama después de congelar, teletransportar o castigar.
function ServicioMulitas.devolverControl(jugador: Player)
	local mulita = mulitaDe[jugador]
	if mulita == nil or mulita.Parent == nil or congelados[jugador] then
		return
	end
	mulita.Anchored = false
	-- SetNetworkOwner solo funciona en piezas no ancladas que están en el mundo.
	mulita:SetNetworkOwner(jugador)
end

-- Congela (ancla) o descongela la mulita. Anclada no se mueve ni se cae, y el
-- cliente no la puede mover.
function ServicioMulitas.congelar(jugador: Player, congelar: boolean)
	congelados[jugador] = if congelar then true else nil
	local mulita = mulitaDe[jugador]
	if mulita == nil then
		return
	end
	if congelar then
		mulita.Anchored = true
		mulita.AssemblyLinearVelocity = Vector3.zero
	else
		ServicioMulitas.devolverControl(jugador)
	end
end

-- Teletransporta la mulita a un lugar y orientación.
-- La anclamos un instante porque, si el jugador es el dueño de la física, su
-- computadora podría "pisar" la nueva posición con la vieja.
function ServicioMulitas.colocar(jugador: Player, destino: CFrame)
	local mulita = mulitaDe[jugador]
	if mulita == nil then
		return
	end
	mulita.Anchored = true
	mulita.AssemblyLinearVelocity = Vector3.zero
	mulita.AssemblyAngularVelocity = Vector3.zero
	mulita.CFrame = destino

	local orientador = mulita:FindFirstChild("Orientador")
	if orientador ~= nil and orientador:IsA("AlignOrientation") then
		orientador.CFrame = destino.Rotation
	end

	-- Si está congelada a propósito, se queda anclada; si no, la soltamos luego.
	-- El turno evita un problema con dos teletransportes seguidos: el aviso del
	-- primero llegaría cuando el segundo apenas empezó y la soltaría antes de
	-- que la computadora del jugador vea la nueva posición. Solo suelta la
	-- mulita el aviso del ÚLTIMO teletransporte.
	local turno = (turnoColocar[jugador] or 0) + 1
	turnoColocar[jugador] = turno
	task.delay(Aparicion.TiempoAncladaAlColocar, function()
		if turnoColocar[jugador] == turno then
			ServicioMulitas.devolverControl(jugador)
		end
	end)
end

-- Lleva al jugador a su punto de reaparición.
function ServicioMulitas.reaparecer(jugador: Player)
	if mulitaDe[jugador] == nil then
		crearMulita(jugador)
	else
		ServicioMulitas.colocar(jugador, puntoDeReaparicion(jugador))
	end
end

function ServicioMulitas.definirPuntoDeReaparicion(funcion: (Player) -> CFrame)
	puntoDeReaparicion = funcion
end

function ServicioMulitas.obtener(jugador: Player): BasePart?
	return mulitaDe[jugador]
end

function ServicioMulitas.definirAlturaCaida(altura: number)
	alturaCaida = altura
end

-- ── Caídas y reaparición manual ─────────────────────────────────────────────

-- ¿Hay vacío debajo de la mulita? Lanzamos un rayo hacia abajo hasta la altura
-- de caída: si no encuentra pista (ni lobby), está sobre el vacío.
local function sobreElVacio(mulita: BasePart): boolean
	local largo = math.min(mulita.Position.Y - alturaCaida, Aparicion.LargoMaximoRayoVacio)
	if largo <= 0 then
		return true
	end
	return Workspace:Raycast(mulita.Position, Vector3.new(0, -largo, 0), parametrosVacio) == nil
end

-- En cada cuadro:
--   - quien cayó por debajo de la pista, reaparece. Lo revisamos nosotros en vez
--     de esperar a que Roblox borre la mulita (eso pasa recién muy abajo, a -500,
--     y tardaría varios segundos de caída).
--   - quien lleva demasiado tiempo sobre el vacío, también. Una caída de verdad
--     llega a la altura de caída en medio segundo; quedarse más es que alguien
--     anuló la gravedad (trampa) para cruzar por el aire y cortar camino.
local function revisarCaidas(dt: number)
	for jugador, mulita in mulitaDe do
		if mulita == nil or mulita.Anchored then
			tiempoSobreVacio[jugador] = nil
			continue
		end
		if mulita.Position.Y < alturaCaida then
			tiempoSobreVacio[jugador] = nil
			ServicioMulitas.reaparecer(jugador)
			continue
		end
		-- Sin altura de caída definida (-infinito) no hay hasta dónde lanzar el rayo.
		if alturaCaida == -math.huge or not sobreElVacio(mulita) then
			tiempoSobreVacio[jugador] = nil
			continue
		end
		local tiempo = (tiempoSobreVacio[jugador] or 0) + dt
		if tiempo > Aparicion.TiempoMaximoSobreVacio then
			warn(string.format("%s: %.1f s sobre el vacío sin caer. Reaparece.", jugador.Name, tiempo))
			tiempoSobreVacio[jugador] = nil
			ServicioMulitas.reaparecer(jugador)
		else
			tiempoSobreVacio[jugador] = tiempo
		end
	end
end

-- El jugador apretó R. El servidor decide si corresponde: no si está congelado
-- (cuenta regresiva, resultados) ni si lo pidió hace muy poco.
local function alPedirReaparecer(jugador: Player)
	local ahora = Reloj.ahora()
	local mulita = mulitaDe[jugador]
	if mulita == nil or mulita.Anchored or congelados[jugador] then
		return
	end
	if ahora < (proximaReaparicionManual[jugador] or 0) then
		return
	end
	proximaReaparicionManual[jugador] = ahora + Aparicion.EsperaReaparicionManual
	ServicioMulitas.reaparecer(jugador)
end

-- ── Crear y perder mulitas ──────────────────────────────────────────────────

-- Se llama cuando una mulita deja de estar en el mundo (por ejemplo, cayó muy
-- por debajo del mapa y Roblox la borró).
local function alPerderMulita(jugador: Player, mulita: BasePart)
	if mulitaDe[jugador] ~= mulita then
		return
	end
	mulitaDe[jugador] = nil

	task.delay(Aparicion.EsperaReaparicion, function()
		if jugador.Parent == Players and mulitaDe[jugador] == nil then
			crearMulita(jugador)
		end
	end)
end

crearMulita = function(jugador: Player)
	local destino = puntoDeReaparicion(jugador)

	-- Si alcanzó a aparecer el personaje normal de Roblox, lo borramos: la mulita
	-- lo reemplaza.
	local personaje = jugador.Character
	if personaje ~= nil then
		personaje:Destroy()
		jugador.Character = nil
	end

	local mulita = Instance.new("Part")
	mulita.Name = Mulitas.nombreDe(jugador)
	mulita.Size = Apariencia.Tamano
	mulita.Color = Apariencia.Color
	mulita.Material = Enum.Material.SmoothPlastic
	mulita.CFrame = destino

	-- Fricción 0 a propósito (no es un número para ajustar): el manejo lo
	-- calcula nuestro script. Si el suelo además frenara la mulita, los dos
	-- pelearían y el manejo se sentiría trabado.
	mulita.CustomPhysicalProperties = PhysicalProperties.new(Fisica.Densidad, 0, 0, 100, 100)

	local centro = Instance.new("Attachment")
	centro.Name = "Centro"
	centro.Parent = mulita

	-- Mantiene la mulita derecha y mirando hacia donde diga el cliente.
	local orientador = Instance.new("AlignOrientation")
	orientador.Name = "Orientador"
	orientador.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientador.Attachment0 = centro
	orientador.MaxTorque = math.huge
	orientador.Responsiveness = Fisica.RespuestaOrientacion
	orientador.CFrame = destino.Rotation
	orientador.Parent = mulita

	-- Si nace durante una cuenta regresiva, nace congelada.
	mulita.Anchored = congelados[jugador] == true

	mulita.Parent = carpeta
	mulitaDe[jugador] = mulita

	if not mulita.Anchored then
		mulita:SetNetworkOwner(jugador)
	end
	jugador.ReplicationFocus = mulita

	mulita.AncestryChanged:Connect(function()
		if not mulita:IsDescendantOf(Workspace) then
			alPerderMulita(jugador, mulita)
		end
	end)
end

local function alSalirJugador(jugador: Player)
	local mulita = mulitaDe[jugador]
	-- Borramos los registros ANTES de destruir la mulita, para que alPerderMulita
	-- vea que ya no es "su" mulita y no intente hacerla reaparecer.
	mulitaDe[jugador] = nil
	congelados[jugador] = nil
	proximaReaparicionManual[jugador] = nil
	tiempoSobreVacio[jugador] = nil
	turnoColocar[jugador] = nil
	if mulita ~= nil then
		mulita:Destroy()
	end
end

-- Arranca el servicio. Se llama una sola vez, desde Principal.
function ServicioMulitas.iniciar()
	-- Apagamos el personaje automático de Roblox: nuestra mulita lo reemplaza.
	-- (default.project.json ya lo apaga desde el arranque; esto es por si el
	-- juego se abre sin Rojo.)
	Players.CharacterAutoLoads = false

	local nuevaCarpeta = Instance.new("Folder")
	nuevaCarpeta.Name = Mulitas.NombreCarpeta
	nuevaCarpeta.Parent = Workspace
	carpeta = nuevaCarpeta
	parametrosVacio.FilterDescendantsInstances = { nuevaCarpeta }

	Players.PlayerAdded:Connect(crearMulita)
	Players.PlayerRemoving:Connect(alSalirJugador)
	RunService.Heartbeat:Connect(revisarCaidas)
	LimiteMensajes.conectar(PedirReaparecer, alPedirReaparecer)
	for _, jugador in Players:GetPlayers() do
		crearMulita(jugador)
	end
end

return ServicioMulitas
