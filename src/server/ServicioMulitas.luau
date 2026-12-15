--!strict
-- ServicioMulitas
-- Crea la mulita de cada jugador y es el ÚNICO que la mueve desde el servidor:
-- teletransportar, congelar, quitar y devolver el control.
-- ¿Por qué uno solo? Porque varias partes del juego (la partida, la validación
-- de velocidad, las reapariciones) quieren tocar la mulita. Si cada una lo hiciera
-- a su manera, una podría devolver el control mientras otra la tiene congelada.
-- Con un único encargado, esas reglas viven en un solo lugar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)

local Apariencia = ConfiguracionMulita.Apariencia
local Fisica = ConfiguracionMulita.Fisica
local Aparicion = ConfiguracionMulita.Aparicion

local ServicioMulitas = {}

-- {[Player]: BasePart?} = "para cada jugador, su pieza (o nil)".
local mulitaDe: { [Player]: BasePart? } = {}
-- Jugadores congelados a propósito (por ejemplo, en la cuenta regresiva).
-- Mientras estén aquí, nadie les devuelve el control.
local congelados: { [Player]: boolean? } = {}

local carpeta: Folder? = nil

-- Función que dice dónde debe reaparecer cada jugador. Al principio, un punto
-- fijo; la partida la reemplaza (en el lobby, en la parrilla, en el último
-- checkpoint…). Así este módulo no necesita saber nada de carreras.
local function puntoPorDefecto(jugador: Player): CFrame
	-- table.find da la posición del jugador en la lista (1, 2, 3…). La usamos
	-- para ponerlos en fila y que no aparezcan uno dentro del otro.
	local indice = table.find(Players:GetPlayers(), jugador) or 1
	return CFrame.new(Aparicion.Posicion + Vector3.new((indice - 1) * Aparicion.Separacion, 0, 0))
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

-- Le quita al jugador el control por unos segundos: el servidor pasa a mover la
-- mulita. Lo usa la validación de velocidad para frenar a quien va demasiado
-- rápido sin que su computadora lo deshaga al instante.
function ServicioMulitas.quitarControl(jugador: Player, segundos: number)
	local mulita = mulitaDe[jugador]
	if mulita == nil or mulita.Anchored then
		return
	end
	mulita:SetNetworkOwner(nil) -- nil = el servidor
	task.delay(segundos, ServicioMulitas.devolverControl, jugador)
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
	task.delay(Aparicion.TiempoAncladaAlColocar, ServicioMulitas.devolverControl, jugador)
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
	if mulita ~= nil then
		mulita:Destroy()
	end
end

-- Arranca el servicio. Se llama una sola vez, desde Principal.
function ServicioMulitas.iniciar()
	-- Apagamos el personaje automático de Roblox: nuestra mulita lo reemplaza.
	Players.CharacterAutoLoads = false

	local nuevaCarpeta = Instance.new("Folder")
	nuevaCarpeta.Name = Mulitas.NombreCarpeta
	nuevaCarpeta.Parent = Workspace
	carpeta = nuevaCarpeta

	Players.PlayerAdded:Connect(crearMulita)
	Players.PlayerRemoving:Connect(alSalirJugador)
	for _, jugador in Players:GetPlayers() do
		crearMulita(jugador)
	end
end

return ServicioMulitas
