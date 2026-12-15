--!strict
-- CrearMulitas
-- Reemplaza el personaje normal de Roblox por una mulita (por ahora un bloque
-- marrón), una por jugador.
-- Lo hace el servidor porque el servidor decide qué existe en el mundo: si cada
-- cliente creara su propia mulita, los demás jugadores no la verían.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)

local Apariencia = ConfiguracionMulita.Apariencia
local Fisica = ConfiguracionMulita.Fisica
local Aparicion = ConfiguracionMulita.Aparicion

-- Apagamos el personaje automático. Sin esto, Roblox crearía además el muñeco
-- de siempre para cada jugador.
Players.CharacterAutoLoads = false

-- Carpeta donde viven todas las mulitas.
local carpeta = Instance.new("Folder")
carpeta.Name = Mulitas.NombreCarpeta
carpeta.Parent = Workspace

-- Recordamos la mulita y el lugar de salida de cada jugador.
-- {[Player]: BasePart?} se lee: "una tabla donde la llave es un jugador y el
-- valor es una pieza o nil". El "?" es porque preguntar por un jugador que no
-- está en la tabla da nil, y queremos que --!strict nos obligue a contemplarlo.
local mulitaDe: { [Player]: BasePart? } = {}
local lugarDe: { [Player]: number? } = {}

-- Busca el primer lugar de salida libre (1, 2, 3…).
-- Reusamos lugares: si se va el jugador del lugar 1, el próximo que entre lo ocupa,
-- en vez de aparecer cada vez más lejos.
local function buscarLugarLibre(): number
	local lugar = 1
	while true do
		local ocupado = false
		for _, otroLugar in lugarDe do
			if otroLugar == lugar then
				ocupado = true
				break
			end
		end
		if not ocupado then
			return lugar
		end
		lugar += 1
	end
end

-- Posición de salida de un lugar: los lugares se ponen en fila hacia el costado.
local function posicionDeLugar(lugar: number): Vector3
	return Aparicion.Posicion + Vector3.new((lugar - 1) * Aparicion.Separacion, 0, 0)
end

-- Declaramos crearMulita antes de escribirla porque la función que reaparece
-- (más abajo) la necesita, y crearMulita a su vez usa esa función.
local crearMulita: (jugador: Player) -> ()

-- Se llama cuando una mulita deja de estar en el mundo (por ejemplo, se cayó
-- por debajo del mapa y Roblox la borró).
local function alPerderMulita(jugador: Player, mulita: BasePart)
	-- Si ya tiene otra mulita, esta era vieja: no hay que hacer nada.
	if mulitaDe[jugador] ~= mulita then
		return
	end
	mulitaDe[jugador] = nil

	-- task.delay ejecuta la función después de unos segundos, sin detener el
	-- resto del script mientras tanto.
	task.delay(Aparicion.EsperaReaparicion, function()
		-- Comprobamos que siga en el juego: pudo irse durante la espera.
		if jugador.Parent == Players and mulitaDe[jugador] == nil then
			crearMulita(jugador)
		end
	end)
end

crearMulita = function(jugador: Player)
	-- "a or b" da a si no es nil, y si no da b. Así reusamos el lugar que ya
	-- tenía (al reaparecer sale del mismo sitio) o buscamos uno libre.
	local lugar = lugarDe[jugador] or buscarLugarLibre()
	lugarDe[jugador] = lugar

	-- Instance.new crea un objeto nuevo. "Part" es un bloque.
	local mulita = Instance.new("Part")
	mulita.Name = Mulitas.nombreDe(jugador)
	mulita.Size = Apariencia.Tamano
	mulita.Color = Apariencia.Color
	mulita.Material = Enum.Material.SmoothPlastic
	-- CFrame = posición + rotación. Sin rotación mira hacia -Z, la "adelante" de Roblox.
	mulita.CFrame = CFrame.new(posicionDeLugar(lugar))

	-- Fricción 0 a propósito (no es un número para ajustar): el manejo lo
	-- calcula nuestro script. Si el suelo además frenara la mulita, los dos
	-- pelearían y el manejo se sentiría trabado.
	-- Los dos últimos números (100) hacen que la fricción de la mulita mande
	-- sobre la del suelo cuando se tocan.
	mulita.CustomPhysicalProperties = PhysicalProperties.new(Fisica.Densidad, 0, 0, 100, 100)

	-- Attachment: un punto de agarre dentro de la pieza. Las restricciones
	-- físicas (como la de abajo) se enganchan de ahí.
	local centro = Instance.new("Attachment")
	centro.Name = "Centro"
	centro.Parent = mulita

	-- AlignOrientation gira la pieza hacia la orientación que le pidamos.
	-- La usamos para que la mulita no se vuelque nunca y para que el cliente
	-- solo tenga que decir "mira hacia allá".
	local orientador = Instance.new("AlignOrientation")
	orientador.Name = "Orientador"
	orientador.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientador.Attachment0 = centro
	orientador.MaxTorque = math.huge
	orientador.Responsiveness = Fisica.RespuestaOrientacion
	orientador.CFrame = mulita.CFrame.Rotation
	orientador.Parent = mulita

	mulita.Parent = carpeta
	mulitaDe[jugador] = mulita

	-- Le damos a este jugador el control de la física de su mulita
	-- ("network ownership"). Así su computadora la mueve al instante, sin esperar
	-- la ida y vuelta al servidor. Solo funciona después de ponerla en el mundo.
	mulita:SetNetworkOwner(jugador)

	-- Con "streaming", cada jugador recibe solo la parte del mapa cercana a su
	-- foco. Sin personaje no hay foco, así que le decimos que siga a la mulita.
	jugador.ReplicationFocus = mulita

	-- AncestryChanged avisa cuando la mulita cambia de lugar en el árbol del
	-- juego; si ya no está dentro de Workspace, la perdimos.
	mulita.AncestryChanged:Connect(function()
		if not mulita:IsDescendantOf(Workspace) then
			alPerderMulita(jugador, mulita)
		end
	end)
end

local function alEntrarJugador(jugador: Player)
	crearMulita(jugador)
end

local function alSalirJugador(jugador: Player)
	local mulita = mulitaDe[jugador]
	-- Borramos los registros ANTES de destruir la mulita, para que alPerderMulita
	-- vea que ya no es "su" mulita y no intente hacerla reaparecer.
	mulitaDe[jugador] = nil
	lugarDe[jugador] = nil
	if mulita ~= nil then
		mulita:Destroy()
	end
end

Players.PlayerAdded:Connect(alEntrarJugador)
Players.PlayerRemoving:Connect(alSalirJugador)

-- Los jugadores que entraron antes de que este script empezara (pasa en Studio).
for _, jugador in Players:GetPlayers() do
	alEntrarJugador(jugador)
end
