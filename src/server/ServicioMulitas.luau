--!strict
-- ServicioMulitas
-- Crea la mulita de cada piloto (jugador o IA) y es el ÚNICO que la mueve
-- desde el servidor:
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
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local ConfiguracionSonido = require(ReplicatedStorage.Compartido.ConfiguracionSonido)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ReglasQuejidos = require(ReplicatedStorage.Compartido.ReglasQuejidos)
local ReglasVuelco = require(ReplicatedStorage.Compartido.ReglasVuelco)
local VientosPista = require(ReplicatedStorage.Compartido.VientosPista)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local Autorizaciones = require(script.Parent.Autorizaciones)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)

-- Avisos de efectos (golpes, poderes) para el sonido y la imagen de los clientes.
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

type Piloto = Pilotos.Piloto

local Apariencia = ConfiguracionMulita.Apariencia
local Fisica = ConfiguracionMulita.Fisica
local Aparicion = ConfiguracionMulita.Aparicion
local Vuelco = ConfiguracionMulita.Vuelco

local PedirReaparecer = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("PedirReaparecer") :: RemoteEvent

local ServicioMulitas = {}

-- {[Piloto]: BasePart?} = "para cada piloto, su pieza (o nil)".
local mulitaDe: { [Piloto]: BasePart? } = {}
-- Jugadores congelados a propósito (por ejemplo, en la cuenta regresiva).
-- Mientras estén aquí, nadie les devuelve el control.
local congelados: { [Piloto]: boolean? } = {}

local carpeta: Folder? = nil

-- Por debajo de esta altura, una mulita se cayó. Empieza en -infinito (nadie se
-- cae) hasta que Principal la defina con los datos de la pista.
local alturaCaida = -math.huge

-- Hora en que cada piloto podrá volver a pedir reaparecer (Retroceso, Y o VOLVER).
local proximaReaparicionManual: { [Piloto]: number? } = {}

-- Cuántas veces se teletransportó cada mulita (ver colocar).
local turnoColocar: { [Piloto]: number? } = {}

-- Cuántas veces se empujó cada mulita (ver aplicarImpulso).
local turnoImpulso: { [Piloto]: number? } = {}

-- Segundos seguidos que cada mulita lleva sobre el vacío (sin pista debajo).
local tiempoSobreVacio: { [Piloto]: number? } = {}
-- Segundos seguidos que cada mulita lleva volcada (ver enderezarSiVolcada).
local tiempoVolcada: { [Piloto]: number? } = {}
-- Quién va en el último tramo de la carrera (lo avisa Partida). Sirve para
-- elegir el sonido chistoso de un golpe; no cambia nada del juego.
local enTramoFinal: { [Piloto]: boolean? } = {}

-- El rayo que busca pista debajo de cada mulita ignora a todas las mulitas: si
-- no, una mulita encima de otra creería que tiene suelo. Se completa en iniciar(),
-- cuando existe la carpeta de mulitas.
local parametrosVacio = RaycastParams.new()
parametrosVacio.FilterType = Enum.RaycastFilterType.Exclude

-- Función que dice dónde debe reaparecer cada piloto. La define la partida
-- (en el lobby, en la parrilla, en el último checkpoint…), así este módulo no
-- necesita saber nada de carreras. La de aquí es solo un respaldo por si nadie
-- definió otra.
local function puntoPorDefecto(_jugador: Piloto): CFrame
	return CFrame.new(Aparicion.PosicionDeRespaldo)
end
local puntoDeReaparicion: (Piloto) -> CFrame = puntoPorDefecto

local crearMulita: (piloto: Piloto) -> ()

-- Funciones a las que se avisa cada vez que se crea una mulita (para vestirla).
local avisosCrear: { (Piloto, BasePart) -> () } = {}

-- ── Control de la física ────────────────────────────────────────────────────

