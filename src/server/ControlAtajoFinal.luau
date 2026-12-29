--!strict
-- ControlAtajoFinal
-- El atajo del Óvalo del Pelero que solo se abre en la última vuelta.
--   - Las dos puertas del atajo (las arma ConstruirPista) están en el grupo de
--     choque "PuertaAtajo", que no choca con el grupo "UltimaVuelta".
--   - En cada cuadro de la carrera, cada mulita que corre su última vuelta
--     pasa al grupo "UltimaVuelta" (la puerta no la frena); las demás
--     vuelven al grupo normal ("Default"). Los grupos de choque los respeta
--     también la física que calcula la computadora del jugador.
--   - El servidor no le cree a nadie: si una mulita aparece adentro del
--     atajo sin estar en su última vuelta (por ejemplo, un tramposo que
--     atravesó la puerta), reaparece en su último checkpoint.
-- Cada cliente pinta las puertas de verde cuando le toca (EstadioCliente).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local ConstruirPista = require(script.Parent.ConstruirPista)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")

local ControlAtajoFinal = {}

-- Un atajo vigilado: sus dos puntas (en el mundo) y su ancho.
type Vigilado = { desde: Vector3, hasta: Vector3, ancho: number }

-- Por nombre de pista, los atajos que solo se abren en la última vuelta.
local vigiladosPorPista: { [string]: { Vigilado } } = {}

-- Pone la mulita (y sus piezas) en un grupo de choque.
local function ponerGrupo(mulita: BasePart, grupo: string)
	if mulita.CollisionGroup == grupo then
		return
	end
	mulita.CollisionGroup = grupo
	for _, pieza in mulita:GetDescendants() do
		-- Los adornos (el conductor) siguen sin chocar con nada.
		if pieza:IsA("BasePart") and pieza.CollisionGroup ~= Nombres.GruposChoque.Adornos then
			pieza.CollisionGroup = grupo
		end
	end
end

-- ¿La posición está sobre el puente del atajo (entre los dos muros del
-- camino, no en el camino mismo)?
local function dentroDe(atajo: Vigilado, posicion: Vector3): boolean
	local largo = (atajo.hasta - atajo.desde).Magnitude
	local direccion = (atajo.hasta - atajo.desde).Unit
	local relativo = posicion - atajo.desde
	local a = relativo:Dot(direccion)
	local afuera = ConfiguracionPista.Ancho / 2 + ConfiguracionPista.GrosorMuro
	if a < afuera or a > largo - afuera then
		return false
	end
	local costado = Vector3.new(relativo.X, 0, relativo.Z) - Vector3.new(direccion.X, 0, direccion.Z) * a
	return costado.Magnitude <= atajo.ancho / 2 + 4 and math.abs(relativo.Y) < 30
end

local function revisar()
	local pista = EstadoPartida:GetAttribute("Pista")
	local vigilados = if typeof(pista) == "string" then vigiladosPorPista[pista] else nil
	if vigilados == nil then
		return
	end
	local enCarrera = EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera
	local vueltas = ConfiguracionCarrera.vueltasDe(pista)
	for _, corredor in SeguimientoCarrera.lista() do
		local mulita = ServicioMulitas.obtener(corredor.piloto)
		if mulita == nil then
			continue
		end
		local ultima = enCarrera and not corredor.terminado and SeguimientoCarrera.vueltaActual(corredor) >= vueltas
		ponerGrupo(mulita, if ultima then Nombres.GruposChoque.UltimaVuelta else "Default")
		if enCarrera and not ultima and not corredor.terminado and not mulita.Anchored then
			for _, atajo in vigilados do
				if dentroDe(atajo, mulita.Position) then
					RegistroVelocidad.anotar(corredor.piloto, "en el atajo cerrado: reaparece")
					ServicioMulitas.reaparecer(corredor.piloto)
					break
				end
			end
		end
	end
end

-- Al salir de la carrera, todas vuelven al grupo normal.
local function alCambiarFase()
	if EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera then
		return
	end
	for _, corredor in SeguimientoCarrera.lista() do
		local mulita = ServicioMulitas.obtener(corredor.piloto)
		if mulita ~= nil then
			ponerGrupo(mulita, "Default")
		end
	end
end

-- Arranca. Se llama una sola vez, desde Principal.
function ControlAtajoFinal.iniciar(mundo: ConstruirPista.Mundo)
	for _, datos in mundo.pistas do
		local lista: { Vigilado } = {}
		local atajos = datos.tema.Atajos
		if atajos ~= nil then
			for _, atajo in atajos do
				if atajo.SoloUltimaVuelta then
					table.insert(lista, { desde = datos.tema.Origen + atajo.Desde, hasta = datos.tema.Origen + atajo.Hasta, ancho = atajo.Ancho })
				end
			end
		end
		if #lista > 0 then
			vigiladosPorPista[datos.nombre] = lista
		end
	end
	RunService.Heartbeat:Connect(revisar)
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
end

return ControlAtajoFinal

