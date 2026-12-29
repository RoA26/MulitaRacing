--!strict
-- ControlPoderes
-- Las cajas de poderes y los 14 poderes, en el servidor.
--   - Cajas: el servidor mide la distancia de cada mulita a cada caja (no se usa
--     Touched, que el cliente dueño de la física podría falsear). Al pasar por
--     una caja disponible, si tienes lugar, te toca uno según tu posición.
--   - Dos casillas: cada uno lleva el activo y uno de reserva (ver
--     ReglasPoderes.Casillas). E usa el activo; Q (remoto CambiarPoder) los
--     intercambia. Al gastar el activo, la reserva pasa sola a activa.
--   - Usar: el jugador aprieta E (remoto UsarPoder); la IA llama a usar().
--     El servidor comprueba que tengas un poder y decide a quién golpea.
--   - Golpes: pasan por ServicioMulitas.aplicarImpulso, que autoriza el
--     movimiento extra (así la validación de velocidad no castiga a nadie) y
--     decide si el golpe se bloquea (gorra, caldero, recién golpeada).
--   - Equilibrio: como mucho AtaquesGrandesMaximos ataques grandes a la vez
--     (peñón, batazo, martillo, tapa); si ya están, el poder queda guardado.
-- El activo se publica en los atributos "Poder" y "Cargas" de su mulita
-- (otros scripts los leen), y la reserva en "PoderReserva" y
-- "CargasReserva", para su pantalla.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local RutaPista = require(ReplicatedStorage.Compartido.RutaPista)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ControlDuelo = require(script.Parent.ControlDuelo)
local ControlGalope = require(script.Parent.ControlGalope)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local EventosProgreso = require(script.Parent.EventosProgreso)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local ReglasPoderes = require(script.Parent.ReglasPoderes)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local Cajas = ConfiguracionPoderes.Cajas
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida") :: Folder
local UsarPoder = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("UsarPoder") :: RemoteEvent
local CambiarPoder = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("CambiarPoder") :: RemoteEvent
-- Aviso para el sonido de cada poder en los clientes (no cambia nada del juego).
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

local ControlPoderes = {}

type Caja = {
	pieza: Part,
	-- Hora a la que vuelve a estar disponible (0 = ya lo está).
	disponibleDesde: number,
}

local cajas: { Caja } = {}
-- Las dos casillas de cada piloto (sin entrada = las dos vacías).
local casillasDe: { [Piloto]: ReglasPoderes.Casillas } = {}
-- Carpeta para los efectos que se ven (ondas, peñones, muñecos, varillas, globos).
local carpetaEfectos: Folder

local azar = Random.new()
local function aleatorio(): number
	return azar:NextNumber()
end

local function enCarrera(): boolean
	return EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera
end

-- Una pieza decorativa: no choca, no la detectan los rayos y no pesa.
local function piezaAdorno(nombre: string, color: Color3, forma: Enum.PartType, tamano: number): Part
	local pieza = Instance.new("Part")
	pieza.Name = nombre
	pieza.Shape = forma
	pieza.Size = Vector3.new(tamano, tamano, tamano)
	pieza.Color = color
	pieza.Material = Enum.Material.Neon
	pieza.CanCollide = false
	pieza.CanQuery = false
	pieza.CanTouch = false
	pieza.Massless = true
	return pieza
end

-- Partículas pegadas a una mulita durante unos segundos.
local function particulasEn(mulita: BasePart, color: Color3, porSegundo: number, duracion: number)
	local emisor = Instance.new("ParticleEmitter")
	emisor.Color = ColorSequence.new(color)
	emisor.Rate = porSegundo
	emisor.Lifetime = NumberRange.new(0.5, 1)
	emisor.Speed = NumberRange.new(2, 5)
	emisor.SpreadAngle = Vector2.new(180, 180)
	emisor.Size = NumberSequence.new(0.3)
	emisor.Parent = mulita
	task.delay(duracion, function()
		emisor:Destroy()
	end)
end

-- La lista de corredores en orden de carrera, sin los que ya terminaron, y la
-- posición de cada piloto en ella.
local function ordenEnCarrera(): ({ SeguimientoCarrera.Corredor }, { [Piloto]: number })
	local lista: { SeguimientoCarrera.Corredor } = {}
	local posicionDe: { [Piloto]: number } = {}
	for _, corredor in SeguimientoCarrera.ordenados() do
		if not corredor.terminado then
			table.insert(lista, corredor)
			posicionDe[corredor.piloto] = #lista
		end
	end
	return lista, posicionDe
end

-- Mulita de un piloto que se puede golpear ahora (existe y no está anclada).
local function mulitaGolpeable(piloto: Piloto): BasePart?
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita == nil or mulita.Anchored or mulita.Parent == nil then
		return nil
	end
	return mulita
end

-- ── Los poderes ──────────────────────────────────────────────────────────────

local function rebuzno(piloto: Piloto, mulita: BasePart, lista: { SeguimientoCarrera.Corredor })
	local R = ConfiguracionPoderes.Rebuzno
	for _, corredor in lista do
		local otro = corredor.piloto
		local suMulita = if otro ~= piloto then mulitaGolpeable(otro) else nil
		if suMulita ~= nil then
			local d = suMulita.Position - mulita.Position
			local vx, vy, vz = ReglasPoderes.empujeRebuzno(d.X, d.Z, R.Radio, R.Fuerza, R.Arriba)
			if vx ~= nil then
				ServicioMulitas.aplicarImpulso(otro, Vector3.new(vx, vy, vz), R.SinControl)
			end
		end
	end
	-- La onda que se ve: una esfera que crece y se desvanece.
	local onda = piezaAdorno("Rebuzno", R.Color, Enum.PartType.Ball, 1)
	onda.Anchored = true
	onda.Transparency = 0.4
	onda.Position = mulita.Position
	onda.Parent = carpetaEfectos
	local crecer = TweenService:Create(onda, TweenInfo.new(R.DuracionOnda), {
		Size = Vector3.new(R.Radio * 2, R.Radio * 2, R.Radio * 2),
		Transparency = 1,
	})
	crecer:Play()
	crecer.Completed:Once(function()
		onda:Destroy()
	end)
end

-- Cuántos ataques grandes hay en curso (equilibrio).
local ataquesActivos = 0

-- Empieza un ataque grande, si hay lugar. Devuelve la función que lo
-- termina (se puede llamar varias veces: cuenta una sola), o nil si ya hay
-- demasiados.
local function empezarAtaque(): (() -> ())?
	if not ReglasPoderes.puedeAtaqueGrande(ataquesActivos, ConfiguracionPoderes.Equilibrio.AtaquesGrandesMaximos) then
		return nil
	end
	ataquesActivos += 1
	local terminado = false
	return function()
		if not terminado then
			terminado = true
			ataquesActivos -= 1
		end
	end
end

-- Un golpe que manda a volar (peñón, batazo, varilla, martillo, tapa).
-- Devuelve si pegó (false si la mulita no está o el golpe se bloqueó).
type ConfigGolpe = { Arriba: number, Frenado: number, SinControl: number }
local function mandarAVolar(objetivo: Piloto, C: ConfigGolpe): boolean
	local golpeada = mulitaGolpeable(objetivo)
	if golpeada == nil or not enCarrera() then
		return false
	end
	local v = golpeada.AssemblyLinearVelocity
	local gx, gy, gz = ReglasPoderes.golpe(v.X, v.Z, C.Frenado, C.Arriba)
	return ServicioMulitas.aplicarImpulso(objetivo, Vector3.new(gx, gy, gz), C.SinControl)