-- Devuelve al piloto el control de la física de su mulita, si corresponde.
-- Se llama después de congelar, teletransportar o castigar.
function ServicioMulitas.devolverControl(piloto: Piloto)
	local mulita = mulitaDe[piloto]
	if mulita == nil or mulita.Parent == nil or congelados[piloto] then
		return
	end
	mulita.Anchored = false
	-- SetNetworkOwner solo funciona en piezas no ancladas que están en el mundo.
	-- Un jugador maneja su propia física (responde sin retraso); la de una IA la
	-- calcula el servidor (nil = el servidor).
	mulita:SetNetworkOwner(piloto.jugador)
end

-- Congela (ancla) o descongela la mulita. Anclada no se mueve ni se cae, y el
-- cliente no la puede mover.
function ServicioMulitas.congelar(piloto: Piloto, congelar: boolean)
	congelados[piloto] = if congelar then true else nil
	local mulita = mulitaDe[piloto]
	if mulita == nil then
		return
	end
	-- Congelar o descongelar termina cualquier salida lanzada (ver rodar).
	mulita:SetAttribute("Rodando", nil)
	if congelar then
		mulita.Anchored = true
		mulita.AssemblyLinearVelocity = Vector3.zero
	else
		ServicioMulitas.devolverControl(piloto)
	end
end

-- Teletransporta la mulita a un lugar y orientación.
-- La anclamos un instante porque, si el piloto es el dueño de la física, su
-- computadora podría "pisar" la nueva posición con la vieja.
function ServicioMulitas.colocar(piloto: Piloto, destino: CFrame)
	local mulita = mulitaDe[piloto]
	if mulita == nil then
		return
	end
	-- Misma clave que la reaparición (que llama a colocar): una sola línea.
	RegistroVelocidad.anotar(piloto, "teletransporte", "lugar")
	mulita:SetAttribute("Rodando", nil)
	mulita.Anchored = true
	mulita.AssemblyLinearVelocity = Vector3.zero
	mulita.AssemblyAngularVelocity = Vector3.zero
	mulita.CFrame = destino
	-- Un teletransporte corta cualquier empujón en curso.
	mulita:SetAttribute("SinControlHasta", nil)

	local orientador = mulita:FindFirstChild("Orientador")
	if orientador ~= nil and orientador:IsA("AlignOrientation") then
		orientador.CFrame = destino.Rotation
	end

	-- Si está congelada a propósito, se queda anclada; si no, la soltamos luego.
	-- El turno evita un problema con dos teletransportes seguidos: el aviso del
	-- primero llegaría cuando el segundo apenas empezó y la soltaría antes de
	-- que la computadora del jugador vea la nueva posición. Solo suelta la
	-- mulita el aviso del ÚLTIMO teletransporte.
	local turno = (turnoColocar[piloto] or 0) + 1
	turnoColocar[piloto] = turno
	task.delay(Aparicion.TiempoAncladaAlColocar, function()
		if turnoColocar[piloto] == turno then
			ServicioMulitas.devolverControl(piloto)
		end
	end)
end

-- Salida lanzada (Óvalo): suelta una mulita congelada para que ruede hacia la
-- línea durante la cuenta regresiva. Su física la calcula el servidor (que la
-- empuja en cada cuadro, ver Partida) y nadie la maneja: el atributo
-- "Rodando" hace que ManejoArcade no la toque. Sigue "congelada" para todo lo
-- demás: nadie le devuelve el control hasta que Partida la descongela con la
-- bandera verde (congelar(false) borra "Rodando").
function ServicioMulitas.rodar(piloto: Piloto)
	local mulita = mulitaDe[piloto]
	if mulita == nil or mulita.Parent == nil then
		return
	end
	-- Se cancela el "soltar luego" del último colocar: si no, a mitad de la
	-- cuenta le daría la física al jugador mientras el servidor sigue
	-- creyendo que la empuja él (visto en Studio: la validación de velocidad
	-- veía posiciones que no cuadraban y avisaba sin trampa).
	turnoColocar[piloto] = (turnoColocar[piloto] or 0) + 1
	mulita:SetAttribute("Rodando", true)
	mulita.Anchored = false
	mulita:SetNetworkOwner(nil)
