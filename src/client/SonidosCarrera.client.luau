--!strict
-- SonidosCarrera
-- Todo lo que suena en la carrera, en TU computadora:
--   - los cascos de tu mulita (más rápidos cuanto más rápido vas, y más
--     fuertes con turbo);
--   - un golpe grave y fuerte cuando te pegan a ti;
--   - el meteorito: el retumbo mientras cae y el impacto (se oyen de lejos);
--   - el resultado de tu galope (perfecto, débil o perdido);
--   - los poderes y los golpes de todos (más bajos si pasan lejos);
--   - los objetos del escenario que se rompen;
--   - lo que pasa después de algunos poderes (peñón roto, varilla chocada,
--     golpes del batazo, Johnatan, tapa, caldero roto);
--   - la voz de MaxSpeed al destapar la lata (cuando esté grabada);
--   - la cuenta regresiva, el "¡YA!" y la meta;
--   - la música de cada pista, que se deforma durante tu súper turbo y se
--     acelera en tu última vuelta.
-- Solo suena: no cambia nada del juego. El servidor avisa de poderes y golpes
-- por el remoto AvisoEfecto.
--
-- Cómo se arma el sonido (la "API de audio" nueva de Roblox):
--   AudioPlayer (reproduce un audio) → Wire (cable) → AudioFader (perilla de
--   volumen) → Wire → AudioDeviceOutput (los parlantes de la computadora).
-- Hay dos perillas: una para efectos y otra para música, y el botón de
-- Opciones las mueve (PreferenciasSonido). La música pasa antes por dos
-- efectos que solo se oyen en el súper turbo:
--   música → AudioPitchShifter (tono) → AudioFlanger (giro) → perilla.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionEventos = require(ReplicatedStorage.Compartido.ConfiguracionEventos)
local ConfiguracionSensacion = require(ReplicatedStorage.Compartido.ConfiguracionSensacion)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local ConfiguracionSonido = require(ReplicatedStorage.Compartido.ConfiguracionSonido)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local MiMulita = require(script.Parent.MiMulita)
local PreferenciasSonido = require(script.Parent.PreferenciasSonido)
local MomentoGalope = require(script.Parent.MomentoGalope)

local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local ResultadoGalope = Remotos:WaitForChild("ResultadoGalope") :: RemoteEvent
local AvisoEfecto = Remotos:WaitForChild("AvisoEfecto") :: RemoteEvent

-- ── Cables ───────────────────────────────────────────────────────────────────
local carpeta = Instance.new("Folder")
carpeta.Name = "SonidosCarrera"
carpeta.Parent = SoundService

local salida = Instance.new("AudioDeviceOutput")
salida.Name = "Parlantes"
salida.Parent = carpeta

-- Conecta "desde" con "hasta" con un cable nuevo.
local function conectar(desde: Instance, hasta: Instance)
	local cable = Instance.new("Wire")
	cable.SourceInstance = desde
	cable.TargetInstance = hasta
	cable.Parent = desde
end

-- El tono de todo (efectos y música), justo antes de los parlantes: lo baja
-- el momento de Vive200 (la tensión) y vuelve a 1. En 1 queda en Bypass
-- (deja pasar el sonido sin tocarlo).
local tonoGeneral = Instance.new("AudioPitchShifter")
tonoGeneral.Name = "TonoMomento"
tonoGeneral.Pitch = 1
tonoGeneral.Bypass = true
tonoGeneral.Parent = carpeta
conectar(tonoGeneral, salida)

local function perilla(nombre: string): AudioFader
	local fader = Instance.new("AudioFader")
	fader.Name = nombre
	fader.Parent = carpeta
	conectar(fader, tonoGeneral)
	return fader
end

local perillaEfectos = perilla("Efectos")
local perillaMusica = perilla("Musica")

local function aplicarVolumenes()
	perillaEfectos.Volume = PreferenciasSonido.efectos()
	perillaMusica.Volume = PreferenciasSonido.musica()
end
aplicarVolumenes()
PreferenciasSonido.alCambiar(aplicarVolumenes)