end

-- Para los rayos de los proyectiles: ven la pista, no las mulitas ni los
-- efectos.
local rayoProyectil = RaycastParams.new()
rayoProyectil.FilterType = Enum.RaycastFilterType.Exclude

local function actualizarRayoProyectil()
	local excluir: { Instance } = { carpetaEfectos }
	local carpetaMulitas = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	if carpetaMulitas ~= nil then
		table.insert(excluir, carpetaMulitas)
	end
	local cajasPoder = Workspace:FindFirstChild("CajasPoder")
	if cajasPoder ~= nil then
		table.insert(excluir, cajasPoder)
	end
	rayoProyectil.FilterDescendantsInstances = excluir
end

-- Pedazos que salen volando y se desvanecen (solo adorno, anclados: no
-- empujan a nadie).
local function pedazos(centro: Vector3, color: Color3, material: Enum.Material, cantidad: number, duracion: number, tamano: number)
	for _ = 1, cantidad do
		local pedazo = piezaAdorno("Pedazo", color, Enum.PartType.Block, tamano * (0.5 + aleatorio() * 0.5))
		pedazo.Material = material
		pedazo.Anchored = true
		pedazo.CFrame = CFrame.new(centro) * CFrame.Angles(aleatorio() * 6, aleatorio() * 6, aleatorio() * 6)
		pedazo.Parent = carpetaEfectos
		local salida = Vector3.new(aleatorio() - 0.5, aleatorio() * 0.8 + 0.2, aleatorio() - 0.5).Unit * (4 + aleatorio() * 4)
		local volar = TweenService:Create(pedazo, TweenInfo.new(duracion, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(centro + salida) * CFrame.Angles(aleatorio() * 6, aleatorio() * 6, aleatorio() * 6),
			Transparency = 1,
		})
		volar:Play()
		volar.Completed:Once(function()
			pedazo:Destroy()
		end)
	end
end

-- La línea central de la pista que se corre (x y z de cada punto, en orden),
-- para que el peñón la siga. Se guarda por pista: no cambia en la carrera.
local rutaGuardada: { nombre: string?, xs: { number }, zs: { number } } = { nombre = nil, xs = {}, zs = {} }
local function rutaActual(): ({ number }, { number })
	local nombre = EstadoPartida:GetAttribute("Pista")
	if rutaGuardada.nombre ~= nombre then
		local xs, zs = {}, {}
		for _, pista in ConfiguracionPista.Pistas do
			if pista.Nombre == nombre then
				for _, punto in pista.Puntos do
					table.insert(xs, pista.Origen.X + punto.X)
					table.insert(zs, pista.Origen.Z + punto.Z)
				end
			end
		end
		rutaGuardada = { nombre = if typeof(nombre) == "string" then nombre else nil, xs = xs, zs = zs }
	end
	return rutaGuardada.xs, rutaGuardada.zs
end

-- Quién quiere enterarse de que un peñón va hacia un piloto (ControladorIA,
-- para que la IA lo esquive a veces).
local alAmenazarPenon: { (objetivo: Piloto, desde: Vector3) -> () } = {}
function ControlPoderes.alAmenazarPenon(funcion: (objetivo: Piloto, desde: Vector3) -> ())
	table.insert(alAmenazarPenon, funcion)
end

-- El peñón: el servidor lo mueve cada cuadro (no es física de Roblox: así
-- nadie puede empujarlo desde su computadora). Rueda siguiendo la línea
-- central de la pista, pegado al piso y dando saltitos; si hay un rival
-- adelante y cerca, se desvía un poco hacia él (gira despacio: se puede
-- esquivar). Al rival más cercano adelante le avisa una vez. Se rompe al
-- chocar con un muro (un rayo hacia adelante que encuentra una pared), al caer
-- a un hueco, al pasar su tiempo o al pegarle a alguien.
local function penon(piloto: Piloto, mulita: BasePart, lista: { SeguimientoCarrera.Corredor }, fin: () -> ())
	local P = ConfiguracionPoderes.Penon
	local mirada = mulita.CFrame.LookVector
	local direccion = Vector3.new(mirada.X, 0, mirada.Z)
	if direccion.Magnitude < 0.01 then
		fin()
		return
	end
	direccion = direccion.Unit
	local radio = P.Tamano / 2
	local propia = Vector3.new(mulita.AssemblyLinearVelocity.X, 0, mulita.AssemblyLinearVelocity.Z):Dot(direccion)
	local velocidad = math.max(propia, 0) + P.Velocidad
	local base = mulita.Position + direccion * (mulita.Size.Z / 2 + P.Tamano)
	local pisoY = mulita.Position.Y - mulita.Size.Y / 2
	local caida = 0
	local xs, zs = rutaActual()
	local avisados: { [Piloto]: boolean } = {}

	local pieza = piezaAdorno("Penon", P.Color, Enum.PartType.Ball, P.Tamano)
	pieza.Material = Enum.Material.Slate
	pieza.Anchored = true
	pieza.Position = Vector3.new(base.X, pisoY + radio, base.Z)
	pieza.Parent = carpetaEfectos
	local polvo = Instance.new("ParticleEmitter")
	polvo.Color = ColorSequence.new(P.ColorPolvo)
	polvo.Rate = 25
	polvo.Lifetime = NumberRange.new(0.4, 0.8)
	polvo.Speed = NumberRange.new(2, 4)
	polvo.SpreadAngle = Vector2.new(60, 60)
	polvo.Size = NumberSequence.new(1, 2.5)
	polvo.Transparency = NumberSequence.new(0.4, 1)
	polvo.EmissionDirection = Enum.NormalId.Bottom
	polvo.Parent = pieza
	actualizarRayoProyectil()

	local inicio = os.clock()
	local giro = CFrame.identity
	local conexion: RBXScriptConnection
	local function romper(conPedazos: boolean)
		conexion:Disconnect()
		fin()
		if conPedazos then
			-- La nube de polvo la suelta cada pantalla con el aviso PenonRoto
			-- (EfectosPoderes): un :Emit() hecho en el servidor no llega a nadie.
			pedazos(pieza.Position, P.Color, Enum.Material.Slate, P.Pedazos, P.DuracionPedazos, radio)
			AvisoEfecto:FireAllClients("PenonRoto", pieza)
		end
		-- Se esconde ya y se borra después (el aviso del sonido la necesita).
		pieza.Transparency = 1
		polvo.Enabled = false
		task.delay(1, function()
			pieza:Destroy()
		end)
	end
	conexion = RunService.Heartbeat:Connect(function(dt: number)
		local t = os.clock() - inicio
		if not enCarrera() or t > P.Vida then
			romper(enCarrera())
			return
		end
		-- Los rivales que podría golpear (todos menos el dueño en su gracia).
		local candidatos: { Piloto } = {}
		local puntos: { { x: number, z: number } } = {}
		for _, corredor in lista do
			local otro = corredor.piloto
			local suMulita = if otro ~= piloto then mulitaGolpeable(otro) else nil
			if suMulita ~= nil then
				table.insert(candidatos, otro)
				table.insert(puntos, { x = suMulita.Position.X, z = suMulita.Position.Z })
			end
		end
		-- Hacia dónde sigue la pista desde aquí.
		local tx, tz = RutaPista.objetivo(xs, zs, base.X, base.Z, P.AdelantePista)
		local haciaPista = Vector3.new(tx - base.X, 0, tz - base.Z)
		haciaPista = if haciaPista.Magnitude > 0.01 then haciaPista.Unit else direccion
		-- Aviso al más cercano adelante (una vez).
		local avisado = ReglasPoderes.masCercanoAdelante(base.X, base.Z, direccion.X, direccion.Z, puntos, P.RadioAviso, P.ConoDesvio)
		if avisado ~= nil and not avisados[candidatos[avisado]] then
			local objetivo = candidatos[avisado]
			avisados[objetivo] = true
			local suMulita = mulitaGolpeable(objetivo)
			if suMulita ~= nil then
				AvisoEfecto:FireAllClients("PenonAviso", suMulita)
			end
			for _, funcion in alAmenazarPenon do
				task.spawn(funcion, objetivo, pieza.Position)
			end
		end
		-- Desvío hacia el rival cercano (si hay).
		local rival = ReglasPoderes.masCercanoAdelante(base.X, base.Z, direccion.X, direccion.Z, puntos, P.RadioDesvio, P.ConoDesvio)
		local rx: number?, rz: number? = nil, nil
		if rival ~= nil then
			local hacia = Vector3.new(puntos[rival].x - base.X, 0, puntos[rival].z - base.Z).Unit
			rx, rz = hacia.X, hacia.Z
		end
		local dx, dz = ReglasPoderes.mezclarRumbo(haciaPista.X, haciaPista.Z, rx, rz, P.PesoDesvio)
		local nx, nz = ReglasPoderes.girarHacia(direccion.X, direccion.Z, dx, dz, P.GiroMaximo, dt)
		direccion = Vector3.new(nx, 0, nz)

		local avance = velocidad * dt
		-- ¿Un muro adelante? (Una pared: lo que encuentra no es casi horizontal.)
		local frente = Workspace:Raycast(Vector3.new(base.X, pisoY + radio, base.Z), direccion * (avance + radio), rayoProyectil)
		if frente ~= nil and frente.Normal.Y < 0.6 then
			romper(true)
			return
		end
		base += direccion * avance
		-- El piso debajo: si hay, lo sigue; si no (un hueco), cae.
		local abajo = Workspace:Raycast(Vector3.new(base.X, pisoY + 12, base.Z), Vector3.new(0, -24, 0), rayoProyectil)
		if abajo ~= nil then
			pisoY = abajo.Position.Y
			caida = 0
		else
			caida += 120 * dt
			pisoY -= caida * dt
			if caida > 60 then
				romper(false)
				return
			end
		end
		local salto = math.abs(math.sin(t * math.pi * P.RebotesPorSegundo)) * P.AlturaRebote
		-- Rueda: gira sobre el eje de costado de la dirección de ahora.
		giro = CFrame.fromAxisAngle(direccion:Cross(Vector3.yAxis), -avance / radio) * giro
		pieza.CFrame = CFrame.new(base.X, pisoY + radio + salto, base.Z) * giro
		-- ¿Le pegó a alguien? A su dueño solo después de la gracia.
		for _, corredor in lista do
			local otro = corredor.piloto
			if otro == piloto and t < P.GraciaDueno then
				continue
			end
			local suMulita = mulitaGolpeable(otro)
			if suMulita ~= nil and (suMulita.Position - pieza.Position).Magnitude <= P.RadioGolpe then
				mandarAVolar(otro, P)
				romper(true)
				return
			end
		end
	end)