end

-- ¿Este golpe de otro no le hace nada a la mulita? Pasa si:
--   - la protege la gorra o el comienzo tapado de un duelo (Mulitas.protegida);
--   - acaba de salir volando (protección corta tras un golpe, para que nadie
--     quede tumbado en cadena);
--   - tiene el caldero: lo bloquea, pero el caldero se rompe (solo uno).
-- Lo usan todos los poderes que golpean, también las pulgas y el bostezo.
function ServicioMulitas.bloqueaGolpe(mulita: BasePart): boolean
	if Mulitas.protegida(mulita) or Mulitas.efectoActivo(mulita, "ProteccionGolpeHasta") then
		return true
	end
	if mulita:GetAttribute("Caldero") == true then
		mulita:SetAttribute("Caldero", nil)
		AvisoEfecto:FireAllClients("CalderoRoto", mulita)
		return true
	end
	return false
end

-- Empuja o lanza la mulita (golpe de un poder). "velocidad" se SUMA a la que
-- tiene. "esGolpe" dice si fue otro quien la golpeó (para el sonido y el
-- temblor de cámara); el globo, que te lanza a ti mismo, no es golpe.
-- Durante "duracion" segundos:
--   - el servidor maneja su física (si no, la computadora del jugador, que es la
--     dueña, ignoraría el empujón) y el manejo no la controla (SinControlHasta);
--   - la validación de velocidad acepta el extra (Autorizaciones), más un rato de
--     gracia mientras frena.
-- Devuelve si el empujón se aplicó (false si la mulita no está o el golpe
-- fue bloqueado).
function ServicioMulitas.aplicarImpulso(piloto: Piloto, velocidad: Vector3, duracion: number, esGolpe: boolean?): boolean
	local mulita = mulitaDe[piloto]
	-- Anclada (congelada o reapareciendo): no se la empuja.
	if mulita == nil or mulita.Anchored then
		return false
	end
	-- Los golpes de otros pueden no hacerle nada (gorra, caldero, recién
	-- golpeada). El salto de su propio globo, que no es golpe, siempre va.
	if esGolpe ~= false and ServicioMulitas.bloqueaGolpe(mulita) then
		return false
	end
	-- Autorizamos ANTES de mover: la validación corre en cada cuadro.
	-- Se autoriza el largo completo del empujón (no solo lo horizontal) porque
	-- el seguimiento de la carrera mide el avance en 3D.
	Autorizaciones.autorizar(piloto, velocidad.Magnitude, duracion + ConfiguracionMulita.ValidacionVelocidad.MargenTrasImpulso)
	RegistroVelocidad.anotar(
		piloto,
		string.format(
			"%s de %.0f studs/s (%.0f hacia arriba) por %.1f s",
			if esGolpe == false then "salto propio" else "golpe",
			velocidad.Magnitude,
			velocidad.Y,
			duracion
		)
	)

	local hasta = Reloj.ahora() + duracion
	local anteriorHasta = mulita:GetAttribute("SinControlHasta")
	if typeof(anteriorHasta) ~= "number" or anteriorHasta < hasta then
		mulita:SetAttribute("SinControlHasta", hasta)
	end
	-- Después de un golpe, un rato en que ningún otro la toca.
	if esGolpe ~= false then
		mulita:SetAttribute("ProteccionGolpeHasta", hasta + ConfiguracionPoderes.Equilibrio.ProteccionTrasGolpe)
	end
	if piloto.jugador ~= nil then
		-- Mientras dure el empujón, la física la calcula el servidor, con SU
		-- copia del orientador. Esa copia no se entera de lo que hace el
		-- cliente (lo que cambia el cliente no viaja al servidor): quedaba en
		-- la orientación de la última reaparición, y en Studio la mulita
		-- golpeada daba media vuelta en el aire. La ponemos derecha, mirando
		-- hacia donde mira ahora.
		local orientador = mulita:FindFirstChild("Orientador")
		local mirada = mulita.CFrame.LookVector * Vector3.new(1, 0, 1)
		if orientador ~= nil and orientador:IsA("AlignOrientation") and mirada.Magnitude > 0.1 then
			orientador.CFrame = CFrame.lookAt(Vector3.zero, mirada)
			orientador.Responsiveness = ConfiguracionMulita.Vuelco.RespuestaAire
		end
		mulita:SetNetworkOwner(nil)
	end
	mulita.AssemblyLinearVelocity += velocidad
	-- Aviso a todos los clientes: solo sonido e imagen, no cambia nada del juego.
	-- En un golpe va también qué grupo de sonido chistoso le toca (leve, salir
	-- volando o tumbado en el último tramo).
	if esGolpe == false then
		AvisoEfecto:FireAllClients("Lanzada", mulita)
	else
		local grupo = ReglasQuejidos.grupoGolpe(velocidad.Y, enTramoFinal[piloto] == true, ConfiguracionSonido.Quejidos.SubidaVolando)
		AvisoEfecto:FireAllClients("Golpe", mulita, grupo)
	end

	-- Al terminar, el jugador recupera su física. El turno evita que el aviso de
	-- un empujón viejo devuelva el control en medio de uno nuevo.
	local turno = (turnoImpulso[piloto] or 0) + 1
	turnoImpulso[piloto] = turno
	task.delay(duracion, function()
		if turnoImpulso[piloto] ~= turno or mulitaDe[piloto] ~= mulita or mulita.Parent == nil then
			return
		end
		-- Si mientras tanto se ancló (reaparición, fin de carrera), quien la
		-- ancló le devolverá el control.
		if not mulita.Anchored and piloto.jugador ~= nil then
			mulita:SetNetworkOwner(piloto.jugador)
		end
	end)
	return true