-- Los efectos del súper turbo sobre la música. Fuera del súper turbo, el tono
-- es 1 (normal) y el flanger está apagado (Bypass = deja pasar el sonido sin
-- tocarlo).
local tonoMusica = Instance.new("AudioPitchShifter")
tonoMusica.Name = "TonoSuperTurbo"
tonoMusica.Pitch = 1
tonoMusica.Parent = carpeta
local giroMusica = Instance.new("AudioFlanger")
giroMusica.Name = "GiroSuperTurbo"
giroMusica.Mix = 0
giroMusica.Depth = ConfiguracionSonido.SuperTurbo.ProfundidadGiro
giroMusica.Rate = ConfiguracionSonido.SuperTurbo.VelocidadGiro
giroMusica.Bypass = true
giroMusica.Parent = carpeta
conectar(tonoMusica, giroMusica)
conectar(giroMusica, perillaMusica)

-- Un reproductor para un sonido de la configuración, conectado a una perilla.
local function reproductor(nombre: string, datos: ConfiguracionSonido.Sonido, destino: Instance): AudioPlayer
	local audio = Instance.new("AudioPlayer")
	audio.Name = nombre
	audio.Asset = "rbxassetid://" .. tostring(datos.Audio)
	audio.Volume = datos.Volumen
	audio.PlaybackSpeed = datos.Velocidad
	audio.Parent = carpeta
	conectar(audio, destino)
	return audio
end

-- Un reproductor por efecto. Si el mismo efecto suena dos veces seguidas, el
-- segundo vuelve a empezar desde el principio (no se apilan: más simple y no
-- satura).
local efectos: { [string]: AudioPlayer } = {}
for nombre, datos in ConfiguracionSonido.Efectos do
	efectos[nombre] = reproductor(nombre, datos, perillaEfectos)
end
local poderes: { [string]: AudioPlayer } = {}
for nombre, datos in ConfiguracionSonido.Poderes do
	poderes[nombre] = reproductor("Poder" .. nombre, datos, perillaEfectos)
end
local golpes: { [string]: AudioPlayer } = {}
for nombre, datos in ConfiguracionSonido.Golpes do
	golpes[nombre] = reproductor("Golpe" .. nombre, datos, perillaEfectos)
end
-- La voz de MaxSpeed, si ya está grabada (0 = vacía: no se crea nada).
local vozMaxSpeed: AudioPlayer? = nil
if ConfiguracionSonido.VozMaxSpeed ~= 0 then
	vozMaxSpeed = reproductor("VozMaxSpeed", { Audio = ConfiguracionSonido.VozMaxSpeed, Volumen = ConfiguracionSonido.VolumenVoz, Velocidad = 1 }, perillaEfectos)
end

-- "factor" baja el volumen (por ejemplo, por la distancia). 1 = normal.
local function sonar(audio: AudioPlayer?, volumenBase: number, factor: number)
	if audio == nil or factor <= 0 then
		return
	end
	audio.Volume = volumenBase * factor
	audio.TimePosition = 0
	audio:Play()
end

local function tocarEfecto(nombre: string)
	local datos = ConfiguracionSonido.Efectos[nombre]
	if datos ~= nil then
		sonar(efectos[nombre], datos.Volumen, 1)
	end
end

-- Qué tan fuerte se oye algo que pasa en "posicion": entero cerca de la
-- cámara, nada desde DistanciaSilencio.
-- "plena" y "silencio" cambian las distancias (la varilla se oye más lejos).
local function factorDistancia(posicion: Vector3, plena: number?, silencio: number?): number
	local camara = Workspace.CurrentCamera
	if camara == nil then
		return 1
	end
	local distancia = (camara.CFrame.Position - posicion).Magnitude
	local desde = plena or ConfiguracionSonido.DistanciaPlena
	local hasta = silencio or ConfiguracionSonido.DistanciaSilencio
	return math.clamp(1 - (distancia - desde) / math.max(hasta - desde, 1), 0, 1)
end