end

local function pulgas(lista: { SeguimientoCarrera.Corredor }, posicion: number)
	local P = ConfiguracionPoderes.Pulgas
	local indice = ReglasPoderes.objetivoPulgas(posicion, #lista)
	if indice == nil then
		return
	end
	local objetivo = lista[indice].piloto
	task.delay(P.Demora, function()
		local suMulita = mulitaGolpeable(objetivo)
		if suMulita == nil or not enCarrera() or ServicioMulitas.bloqueaGolpe(suMulita) then
			return
		end
		suMulita:SetAttribute("ControlesInvertidosHasta", Reloj.ahora() + P.Duracion)
		particulasEn(suMulita, P.Color, P.Particulas, P.Duracion)
	end)
end

local function globo(piloto: Piloto, mulita: BasePart)
	local G = ConfiguracionPoderes.Globo
	local mirada = mulita.CFrame.LookVector
	local plana = Vector3.new(mirada.X, 0, mirada.Z)
	if plana.Magnitude < 0.01 then
		return
	end
	plana = plana.Unit
	local vx, vy, vz = ReglasPoderes.saltoGlobo(plana.X, plana.Z, G.Adelante, G.Arriba)
	ServicioMulitas.aplicarImpulso(piloto, Vector3.new(vx, vy, vz), G.SinControl, false)

	-- Lo que se ve: un globo rosado atado arriba de la mulita mientras salta.
	local bola = piezaAdorno("Globo", G.Color, Enum.PartType.Ball, G.TamanoGlobo)
	bola.Material = Enum.Material.SmoothPlastic
	bola.CFrame = mulita.CFrame * CFrame.new(0, mulita.Size.Y / 2 + G.TamanoGlobo / 2, 0)
	local union = Instance.new("WeldConstraint")
	union.Part0 = mulita
	union.Part1 = bola
	union.Parent = bola
	bola.Parent = mulita
	task.delay(G.SinControl, function()
		bola:Destroy()
	end)
end

-- Un cartelito que flota arriba de una mulita unos segundos ("Zzz").
local function cartelEn(mulita: BasePart, texto: string, color: Color3, duracion: number)
	local cartel = Instance.new("BillboardGui")
	cartel.Name = "Cartel"
	cartel.Size = UDim2.fromOffset(80, 40)
	cartel.StudsOffset = Vector3.new(0, 5, 0)
	cartel.AlwaysOnTop = false
	local etiqueta = Instance.new("TextLabel")
	etiqueta.Size = UDim2.fromScale(1, 1)
	etiqueta.BackgroundTransparency = 1
	etiqueta.Font = Enum.Font.GothamBold
	etiqueta.TextSize = 28
	etiqueta.TextColor3 = color
	etiqueta.TextStrokeTransparency = 0.4
	etiqueta.Text = texto
	etiqueta.Parent = cartel
	cartel.Parent = mulita
	task.delay(duracion, function()
		cartel:Destroy()
	end)
end

local function bostezo(piloto: Piloto, mulita: BasePart, lista: { SeguimientoCarrera.Corredor })
	local B = ConfiguracionPoderes.Bostezo
	-- La onda del bostezo: lenta y violeta (se ve venir el sueño).
	local onda = piezaAdorno("Bostezo", B.Color, Enum.PartType.Ball, 1)
	onda.Anchored = true
	onda.Transparency = 0.6
	onda.Material = Enum.Material.SmoothPlastic
	onda.Position = mulita.Position
	onda.Parent = carpetaEfectos
	local crecer = TweenService:Create(onda, TweenInfo.new(B.DuracionOnda), {
		Size = Vector3.new(B.Radio * 2, B.Radio * 2, B.Radio * 2),
		Transparency = 1,
	})
	crecer:Play()
	crecer.Completed:Once(function()
		onda:Destroy()
	end)
	-- Contagia al terminar de bostezar, a quien esté cerca en ese momento.
	task.delay(B.Demora, function()
		if not enCarrera() or mulita.Parent == nil then
			return
		end
		for _, corredor in lista do
			local otro = corredor.piloto
			local suMulita = if otro ~= piloto then mulitaGolpeable(otro) else nil
			if suMulita ~= nil then
				local d = suMulita.Position - mulita.Position
				if ReglasPoderes.dentroDelRadio(d.X, d.Z, B.Radio) and not ServicioMulitas.bloqueaGolpe(suMulita) then
					suMulita:SetAttribute("SuenoHasta", Reloj.ahora() + B.Duracion)
					cartelEn(suMulita, "Zzz", B.Color, B.Duracion)
					AvisoEfecto:FireAllClients("Sueno", suMulita)
				end
			end
		end
	end)
end

-- La gorra del difunto Pupi: el servidor solo marca hasta cuándo te protege. El
-- brillo de colores, la estela y la gorra los dibuja cada pantalla
-- (EfectosPoderes), así no gasta red.
local function gorra(mulita: BasePart)
	mulita:SetAttribute("ProtegidaHasta", Reloj.ahora() + ConfiguracionPoderes.Gorra.Duracion)
end

-- ── Batazo ──
-- A quién está por pegarle un muñeco ahora, y cuándo es el tercer golpe.
type Amenaza = { golpe: number, decidido: boolean, esquivo: boolean }
local amenazas: { [Piloto]: Amenaza } = {}

-- El muñeco de madera: cuerpo, cabeza y un bate, todo anclado; el servidor lo
-- mueve con PivotTo.
local function crearMuneco(B: typeof(ConfiguracionPoderes.Batazo)): Model
	local modelo = Instance.new("Model")
	modelo.Name = "Muneco"
	local cuerpo = piezaAdorno("Cuerpo", B.ColorMadera, Enum.PartType.Cylinder, 1)
	cuerpo.Material = Enum.Material.Wood
	cuerpo.Anchored = true
	cuerpo.Size = Vector3.new(B.Alto * 0.55, B.Alto * 0.45, B.Alto * 0.45)
	-- Un cilindro es largo en su eje X: girado 90° queda parado.
	cuerpo.CFrame = CFrame.Angles(0, 0, math.rad(90))
	cuerpo.Parent = modelo
	local cabeza = piezaAdorno("Cabeza", B.ColorMadera, Enum.PartType.Ball, B.Alto * 0.35)
	cabeza.Material = Enum.Material.Wood
	cabeza.Anchored = true
	cabeza.Position = Vector3.new(0, B.Alto * 0.45, 0)
	cabeza.Parent = modelo
	local bate = piezaAdorno("Bate", B.ColorBate, Enum.PartType.Cylinder, 1)
	bate.Material = Enum.Material.Wood
	bate.Anchored = true
	bate.Size = Vector3.new(B.Alto * 0.8, 0.5, 0.5)
	-- Levantado sobre el hombro derecho, apuntando hacia atrás y arriba.
	bate.CFrame = CFrame.new(B.Alto * 0.3, B.Alto * 0.35, B.Alto * 0.15) * CFrame.Angles(0, math.rad(90), math.rad(50))
	bate.Parent = modelo
	modelo.PrimaryPart = cuerpo
	return modelo
end

local function batazo(piloto: Piloto, mulita: BasePart, objetivo: Piloto, fin: () -> ())
	local B = ConfiguracionPoderes.Batazo
	local muneco = crearMuneco(B)
	local pos = mulita.Position - mulita.CFrame.LookVector * 4
	muneco:PivotTo(CFrame.new(pos))
	muneco.Parent = carpetaEfectos
	local inicio = os.clock()
	local amenaza: Amenaza? = nil
	local golpesSonados = 0
	local conexion: RBXScriptConnection
	local function terminar()
		conexion:Disconnect()
		if amenazas[objetivo] == amenaza then
			amenazas[objetivo] = nil
		end
		fin()
		-- Se hunde en el piso y desaparece.
		for _, parte in muneco:GetChildren() do
			if parte:IsA("BasePart") then
				TweenService:Create(parte, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end
		end
		task.delay(0.5, function()
			muneco:Destroy()
		end)
	end
	conexion = RunService.Heartbeat:Connect(function(dt: number)
		local suMulita = mulitaGolpeable(objetivo)
		if suMulita == nil or not enCarrera() then
			terminar()
			return
		end
		local destino = suMulita.Position - suMulita.CFrame.LookVector * 3.5
		local hacia = Vector3.new(destino.X - pos.X, 0, destino.Z - pos.Z)
		local distancia = hacia.Magnitude
		if amenaza == nil then
			if os.clock() - inicio > B.Vida then
				terminar()
				return
			end
			-- Persigue: corre un poco más rápido que su objetivo.
			local v = suMulita.AssemblyLinearVelocity
			local rapidez = math.max(Vector3.new(v.X, 0, v.Z).Magnitude + B.VentajaVelocidad, B.VelocidadMinima)
			if distancia > 0.01 then
				pos += hacia.Unit * math.min(rapidez * dt, distancia)
			end
			pos = Vector3.new(pos.X, pos.Y + (suMulita.Position.Y - pos.Y) * math.min(dt * 8, 1), pos.Z)
			if distancia <= B.DistanciaAviso then
				-- Lo alcanzó: tres golpes de aviso; el tercero pega.
				local nueva: Amenaza = { golpe = Reloj.ahora() + 2 * B.EntreGolpes, decidido = false, esquivo = false }
				amenaza = nueva
				amenazas[objetivo] = nueva
				-- La IA decide ya si lo va a esquivar.
				if objetivo.jugador == nil then
					local chances = (B.EsquivaIA :: any)[objetivo.dificultad or "Normal"] or B.EsquivaIA.Normal
					nueva.decidido = true
					nueva.esquivo = aleatorio() < chances
				end
				AvisoEfecto:FireAllClients("BatazoAviso", suMulita, nueva.golpe)
			end
		else
			-- Pegado detrás de su objetivo mientras golpea.
			pos = destino
			local ahora = Reloj.ahora()
			local sonados = math.clamp(math.floor((ahora - (amenaza.golpe - 2 * B.EntreGolpes)) / B.EntreGolpes) + 1, 1, 3)
			if sonados > golpesSonados then
				golpesSonados = sonados
				if sonados < 3 then
					AvisoEfecto:FireAllClients("BatazoToc", suMulita)
				end
			end
			if ahora >= amenaza.golpe + B.DespuesEsquivar then
				local esquivo = amenaza.esquivo
				amenazas[objetivo] = nil
				if esquivo then
					cartelEn(suMulita, B.TextoEsquiva, Color3.fromRGB(120, 230, 255), B.DuracionCartel)
					AvisoEfecto:FireAllClients("BatazoEsquivado", suMulita)
				elseif mandarAVolar(objetivo, B) then
					cartelEn(suMulita, B.TextoGolpe, B.ColorMadera, B.DuracionCartel)
				end
				terminar()
				return
			end
		end
		local mirar = Vector3.new(suMulita.Position.X, pos.Y, suMulita.Position.Z)
		if (mirar - pos).Magnitude > 0.1 then
			muneco:PivotTo(CFrame.lookAt(pos, mirar))
		else
			muneco:PivotTo(CFrame.new(pos))
		end
	end)
end

-- Un toque del botón del poder de alguien a quien el batazo está por pegarle:
-- cuenta como intento de esquivar (solo el primero, para que no sirva apretar
-- muchas veces). Devuelve si el toque era para esto.
local function intentarEsquivar(piloto: Piloto, hora: any): boolean
	local amenaza = amenazas[piloto]
	local jugador = piloto.jugador
	if amenaza == nil or jugador == nil then
		return false
	end
	if amenaza.decidido then
		return true
	end
	local B = ConfiguracionPoderes.Batazo
	local bien, ping = pcall(function()
		return jugador:GetNetworkPing()
	end)
	local margen = math.clamp(if bien then ping else B.MargenLagMaximo, B.MargenLagMinimo, B.MargenLagMaximo)
	amenaza.decidido = true
	amenaza.esquivo = ReglasPoderes.esquivaBatazo(hora, Reloj.ahora(), amenaza.golpe, B.AntesEsquivar, B.DespuesEsquivar, margen)
	return true
end

-- ── Varilla de aluminio ──
type Trampa = { pieza: Part, dueno: string, ax: number, az: number, bx: number, bz: number, armadaDesde: number }
local trampas: { Trampa } = {}
-- Cuándo soltó cada uno su última carga (las cargas van en sus casillas).
local ultimaCargaDe: { [Piloto]: number? } = {}

local function quitarTrampa(indice: number)
	local trampa = table.remove(trampas, indice)
	if trampa ~= nil then
		-- Se esconde ya y se borra después (el aviso del sonido la necesita).
		trampa.pieza.Transparency = 1
		task.delay(1, function()
			trampa.pieza:Destroy()
		end)
	end
end

local function varilla(piloto: Piloto, mulita: BasePart)
	local V = ConfiguracionPoderes.Varilla
	local mirada = mulita.CFrame.LookVector
	local direccion = Vector3.new(mirada.X, 0, mirada.Z)
	direccion = if direccion.Magnitude > 0.01 then direccion.Unit else Vector3.zAxis
	local derecha = direccion:Cross(Vector3.yAxis)
	local centro = mulita.Position - direccion * V.Atras
	actualizarRayoProyectil()
	local abajo = Workspace:Raycast(centro + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), rayoProyectil)
	local pisoY = if abajo ~= nil then abajo.Position.Y else mulita.Position.Y - mulita.Size.Y / 2
	centro = Vector3.new(centro.X, pisoY + V.Grosor / 2, centro.Z)
	-- Un cilindro es largo en su eje X: lo ponemos atravesado en el camino.
	local pieza = piezaAdorno("Varilla", V.Color, Enum.PartType.Cylinder, 1)
	pieza.Material = Enum.Material.Metal
	pieza.Reflectance = 0.3
	pieza.Anchored = true
	pieza.Size = Vector3.new(V.Largo, V.Grosor, V.Grosor)
	pieza.CFrame = CFrame.fromMatrix(centro, derecha, Vector3.yAxis)
	pieza.Parent = carpetaEfectos
	local a, b = centro - derecha * V.Largo / 2, centro + derecha * V.Largo / 2
	table.insert(trampas, { pieza = pieza, dueno = piloto.id, ax = a.X, az = a.Z, bx = b.X, bz = b.Z, armadaDesde = Reloj.ahora() + V.Armado })
	-- Límite por jugador y en total: se van las más viejas.
	local duenos: { string } = {}
	for _, trampa in trampas do
		table.insert(duenos, trampa.dueno)
	end
	local sobrantes = ReglasPoderes.varillasSobrantes(duenos, V.MaximasPorJugador, V.Maximas)
	for k = #sobrantes, 1, -1 do
		quitarTrampa(sobrantes[k])
	end
end

-- Cada cuadro: ¿alguien chocó una varilla? (También su dueño.)
local function revisarTrampas()
	if #trampas == 0 or not enCarrera() then
		return
	end
	local V = ConfiguracionPoderes.Varilla
	local ahora = Reloj.ahora()
	local lista = ordenEnCarrera()
	for indice = #trampas, 1, -1 do
		local trampa = trampas[indice]
		if ahora < trampa.armadaDesde then
			continue
		end
		for _, corredor in lista do
			local suMulita = mulitaGolpeable(corredor.piloto)
			if suMulita == nil then
				continue
			end
			local p = suMulita.Position
			local distancia = ReglasPoderes.distanciaASegmento(p.X, p.Z, trampa.ax, trampa.az, trampa.bx, trampa.bz)
			local altura = (p.Y - suMulita.Size.Y / 2) - trampa.pieza.Position.Y
			if ReglasPoderes.chocaVarilla(distancia, altura, V.RadioChoque, V.AlturaSalto) then
				AvisoEfecto:FireAllClients("Varilla", trampa.pieza)
				mandarAVolar(corredor.piloto, V)
				quitarTrampa(indice)
				break
			end
		end
	end
end

-- ── Martillo del Trueno ──
local function martillo(piloto: Piloto, mulita: BasePart, fin: () -> ())
	local M = ConfiguracionPoderes.Martillo
	-- El aviso: un círculo en el piso alrededor de la mulita, que la sigue.
	local circulo = piezaAdorno("AvisoMartillo", M.Color, Enum.PartType.Cylinder, 1)
	circulo.Anchored = true
	circulo.Transparency = 0.6
	circulo.Size = Vector3.new(0.3, M.Radio * 2, M.Radio * 2)
	circulo.Parent = carpetaEfectos
	-- El martillo: mango y cabeza, levantados sobre la mulita.
	local mango = piezaAdorno("Mango", M.ColorMango, Enum.PartType.Block, 1)
	mango.Material = Enum.Material.Wood
	mango.Anchored = true
	mango.Size = Vector3.new(0.8, 7, 0.8)
	mango.Parent = carpetaEfectos
	local cabeza = piezaAdorno("Cabeza", M.ColorCabeza, Enum.PartType.Block, 1)
	cabeza.Material = Enum.Material.Metal
	cabeza.Anchored = true
	cabeza.Size = Vector3.new(4.5, 2.6, 2.6)
	cabeza.Parent = carpetaEfectos
	AvisoEfecto:FireAllClients("MartilloAviso", mulita)

	local inicio = os.clock()
	local conexion: RBXScriptConnection
	local function ubicar(caida: number)
		local base = mulita.Position
		local pisoY = base.Y - mulita.Size.Y / 2
		circulo.CFrame = CFrame.new(base.X, pisoY + 0.2, base.Z) * CFrame.Angles(0, 0, math.rad(90))
		-- caida: 0 = levantado bien arriba, 1 = en el piso adelante (gira
		-- hacia adelante desde un eje sobre la mulita).
		local orientacion = CFrame.lookAt(base, base + Vector3.new(mulita.CFrame.LookVector.X, 0, mulita.CFrame.LookVector.Z)).Rotation
		local soporte = CFrame.new(base + Vector3.new(0, 2, 0)) * orientacion * CFrame.Angles(math.rad(-100 * caida), 0, 0)
		mango.CFrame = soporte * CFrame.new(0, 4.5, 0)
		cabeza.CFrame = soporte * CFrame.new(0, 8.5, 0)
	end
	ubicar(0)
	conexion = RunService.Heartbeat:Connect(function()
		local t = os.clock() - inicio
		if mulita.Parent == nil or not enCarrera() then
			conexion:Disconnect()
			fin()
			circulo:Destroy()
			mango:Destroy()
			cabeza:Destroy()
			return
		end
		-- Sube despacio durante el aviso y cae de golpe al final.
		local caida = if t < M.Aviso then -0.15 * (t / M.Aviso) else math.min((t - M.Aviso) / 0.12, 1)
		ubicar(caida)
		if t >= M.Aviso + 0.12 then
			conexion:Disconnect()
			fin()
			AvisoEfecto:FireAllClients("Martillo", mulita)
			for _, corredor in ordenEnCarrera() do
				local otro = corredor.piloto
				local suMulita = if otro ~= piloto then mulitaGolpeable(otro) else nil
				if suMulita ~= nil then
					local d = suMulita.Position - mulita.Position
					if ReglasPoderes.dentroDelRadio(d.X, d.Z, M.Radio) then
						mandarAVolar(otro, M)
					end
				end
			end
			-- El círculo se abre como una onda y todo desaparece.
			TweenService:Create(circulo, TweenInfo.new(0.4), {
				Size = Vector3.new(0.3, M.Radio * 2.4, M.Radio * 2.4),
				Transparency = 1,
			}):Play()
			for _, parte in { mango, cabeza } do
				TweenService:Create(parte, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end
			task.delay(0.5, function()
				circulo:Destroy()
				mango:Destroy()
				cabeza:Destroy()
			end)
		end
	end)
end

-- ── Tapa de olla ──

-- Vuela como un platillo: dobla de a poco hacia su objetivo (GiroMaximo),
-- rebota en los muros (como una pelota de billar) y, al pegarle a un rival,
-- da un saltito y sigue hacia el rival más cercano que no tocó todavía.
-- Cada rebote suena y saca chispas. Termina tras Rebotes golpes, demasiados
-- rebotes en muros, sin nadie a quien seguir o al pasar su tiempo.
local function tapa(piloto: Piloto, mulita: BasePart, primero: Piloto, fin: () -> ())
	local T = ConfiguracionPoderes.Tapa
	local pieza = piezaAdorno("Tapa", T.Color, Enum.PartType.Cylinder, 1)
	pieza.Material = Enum.Material.Metal
	pieza.Reflectance = 0.25
	pieza.Anchored = true
	pieza.Size = Vector3.new(0.4, T.Tamano, T.Tamano)
	pieza.Parent = carpetaEfectos
	actualizarRayoProyectil()
	local mirada = mulita.CFrame.LookVector
	local direccion = Vector3.new(mirada.X, 0, mirada.Z)
	direccion = if direccion.Magnitude > 0.01 then direccion.Unit else Vector3.new(0, 0, -1)
	local pos = mulita.Position + direccion * 3
	local pisoY = mulita.Position.Y - mulita.Size.Y / 2
	local objetivo: Piloto? = primero
	local tocados: { [Piloto]: boolean } = { [piloto] = true }
	local golpes, rebotesMuro = 0, 0
	local saltoDesde = -math.huge
	local sinObjetivoDesde: number? = nil
	local giro = 0
	local inicio = os.clock()
	local conexion: RBXScriptConnection
	local function terminar()
		conexion:Disconnect()
		fin()
		TweenService:Create(pieza, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		task.delay(0.6, function()
			pieza:Destroy()
		end)
	end
	local function rebote(donde: Vector3)
		-- El sonido y las chispas los pone cada pantalla (SonidosCarrera y
		-- EfectosPoderes): un :Emit() hecho en el servidor no llega a nadie.
		AvisoEfecto:FireAllClients("TapaRebote", false, donde)
		saltoDesde = os.clock()
	end
	-- El rival más cercano que todavía no tocó, al alcance del rebote.
	local function siguiente(): Piloto?
		local candidatos: { Piloto } = {}
		local puntos: { { x: number, z: number } } = {}
		for _, corredor in ordenEnCarrera() do
			local otro = corredor.piloto
			local suMulita = if not tocados[otro] then mulitaGolpeable(otro) else nil
			if suMulita ~= nil then
				table.insert(candidatos, otro)
				table.insert(puntos, { x = suMulita.Position.X, z = suMulita.Position.Z })
			end
		end
		-- Cono -1 = en cualquier dirección.
		local indice = ReglasPoderes.masCercanoAdelante(pos.X, pos.Z, direccion.X, direccion.Z, puntos, T.AlcanceRebote, -1)
		return if indice ~= nil then candidatos[indice] else nil
	end
	conexion = RunService.Heartbeat:Connect(function(dt: number)
		if not enCarrera() or os.clock() - inicio > T.Vida then
			terminar()
			return
		end
		local actual = objetivo
		local suMulita = if actual ~= nil then mulitaGolpeable(actual) else nil
		if actual ~= nil and suMulita == nil then
			-- Su objetivo desapareció (reapareciendo): busca otro.
			objetivo = siguiente()
			actual = objetivo
			suMulita = if actual ~= nil then mulitaGolpeable(actual) else nil
		end
		if suMulita ~= nil then
			sinObjetivoDesde = nil
			local hacia = Vector3.new(suMulita.Position.X - pos.X, 0, suMulita.Position.Z - pos.Z)
			if hacia.Magnitude > 0.01 then
				local nx, nz = ReglasPoderes.girarHacia(direccion.X, direccion.Z, hacia.Unit.X, hacia.Unit.Z, T.GiroMaximo, dt)
				direccion = Vector3.new(nx, 0, nz)
			end
		else
			sinObjetivoDesde = sinObjetivoDesde or os.clock()
			if os.clock() - (sinObjetivoDesde :: number) > 1.2 then
				terminar()
				return
			end
		end
		-- ¿Un muro adelante? Rebota.
		local avance = T.Velocidad * dt
		local alturaVuelo = pisoY + 1.5
		local frente = Workspace:Raycast(Vector3.new(pos.X, alturaVuelo, pos.Z), direccion * (avance + T.Tamano / 2), rayoProyectil)
		if frente ~= nil and frente.Normal.Y < 0.6 then
			local rx, rz = ReglasPoderes.reflejar(direccion.X, direccion.Z, frente.Normal.X, frente.Normal.Z)
			direccion = Vector3.new(rx, 0, rz)
			rebotesMuro += 1
			rebote(frente.Position)
			if rebotesMuro > T.RebotesMuro then
				terminar()
				return
			end
		else
			pos += direccion * avance
		end
		local abajo = Workspace:Raycast(Vector3.new(pos.X, pisoY + 10, pos.Z), Vector3.new(0, -30, 0), rayoProyectil)
		if abajo ~= nil then
			pisoY = abajo.Position.Y
		end
		-- El saltito después de cada rebote (medio seno: sube y baja).
		local fase = math.clamp((os.clock() - saltoDesde) / T.DuracionSalto, 0, 1)
		local salto = math.sin(fase * math.pi) * T.AlturaSalto
		pos = Vector3.new(pos.X, pisoY + 1.5 + salto, pos.Z)
		giro += dt * 25
		-- Acostada (un cilindro es largo en X: girado queda como un plato) y
		-- girando sobre sí misma; inclinada durante el salto.
		pieza.CFrame = CFrame.new(pos) * CFrame.Angles(0, giro, math.rad(90 - 25 * math.sin(fase * math.pi)))
		-- ¿Le pegó a su objetivo?
		if actual ~= nil and suMulita ~= nil then
			local d = suMulita.Position - pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= T.RadioGolpe and math.abs(d.Y) < 6 then
				AvisoEfecto:FireAllClients("Tapa", suMulita)
				mandarAVolar(actual, T)
				tocados[actual] = true
				golpes += 1
				rebote(pos)
				if golpes >= T.Rebotes then
					terminar()
					return
				end
				objetivo = siguiente()
			end
		end
	end)
end

-- ── Caldero ──
-- El servidor solo marca que lo tienes; cada pantalla lo dibuja
-- (EfectosPoderes). Lo rompe el primer golpe (ServicioMulitas.bloqueaGolpe).
local function caldero(mulita: BasePart)
	mulita:SetAttribute("Caldero", true)
end

-- ── Usar ─────────────────────────────────────────────────────────────────────

local function casillas(piloto: Piloto): ReglasPoderes.Casillas
	return casillasDe[piloto] or ReglasPoderes.casillasVacias()
end

-- Publica las dos casillas en la mulita (también la recién creada).
local function publicarCasillas(piloto: Piloto, mulita: BasePart?)
	if mulita == nil then
		return
	end
	local c = casillas(piloto)
	mulita:SetAttribute("Poder", c.activo)
	mulita:SetAttribute("Cargas", c.cargas)
	mulita:SetAttribute("PoderReserva", c.reserva)
	mulita:SetAttribute("CargasReserva", c.cargasReserva)
end

local function ponerCasillas(piloto: Piloto, mulita: BasePart?, c: ReglasPoderes.Casillas)
	casillasDe[piloto] = c
	publicarCasillas(piloto, mulita)
end

-- Las cargas con que llega un poder (solo la varilla trae).
local function cargasIniciales(poder: string): number?
	return if poder == "Varilla" then ConfiguracionPoderes.Varilla.Cargas else nil
end

-- Le da un poder a un piloto, si tiene lugar (al activo o a la reserva).
local function darPoder(piloto: Piloto, mulita: BasePart?, poder: string): boolean
	local nuevas, dio = ReglasPoderes.recibir(casillas(piloto), poder, cargasIniciales(poder))
	if dio then
		ponerCasillas(piloto, mulita, nuevas)
	end
	return dio
end

-- Usa el poder activo del piloto, si puede. Lo llama el remoto (jugadores) y
-- ControladorIA (IA). Devuelve si lo usó: false = queda guardado (la IA,
-- entonces, prueba con el otro).
function ControlPoderes.usar(piloto: Piloto): boolean
	local poder = casillas(piloto).activo
	if poder == nil or not enCarrera() then
		return false
	end
	local mulita = mulitaGolpeable(piloto)
	if mulita == nil then
		return false
	end
	local lista, posicionDe = ordenEnCarrera()
	local posicion = posicionDe[piloto]
	if posicion == nil then
		-- Ya terminó (o no corre): no puede usar poderes.
		return false
	end
	-- MaxSpeed no va a la vez que un duelo: queda guardado.
	if poder == "MaxSpeed" and (ControlDuelo.enCurso() or mulita:GetAttribute("EnDuelo") == true) then
		return false
	end
	-- El batazo necesita a alguien adelante y al alcance; si no, queda guardado.
	local objetivoBatazo: Piloto? = nil
	if poder == "Batazo" then
		local indice = ReglasPoderes.objetivoBatazo(posicion)
		local candidato = if indice ~= nil then lista[indice].piloto else nil
		local suMulita = if candidato ~= nil then mulitaGolpeable(candidato) else nil
		if candidato == nil or suMulita == nil or (suMulita.Position - mulita.Position).Magnitude > ConfiguracionPoderes.Batazo.Alcance then
			return false
		end
		objetivoBatazo = candidato
	end
	-- La tapa de olla: a quiénes toca (si no hay nadie al alcance, queda
	-- guardada).
	local objetivosTapa: { Piloto } = {}
	if poder == "Tapa" then
		local T = ConfiguracionPoderes.Tapa
		local puntos: { { x: number, z: number } } = {}
		for _, corredor in lista do
			local m = ServicioMulitas.obtener(corredor.piloto)
			-- Una mulita que no está (reapareciendo) queda lejísimos: nadie la elige.
			local p = if m ~= nil then m.Position else Vector3.new(1e9, 0, 1e9)
			table.insert(puntos, { x = p.X, z = p.Z })
		end
		for _, indice in ReglasPoderes.objetivosTapa(puntos, posicion, T.Rebotes, T.Alcance, T.AlcanceRebote) do
			table.insert(objetivosTapa, lista[indice].piloto)
		end
		if #objetivosTapa == 0 then
			return false
		end
	end
	-- Equilibrio: los ataques grandes tienen un máximo a la vez.
	local fin: (() -> ())? = nil
	if poder == "Penon" or poder == "Batazo" or poder == "Martillo" or poder == "Tapa" then
		fin = empezarAtaque()
		if fin == nil then
			return false
		end
	end
	-- La varilla suelta una carga por toque; el poder se acaba con la última.
	local primeraVez = true
	if poder == "Varilla" then
		local V = ConfiguracionPoderes.Varilla
		local ahora = Reloj.ahora()
		local ultima = ultimaCargaDe[piloto]
		if ultima ~= nil and ahora - ultima < V.EntreCargas then
			return false
		end
		ultimaCargaDe[piloto] = ahora
		local c = casillas(piloto)
		primeraVez = (c.cargas or 1) >= V.Cargas
		ponerCasillas(piloto, mulita, ReglasPoderes.gastarCarga(c))
	else
		ponerCasillas(piloto, mulita, ReglasPoderes.gastar(casillas(piloto)))
	end
	AvisoEfecto:FireAllClients("Poder", mulita, poder)
	-- Misiones diarias ("usa 5 poderes"): la varilla cuenta una vez, no por carga.
	if primeraVez then
		EventosProgreso.avisar(piloto.jugador, "Poderes")
	end
	RegistroVelocidad.anotar(piloto, "usó " .. poder)

	if poder == "Rebuzno" then
		rebuzno(piloto, mulita, lista)
	elseif poder == "Penon" and fin ~= nil then
		penon(piloto, mulita, lista, fin)
	elseif poder == "Pulgas" then
		pulgas(lista, posicion)
	elseif poder == "Globo" then
		globo(piloto, mulita)
	elseif poder == "Bostezo" then
		bostezo(piloto, mulita, lista)
	elseif poder == "Gorra" then
		gorra(mulita)
	elseif poder == "Batazo" and fin ~= nil and objetivoBatazo ~= nil then
		batazo(piloto, mulita, objetivoBatazo, fin)
	elseif poder == "MaxSpeed" then
		-- Turbo ya, al apretar (la lata que se ve es solo adorno). MaxSpeedHasta
		-- les dice a todos que dibujen las líneas y el cono de viento.
		local M = ConfiguracionPoderes.MaxSpeed
		ControlGalope.darTurbo(piloto, M.Duracion, M.Extra)
		mulita:SetAttribute("MaxSpeedHasta", Reloj.ahora() + M.Duracion)
	elseif poder == "Varilla" then
		varilla(piloto, mulita)
	elseif poder == "Martillo" and fin ~= nil then
		martillo(piloto, mulita, fin)
	elseif poder == "Tapa" and fin ~= nil and objetivosTapa[1] ~= nil then
		tapa(piloto, mulita, objetivosTapa[1], fin)
	elseif poder == "Caldero" then
		caldero(mulita)
	end
return true
end

-- El poder activo (nil = ninguno) y el de reserva.
function ControlPoderes.poderDe(piloto: Piloto): string?
	return casillas(piloto).activo
end

function ControlPoderes.reservaDe(piloto: Piloto): string?
	return casillas(piloto).reserva
end

-- Cuántas cargas le quedan al activo (solo la varilla tiene; nil = ninguna).
function ControlPoderes.cargasDe(piloto: Piloto): number?
	return casillas(piloto).cargas
end

-- Q: intercambia el activo y la reserva. El servidor decide: con una sola
-- casilla llena, o fuera de carrera, no pasa nada.
function ControlPoderes.cambiar(piloto: Piloto): boolean
	if not enCarrera() then
		return false
	end
	local nuevas, cambio = ReglasPoderes.intercambiar(casillas(piloto))
	if cambio then
		ponerCasillas(piloto, ServicioMulitas.obtener(piloto), nuevas)
	end
	return cambio
end

-- ── Cajas ────────────────────────────────────────────────────────────────────

local function mostrarCaja(caja: Caja, visible: boolean)
	caja.pieza.Transparency = if visible then Cajas.Transparencia else 1
end

local function revisarCajas()
	if not enCarrera() then
		return
	end
	local ahora = Reloj.ahora()
	for _, caja in cajas do
		if caja.disponibleDesde > 0 and ahora >= caja.disponibleDesde then
			caja.disponibleDesde = 0
			mostrarCaja(caja, true)
		end
	end

	local lista, posicionDe = ordenEnCarrera()
	for _, corredor in lista do
		local piloto = corredor.piloto
		local mulita = mulitaGolpeable(piloto)
		if mulita == nil then
			continue
		end
		for _, caja in cajas do
			if caja.disponibleDesde == 0 and (mulita.Position - caja.pieza.Position).Magnitude <= Cajas.RadioRecoger then
				-- La caja se rompe siempre; el poder toca solo si te queda una
				-- casilla libre. Nunca repite el que ya llevas, y si ese es
				-- fuerte, los fuertes pesan menos (ReglasPoderes.pesosAjustados).
				caja.disponibleDesde = ahora + Cajas.TiempoReaparicion
				mostrarCaja(caja, false)
				local c = casillas(piloto)
				if ReglasPoderes.hayLugar(c) then
					local poder = ReglasPoderes.elegir(
						posicionDe[piloto],
						#lista,
						ConfiguracionPoderes.Lista,
						ConfiguracionPoderes.Pesos,
						aleatorio,
						ReglasPoderes.llevado(c),
						ConfiguracionPoderes.Fuertes,
						ConfiguracionPoderes.Equilibrio.FactorFuertesConUno
					)
					darPoder(piloto, mulita, poder)
				end
			end
		end
	end
end

-- Al cambiar de fase: fuera de la carrera nadie tiene poderes y todas las cajas
-- vuelven a estar disponibles.
local function alCambiarFase()
	if enCarrera() then
		return
	end
	-- A todos (no solo a los que tienen poder): también se borran los efectos.
	for _, piloto in Pilotos.lista() do
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita ~= nil then
			mulita:SetAttribute("Poder", nil)
			mulita:SetAttribute("Cargas", nil)
			mulita:SetAttribute("PoderReserva", nil)
			mulita:SetAttribute("CargasReserva", nil)
			mulita:SetAttribute("SuenoHasta", nil)
			mulita:SetAttribute("MaxSpeedHasta", nil)
			mulita:SetAttribute("ProtegidaHasta", nil)
			mulita:SetAttribute("ProteccionGolpeHasta", nil)
			mulita:SetAttribute("Caldero", nil)
		end
	end
	table.clear(casillasDe)
	table.clear(ultimaCargaDe)
	table.clear(amenazas)
	-- Las varillas que quedaron en la pista se van.
	for indice = #trampas, 1, -1 do
		quitarTrampa(indice)
	end
	for _, caja in cajas do
		caja.disponibleDesde = 0
		mostrarCaja(caja, true)
	end
end

-- Solo en Studio, para probar: poner el atributo PruebaPoder de EstadoPartida
-- con el nombre de un poder se lo da a todos los jugadores que corren; con
-- dos separados por coma ("Batazo,Varilla"), el activo y la reserva; con
-- "IA:" adelante ("IA:Batazo"), a todas las IA (que lo usan solas). En el
-- juego publicado no hace nada.
local function alPedirPrueba()
	local pedido = EstadoPartida:GetAttribute("PruebaPoder")
	if typeof(pedido) ~= "string" then
		return
	end
	EstadoPartida:SetAttribute("PruebaPoder", nil)
	local paraIA = string.sub(pedido, 1, 3) == "IA:"
	local texto = if paraIA then string.sub(pedido, 4) else pedido
	local poderes = string.split(texto, ",")
	for _, poder in poderes do
		if (ConfiguracionPoderes :: any)[poder] == nil then
			return
		end
	end
	if not enCarrera() or #poderes == 0 or #poderes > 2 then
		return
	end
	for _, piloto in Pilotos.lista() do
		local mulita = mulitaGolpeable(piloto)
		if (piloto.jugador == nil) == paraIA and mulita ~= nil then
			local c = ReglasPoderes.casillasVacias()
			for _, poder in poderes do
				c = ReglasPoderes.recibir(c, poder, cargasIniciales(poder))
			end
			ponerCasillas(piloto, mulita, c)
		end
	end
end

-- Arranca. Se llama una sola vez, desde Principal.
function ControlPoderes.iniciar(mundo: ConstruirPista.Mundo)
	if not ConfiguracionPoderes.Activados then
		return
	end
	local carpetaCajas = Instance.new("Folder")
	carpetaCajas.Name = "CajasPoder"
	carpetaCajas.Parent = Workspace
	carpetaEfectos = Instance.new("Folder")
	carpetaEfectos.Name = "EfectosPoder"
	carpetaEfectos.Parent = Workspace

	-- Las cajas de las tres pistas existen siempre; solo se recogen las de la
	-- pista donde se corre (ahí están las mulitas).
	for _, datos in mundo.pistas do
		for _, posicion in datos.cajas do
			local pieza = piezaAdorno("Caja", Cajas.Color, Enum.PartType.Block, Cajas.Tamano)
			pieza.Material = Enum.Material.Glass
			pieza.Anchored = true
			pieza.Transparency = Cajas.Transparencia
			pieza.Position = posicion
			pieza.Parent = carpetaCajas
			table.insert(cajas, { pieza = pieza, disponibleDesde = 0 })
		end
	end

	RunService.Heartbeat:Connect(revisarCajas)
	RunService.Heartbeat:Connect(revisarTrampas)
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
	if RunService:IsStudio() then
		EstadoPartida:GetAttributeChangedSignal("PruebaPoder"):Connect(alPedirPrueba)
	end
	-- Si la mulita se vuelve a crear en plena carrera, sus poderes siguen.
	ServicioMulitas.alCrearMulita(function(piloto: Piloto, mulita: BasePart)
		if casillasDe[piloto] ~= nil then
			publicarCasillas(piloto, mulita)
		end
	end)
	Pilotos.alQuitar(function(piloto: Piloto)
		casillasDe[piloto] = nil
		ultimaCargaDe[piloto] = nil
		amenazas[piloto] = nil
	end)
	-- El mismo botón sirve para esquivar el batazo (mientras te persigue,
	-- con la hora en que dice que apretó) y para usar el poder activo.
	LimiteMensajes.conectar(UsarPoder, function(jugador: Player, hora: any)
		local piloto = Pilotos.deJugador(jugador)
		if piloto == nil then
			return
		end
		if intentarEsquivar(piloto, hora) then
			return
		else
			ControlPoderes.usar(piloto)
		end
	end)
	LimiteMensajes.conectar(CambiarPoder, function(jugador: Player)
		local piloto = Pilotos.deJugador(jugador)
		if piloto ~= nil then
			ControlPoderes.cambiar(piloto)
		end
	end)
end

return ControlPoderes