end

-- Lleva al piloto a su punto de reaparición.
function ServicioMulitas.reaparecer(piloto: Piloto)
	RegistroVelocidad.anotar(piloto, "reaparición", "lugar")
	if mulitaDe[piloto] == nil then
		crearMulita(piloto)
	else
		ServicioMulitas.colocar(piloto, puntoDeReaparicion(piloto))
	end
end

function ServicioMulitas.definirPuntoDeReaparicion(funcion: (Piloto) -> CFrame)
	puntoDeReaparicion = funcion
end

-- Llama a "funcion" cada vez que se crea una mulita, antes de ponerla en el
-- mundo (EleccionMulitas la viste así).
function ServicioMulitas.alCrearMulita(funcion: (Piloto, BasePart) -> ())
	table.insert(avisosCrear, funcion)
end

function ServicioMulitas.obtener(piloto: Piloto): BasePart?
	return mulitaDe[piloto]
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
-- ── Red de seguridad contra vuelcos ─────────────────────────────────────────
-- Normalmente la mulita se endereza sola (ver ManejoArcade y ReglasVuelco).
-- Si igual queda volcada más de TiempoVolcada, el servidor la endereza: en el
-- mismo lugar (mismo X y Z, así no avanza ni retrocede: no gana ventaja), sobre
-- el suelo que tenga debajo, derecha y mirando hacia donde sigue la pista
-- (hacia donde mira su último checkpoint). Si debajo no hay suelo que sirva
-- (un hueco, un muro), reaparece en su último checkpoint, como al caerse.
-- No cuenta mientras está anclada (largada, teletransporte), empujada por un
-- poder (SinControlHasta) ni rodando en la salida lanzada; y quieta y
-- derecha (frenando, esperando) nunca está "volcada".
local parametrosEnderezar = RaycastParams.new()
parametrosEnderezar.FilterType = Enum.RaycastFilterType.Exclude