-- ── Galope ───────────────────────────────────────────────────────────────────
ResultadoGalope.OnClientEvent:Connect(function(resultado: string)
	if resultado == Nombres.Galope.Perfecto then
		tocarEfecto("GalopePerfecto")
	elseif resultado == Nombres.Galope.Debil then
		tocarEfecto("GalopeDebil")
	elseif resultado == Nombres.Galope.Perdido then
		tocarEfecto("GalopeFallido")
	end
end)

-- ── Poderes y golpes (los avisa el servidor) ─────────────────────────────────
AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulita: any, poder: any)
	-- El meteorito manda también dónde cae (con el streaming, la pieza puede
	-- no haber llegado todavía a esta pantalla).
	-- Lo mismo los rebotes de la tapa.
	if typeof(tipo) == "string" and ConfiguracionSonido.EnUnLugar[tipo] and typeof(poder) == "Vector3" then
		local datos = ConfiguracionSonido.Golpes[tipo]
		local factor = if ConfiguracionSonido.Lejanos[tipo]
			then factorDistancia(poder, ConfiguracionSonido.VarillaPlena, ConfiguracionSonido.VarillaSilencio)
			else factorDistancia(poder)
		sonar(golpes[tipo], datos.Volumen, factor)
		return
	end
	if typeof(mulita) ~= "Instance" or not mulita:IsA("BasePart") then
		return
	end
	-- Lo tuyo suena siempre entero; lo de los demás, según la distancia.
	local mia = mulita.Name == "Mulita_" .. tostring(jugador.UserId)
	local factor = if mia then 1 else factorDistancia(mulita.Position)
	if tipo == "Poder" and typeof(poder) == "string" then
		local datos = ConfiguracionSonido.Poderes[poder]
		if datos ~= nil then
			-- La sirena del Doom les cae a todos: se oye entera en todas partes.
			sonar(poderes[poder], datos.Volumen, if poder == "Doom" then 1 else factor)
		end
		-- Tu MaxSpeed: la voz, justo al destapar la lata.
		if poder == "MaxSpeed" and mia and vozMaxSpeed ~= nil then
			task.delay(ConfiguracionPoderes.MaxSpeed.Destapar, function()
				sonar(vozMaxSpeed, ConfiguracionSonido.VolumenVoz, 1)
			end)
		end
	elseif tipo == "JohnatanTrueno" and typeof(poder) == "number" then
		-- La cuenta de Johnatan: cada trueno más agudo (el tono viene del
		-- servidor). Al marcado le suena entero.
		local audio: AudioPlayer? = golpes.JohnatanTrueno
		local datos = ConfiguracionSonido.Golpes.JohnatanTrueno
		if audio ~= nil then
			audio.PlaybackSpeed = datos.Velocidad * poder
			sonar(audio, datos.Volumen, factor)
		end
	elseif tipo == "Golpe" then
		sonar(efectos.Golpe, ConfiguracionSonido.Efectos.Golpe.Volumen, factor)
		-- Si te pegaron a ti, además un golpe grave y fuerte.
		if mia then
			sonar(efectos.GolpeFuerte, ConfiguracionSonido.Efectos.GolpeFuerte.Volumen, 1)
		end
	elseif ConfiguracionSonido.Golpes[tipo] ~= nil then
		-- Lo que pasa después de un poder (y el meteorito). La varilla y el
		-- meteorito se oyen desde más lejos.
		local datos = ConfiguracionSonido.Golpes[tipo]
		local f = if mia then 1 else factorDistancia(mulita.Position)
		if ConfiguracionSonido.Lejanos[tipo] then
			f = factorDistancia(mulita.Position, ConfiguracionSonido.VarillaPlena, ConfiguracionSonido.VarillaSilencio)
		end
		sonar(golpes[tipo], datos.Volumen, f)
	elseif tipo == "Rompible" then
		-- Aquí "mulita" es el objeto que se rompió (un fardo, una vasija…).
		sonar(efectos.Rompible, ConfiguracionSonido.Efectos.Rompible.Volumen, factor)
	end
end)

