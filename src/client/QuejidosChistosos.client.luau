--!strict
-- QuejidosChistosos
-- Cuando a un corredor le pegan o se cae de la pista, suelta un sonido
-- chistoso al azar del grupo que toca (ConfiguracionSonido.Quejidos):
--   - golpe leve, salir volando, tumbado en el último tramo (los avisa el
--     servidor junto con el golpe);
--   - caída de la pista (aviso "Caida").
-- Nunca repite el anterior, cambia un poco el tono cada vez y suena más bajo
-- cuanto más lejos pasa. Para que 8 corredores no saturen, hay una espera por
-- corredor, una espera corta entre dos cualesquiera y un máximo a la vez
-- (ReglasQuejidos).
-- Si un grupo no tiene audios o el elegido no cargó, en una caída suena el
-- golpe de siempre (Efectos.Golpe); en un golpe, el de siempre ya sonó
-- (SonidosCarrera) y no se agrega nada. Nunca da error.
-- Tiene su propia perilla de volumen ("Sonidos chistosos" en Opciones).
-- Solo suena: no cambia nada del juego.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local ConfiguracionSonido = require(ReplicatedStorage.Compartido.ConfiguracionSonido)
local ReglasQuejidos = require(ReplicatedStorage.Compartido.ReglasQuejidos)
local PreferenciasSonido = require(script.Parent.PreferenciasSonido)

local Q = ConfiguracionSonido.Quejidos
local jugador = Players.LocalPlayer
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

-- ── Cables (igual que en SonidosCarrera) ─────────────────────────────────────
local carpeta = Instance.new("Folder")
carpeta.Name = "QuejidosChistosos"
carpeta.Parent = SoundService

local salida = Instance.new("AudioDeviceOutput")
salida.Name = "Parlantes"
salida.Parent = carpeta

local function conectar(desde: Instance, hasta: Instance)
	local cable = Instance.new("Wire")
	cable.SourceInstance = desde
	cable.TargetInstance = hasta
	cable.Parent = desde
end

local function perilla(nombre: string): AudioFader
	local fader = Instance.new("AudioFader")
	fader.Name = nombre
	fader.Parent = carpeta
	conectar(fader, salida)
	return fader
end

-- Una perilla para los chistosos y otra para el golpe de repuesto (que sigue
-- el volumen de los efectos, como siempre).
local perillaChistosos = perilla("Chistosos")
local perillaEfectos = perilla("Efectos")
local function aplicarVolumenes()
	perillaChistosos.Volume = PreferenciasSonido.chistosos()
	perillaEfectos.Volume = PreferenciasSonido.efectos()
end
aplicarVolumenes()
PreferenciasSonido.alCambiar(aplicarVolumenes)

local function reproductor(nombre: string, audio: number, destino: Instance): AudioPlayer
	local reproductor = Instance.new("AudioPlayer")
	reproductor.Name = nombre
	reproductor.Asset = "rbxassetid://" .. tostring(audio)
	reproductor.Parent = carpeta
	conectar(reproductor, destino)
	return reproductor
end

-- Un reproductor por audio, creado una sola vez al entrar: así cargan antes
-- del primer golpe y se puede contar cuántos suenan a la vez.
local reproductores: { [number]: AudioPlayer? } = {}
for _, lista in Q.Grupos do
	for _, audio in lista do
		if audio > 0 and reproductores[audio] == nil then
			reproductores[audio] = reproductor("Quejido" .. tostring(audio), audio, perillaChistosos)
		end
	end
end
local repuesto = reproductor("GolpeRepuesto", ConfiguracionSonido.Efectos.Golpe.Audio, perillaEfectos)

local function sonandoAhora(): number
	local cuantos = 0
	for _, r in reproductores do
		if r ~= nil and r.IsPlaying then
			cuantos += 1
		end
	end
	if repuesto.IsPlaying then
		cuantos += 1
	end
	return cuantos
end

-- Qué tan fuerte se oye algo en "posicion" (las mismas distancias que los
-- golpes de SonidosCarrera).
local function factorDistancia(posicion: Vector3): number
	local camara = Workspace.CurrentCamera
	if camara == nil then
		return 1
	end
	local distancia = (camara.CFrame.Position - posicion).Magnitude
	local desde = ConfiguracionSonido.DistanciaPlena
	local hasta = ConfiguracionSonido.DistanciaSilencio
	return math.clamp(1 - (distancia - desde) / math.max(hasta - desde, 1), 0, 1)
end

local estado = ReglasQuejidos.nuevoEstado()
local azar = Random.new()
-- Cuántas veces empezó cada reproductor (para no cortar uno que volvió a sonar).
local turnos: { [AudioPlayer]: number } = {}

local function tocar(r: AudioPlayer, volumen: number, velocidad: number)
	r.Volume = volumen
	r.PlaybackSpeed = velocidad
	r.TimePosition = 0
	r:Play()
	-- Los silbatos largos se cortan a DuracionMaxima (si no volvió a sonar
	-- a empezar mientras tanto: el turno lo dice).
	local miTurno = (turnos[r] or 0) + 1
	turnos[r] = miTurno
	task.delay(Q.DuracionMaxima, function()
		if turnos[r] == miTurno then
			r:Stop()
		end
	end)
end

local function quejarse(mulita: BasePart, grupo: string, repuestoSiFalla: boolean)
	if PreferenciasSonido.chistosos() <= 0 then
		return
	end
	local mia = mulita.Name == "Mulita_" .. tostring(jugador.UserId)
	local factor = if mia then 1 else factorDistancia(mulita.Position)
	if factor <= 0 then
		return
	end
	local ahora = os.clock()
	if not ReglasQuejidos.puede(estado, mulita.Name, ahora, sonandoAhora(), Q) then
		return
	end
	ReglasQuejidos.anotar(estado, mulita.Name, ahora)
	local lista = Q.Grupos[grupo] or {}
	local audio = ReglasQuejidos.elegir(estado, lista, function(n: number): number
		return azar:NextInteger(1, n)
	end)
	local r = if audio ~= nil then reproductores[audio] else nil
	-- IsReady es false si el audio todavía no cargó o no se pudo cargar.
	if r ~= nil and r.IsReady then
		tocar(r, Q.Volumen * factor, ReglasQuejidos.tono(Q.Velocidad, azar:NextNumber(), Q))
	elseif repuestoSiFalla then
		local golpe = ConfiguracionSonido.Efectos.Golpe
		tocar(repuesto, golpe.Volumen * factor, ReglasQuejidos.tono(golpe.Velocidad, azar:NextNumber(), Q))
	end
end

AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulita: any, grupo: any)
	if typeof(mulita) ~= "Instance" or not mulita:IsA("BasePart") then
		return
	end
	if tipo == "Golpe" and typeof(grupo) == "string" then
		quejarse(mulita, grupo, false)
	elseif tipo == "Caida" then
		quejarse(mulita, "Caida", true)
	end
end)