local function enderezar(piloto: Piloto, mulita: BasePart)
	RegistroVelocidad.anotar(piloto, "enderezada tras volcar", "lugar")
	local carpetaMulitas = carpeta
	parametrosEnderezar.FilterDescendantsInstances = if carpetaMulitas ~= nil then { carpetaMulitas } else { mulita }
	local arriba = mulita.Position + Vector3.new(0, mulita.Size.Z, 0)
	local golpe = Workspace:Raycast(arriba, Vector3.new(0, -(mulita.Size.Z * 3), 0), parametrosEnderezar)
	-- Los muros se llaman "Muro…" (ConstruirPista): encima de uno no es pista.
	local esMuro = golpe ~= nil and string.sub(golpe.Instance.Name, 1, 4) == "Muro"
	if golpe == nil or esMuro or not ReglasVuelco.sueloValido(golpe.Normal.Y, Vuelco) then
		ServicioMulitas.reaparecer(piloto)
		return
	end
	local mirada = puntoDeReaparicion(piloto).LookVector
	local normal = golpe.Normal
	local adelante = mirada - normal * mirada:Dot(normal)
	if adelante.Magnitude < 0.1 then
		adelante = Vector3.new(0, 0, -1)
	end
	local centro = golpe.Position + normal * (mulita.Size.Y / 2 + Vuelco.AlturaAlEnderezar)
	ServicioMulitas.colocar(piloto, CFrame.lookAt(centro, centro + adelante.Unit, normal))
end

local function enderezarSiVolcada(piloto: Piloto, mulita: BasePart, dt: number)
	local sinControl = mulita:GetAttribute("SinControlHasta")
	local exenta = mulita:GetAttribute("Rodando") == true
		or (typeof(sinControl) == "number" and Reloj.ahora() < sinControl)
	local tiempo, ya = ReglasVuelco.contarVolcada(tiempoVolcada[piloto] or 0, mulita.CFrame.UpVector.Y, dt, exenta, Vuelco)
	tiempoVolcada[piloto] = if tiempo > 0 then tiempo else nil
	if ya then
		warn(string.format("%s: volcada más de %.1f s. Se endereza.", piloto.nombre, Vuelco.TiempoVolcada))
		enderezar(piloto, mulita)
	end
end

local function revisarCaidas(dt: number)
	for piloto, mulita in mulitaDe do
		if mulita == nil or mulita.Anchored then
			tiempoSobreVacio[piloto] = nil
			tiempoVolcada[piloto] = nil
			continue
		end
		enderezarSiVolcada(piloto, mulita, dt)
		if mulita.Anchored then
			-- Recién enderezada (colocar la ancla un instante).
			continue
		end
		if mulita.Position.Y < alturaCaida then
			tiempoSobreVacio[piloto] = nil
			-- Se cayó de la pista: el sonido chistoso de caída (solo sonido).
			AvisoEfecto:FireAllClients("Caida", mulita)
			ServicioMulitas.reaparecer(piloto)
			continue
		end
		-- Sin altura de caída definida (-infinito) no hay hasta dónde lanzar el rayo.
		if alturaCaida == -math.huge or not sobreElVacio(mulita) then
			tiempoSobreVacio[piloto] = nil
			continue
		end
		local tiempo = (tiempoSobreVacio[piloto] or 0) + dt
		-- En un viento (los saltos del Cielo) se vuela de verdad un buen rato:
		-- ahí el límite es más largo. Si alguien se queda flotando quieto,
		-- igual reaparece.
		local limite = if VientosPista.dentro(mulita.Position, Aparicion.MargenSobreViento)
			then Aparicion.TiempoMaximoEnViento
			else Aparicion.TiempoMaximoSobreVacio
		if tiempo > limite then
			warn(string.format("%s: %.1f s sobre el vacío sin caer. Reaparece.", piloto.nombre, tiempo))
			tiempoSobreVacio[piloto] = nil
			ServicioMulitas.reaparecer(piloto)
		else
			tiempoSobreVacio[piloto] = tiempo
		end
	end