-- ── Cuenta regresiva, "¡YA!" y meta ──────────────────────────────────────────
-- Se mira cada cuadro qué número se ve y suena cuando cambia (así el sonido va
-- junto con el número de la pantalla, aunque haya lag).
local ultimoNumero = -1
local sonoYa = false
local function numero(instancia: Instance, atributo: string): number
	local valor = instancia:GetAttribute(atributo)
	return if typeof(valor) == "number" then valor else 0
end

local function revisarCuenta()
	local fase = EstadoPartida:GetAttribute("Fase")
	local corriendo = jugador:GetAttribute("Corriendo") == true
	if fase == Nombres.Fases.CuentaRegresiva and corriendo then
		local restante = math.max(math.ceil(numero(EstadoPartida, "FinFase") - Reloj.ahora()), 1)
		if restante ~= ultimoNumero then
			ultimoNumero = restante
			tocarEfecto("Cuenta")
		end
		sonoYa = false
	elseif fase == Nombres.Fases.Carrera and corriendo and not sonoYa then
		local desde = Reloj.ahora() - numero(EstadoPartida, "InicioCarrera")
		-- Solo si la carrera recién empieza (no al entrar a una ya empezada).
		if desde < ConfiguracionCarrera.TiempoMensajeYa then
			tocarEfecto("Ya")
		end
		sonoYa = true
		ultimoNumero = -1
	elseif fase ~= Nombres.Fases.Carrera then
		ultimoNumero = if fase == Nombres.Fases.CuentaRegresiva then ultimoNumero else -1
		sonoYa = false
	end
end

jugador:GetAttributeChangedSignal("TiempoFinal"):Connect(function()
	if typeof(jugador:GetAttribute("TiempoFinal")) == "number" then
		tocarEfecto("Meta")
	end
end)

-- ── Cascos ───────────────────────────────────────────────────────────────────
local cascos = reproductor("Cascos", ConfiguracionSonido.Cascos, perillaEfectos)
cascos.Looping = true
cascos.Volume = 0
cascos:Play()

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- El pique propio: al activarse, el rebuzno agudo (una vez por activación,
-- aunque la mulita se vuelva a crear con el pique activo).
local ultimoPique = 0
local function revisarPique()
	local m = mulita
	local hasta = if m ~= nil then m:GetAttribute("PiqueHasta") else nil
	if typeof(hasta) == "number" and hasta ~= ultimoPique and Reloj.ahora() < hasta then
		ultimoPique = hasta
		tocarEfecto("Pique")
	end
end

local function actualizarCascos()
	local m = mulita
	local rapidez = 0
	if m ~= nil and m.Parent ~= nil and not m.Anchored then
		local v = m.AssemblyLinearVelocity
		rapidez = Vector3.new(v.X, 0, v.Z).Magnitude
	end
	if rapidez < ConfiguracionSonido.VelocidadMinimaCascos then
		cascos.Volume = 0
		return
	end
	-- Proporción de la velocidad máxima (más de 1 con turbo).
	local proporcion = math.clamp(rapidez / ConfiguracionMulita.Manejo.VelocidadMaxima, 0, 1.5)
	local minima, maxima = ConfiguracionSonido.VelocidadAudioMinima, ConfiguracionSonido.VelocidadAudioMaxima
	-- Por encima de la máxima (turbo), los cascos suenan más fuertes y más
	-- rápidos: "turbo" va de 0 (a la máxima) a 1 (a una vez y media).
	local S = ConfiguracionSensacion
	local turbo = math.clamp((proporcion - 1) * 2, 0, 1)
	cascos.PlaybackSpeed = minima + (maxima - minima) * math.min(proporcion, 1) + S.CascosVelocidadTurbo * turbo
	cascos.Volume = ConfiguracionSonido.Cascos.Volumen * math.clamp(proporcion, 0.3, 1) * (1 + (S.CascosVolumenTurbo - 1) * turbo)
end

-- ── Música ───────────────────────────────────────────────────────────────────
-- Una por pista. Al cambiar de pista, la anterior baja despacio y la nueva
-- sube (TiempoCambioMusica), sin cortes de golpe.
local musicaActual: AudioPlayer? = nil
local pistaActual: string? = nil
-- 1 = normal; en el tramo final, más rápida (ver actualizarTramoFinal).
local velocidadMusica = 1