end

-- El piloto apretó R. El servidor decide si corresponde: no si está congelado
-- (cuenta regresiva, resultados) ni si lo pidió hace muy poco.
local function alPedirReaparecer(jugador: Player)
	local piloto = Pilotos.deJugador(jugador)
	if piloto == nil then
		return
	end
	local ahora = Reloj.ahora()
	local mulita = mulitaDe[piloto]
	if mulita == nil or mulita.Anchored or congelados[piloto] then
		return
	end
	if ahora < (proximaReaparicionManual[piloto] or 0) then
		return
	end
	proximaReaparicionManual[piloto] = ahora + Aparicion.EsperaReaparicionManual
	ServicioMulitas.reaparecer(piloto)
end

-- ── Crear y perder mulitas ──────────────────────────────────────────────────

-- Partida avisa quién entra o sale del último tramo de la carrera.
function ServicioMulitas.marcarTramoFinal(piloto: Piloto, si: boolean)
	enTramoFinal[piloto] = if si then true else nil
end

-- Se llama cuando una mulita deja de estar en el mundo (por ejemplo, cayó muy
-- por debajo del mapa y Roblox la borró).
local function alPerderMulita(piloto: Piloto, mulita: BasePart)
	if mulitaDe[piloto] ~= mulita then
		return
	end
	mulitaDe[piloto] = nil

	task.delay(Aparicion.EsperaReaparicion, function()
		if Pilotos.existe(piloto) and mulitaDe[piloto] == nil then
			crearMulita(piloto)
		end
	end)
end

crearMulita = function(piloto: Piloto)
	local destino = puntoDeReaparicion(piloto)

	-- Si alcanzó a aparecer el personaje normal de Roblox, lo borramos: la mulita
	-- lo reemplaza.
	local jugador = piloto.jugador
	if jugador ~= nil and jugador.Character ~= nil then
		jugador.Character:Destroy()
		jugador.Character = nil
	end

	local mulita = Instance.new("Part")
	mulita.Name = Mulitas.nombreDeId(piloto.id)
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
	mulita.Anchored = congelados[piloto] == true

	for _, aviso in avisosCrear do
		aviso(piloto, mulita)
	end

	mulita.Parent = carpeta
	mulitaDe[piloto] = mulita

	if not mulita.Anchored then
		mulita:SetNetworkOwner(piloto.jugador)
	end
	if jugador ~= nil then
		-- El mundo se carga alrededor de la mulita, no del personaje (que no hay).
		jugador.ReplicationFocus = mulita
	end

	mulita.AncestryChanged:Connect(function()
		if not mulita:IsDescendantOf(Workspace) then
			alPerderMulita(piloto, mulita)
		end
	end)
end

local function alQuitarPiloto(piloto: Piloto)
	local mulita = mulitaDe[piloto]
	-- Borramos los registros ANTES de destruir la mulita, para que alPerderMulita
	-- vea que ya no es "su" mulita y no intente hacerla reaparecer.
	mulitaDe[piloto] = nil
	congelados[piloto] = nil
	proximaReaparicionManual[piloto] = nil
	tiempoSobreVacio[piloto] = nil
	tiempoVolcada[piloto] = nil
	turnoColocar[piloto] = nil
	turnoImpulso[piloto] = nil
	enTramoFinal[piloto] = nil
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

	Pilotos.alAgregar(crearMulita)
	Pilotos.alQuitar(alQuitarPiloto)
	RunService.Heartbeat:Connect(revisarCaidas)
	LimiteMensajes.conectar(PedirReaparecer, alPedirReaparecer)
end

return ServicioMulitas