local function cambiarMusica()
	local pista = EstadoPartida:GetAttribute("Pista")
	if typeof(pista) ~= "string" or pista == pistaActual then
		return
	end
	pistaActual = pista
	local info = TweenInfo.new(ConfiguracionSonido.TiempoCambioMusica)
	local anterior = musicaActual
	if anterior ~= nil then
		local bajar = TweenService:Create(anterior, info, { Volume = 0 })
		bajar.Completed:Connect(function()
			anterior:Destroy()
		end)
		bajar:Play()
	end
	local datos = ConfiguracionSonido.Musica[pista]
	if datos == nil then
		musicaActual = nil
		return
	end
	local nueva = reproductor("Musica" .. pista, datos, tonoMusica)
	nueva.Looping = true
	nueva.Volume = 0
	nueva:Play()
	TweenService:Create(nueva, info, { Volume = datos.Volumen }):Play()
	musicaActual = nueva
	velocidadMusica = 1
end
EstadoPartida:GetAttributeChangedSignal("Pista"):Connect(cambiarMusica)
cambiarMusica()

-- ── Súper turbo ──────────────────────────────────────────────────────────────
-- 0 = música normal, 1 = deformada del todo. Cambia de a poco (Transicion).
local intensidadSuper = 0
local superAnterior = false

local function actualizarSuperTurbo(dt: number)
	local m = mulita
	local hasta = if m ~= nil then m:GetAttribute("SuperTurboHasta") else nil
	local activo = typeof(hasta) == "number" and Reloj.ahora() < hasta
	-- El "¡zing!" suena al empezar, una vez.
	if activo and not superAnterior then
		tocarEfecto("SuperTurbo")
	end
	superAnterior = activo

	local objetivo = if activo then 1 else 0
	local paso = dt / ConfiguracionSonido.SuperTurbo.Transicion
	if intensidadSuper < objetivo then
		intensidadSuper = math.min(intensidadSuper + paso, objetivo)
	elseif intensidadSuper > objetivo then
		intensidadSuper = math.max(intensidadSuper - paso, objetivo)
	else
		-- Quieto: no hace falta tocar nada.
		return
	end
	local S = ConfiguracionSonido.SuperTurbo
	tonoMusica.Pitch = 1 + (S.TonoMusica - 1) * intensidadSuper
	giroMusica.Mix = S.MezclaGiro * intensidadSuper
	giroMusica.Bypass = intensidadSuper <= 0
end

-- ── Tramo final ──────────────────────────────────────────────────────────────
-- En tu última vuelta (atributo TramoFinal, lo pone el servidor) la música se
-- acelera de a poco; al terminar la carrera vuelve a la normal.
local function actualizarTramoFinal(dt: number)
	local musica = musicaActual
	if musica == nil then
		return
	end
	local T = ConfiguracionEventos.TramoFinal
	local final = jugador:GetAttribute("TramoFinal") == true and jugador:GetAttribute("Corriendo") == true
	local objetivo = if final then T.VelocidadMusica else 1
	local paso = (T.VelocidadMusica - 1) * dt / T.TransicionMusica
	if velocidadMusica < objetivo then
		velocidadMusica = math.min(velocidadMusica + paso, objetivo)
	elseif velocidadMusica > objetivo then
		velocidadMusica = math.max(velocidadMusica - paso, objetivo)
	else
		return
	end
	local datos = if pistaActual ~= nil then ConfiguracionSonido.Musica[pistaActual] else nil
	musica.PlaybackSpeed = (if datos ~= nil then datos.Velocidad else 1) * velocidadMusica
end

RunService.RenderStepped:Connect(function(dt: number)
	local tono = MomentoGalope.valores().tono
	tonoGeneral.Bypass = math.abs(tono - 1) < 0.005
	tonoGeneral.Pitch = tono
	revisarCuenta()
	actualizarCascos()
	revisarPique()
	actualizarSuperTurbo(dt)
	actualizarTramoFinal(dt)
end)
