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
--     (peñón, batazo, Johnatan, tapa); si ya están, el poder queda guardado.
-- El activo se publica en los atributos "Poder" y "Cargas" de su mulita
-- (otros scripts los leen), y la reserva en "PoderReserva" y
-- "CargasReserva", para su pantalla.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local NombresPoderes = require(ReplicatedStorage.Compartido.NombresPoderes)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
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
-- Carpeta para los efectos que se ven (ondas, peñones, bates, varillas, globos).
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

-- Los ataques que el Vacío puede borrar (peñones, bates y tapas en vuelo):
-- dónde están ahora y cómo terminarlos. Al terminar de cualquier forma, cada
-- uno se saca de la lista; al borrarlo, su "borrar" llama a su propio fin()
-- y así no queda ocupando uno de los cupos de ataques grandes.
type Borrable = { donde: () -> Vector3?, borrar: () -> () }
local borrables: { [Borrable]: boolean } = {}
local function anotarBorrable(donde: () -> Vector3?, borrar: () -> ()): () -> ()
	local b: Borrable = { donde = donde, borrar = borrar }
	borrables[b] = true
	return function()
		borrables[b] = nil
	end
end

-- Un golpe que manda a volar (peñón, batazo, varilla, rayo de Johnatan, tapa).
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
	local sacarDeLista: () -> () = function() end
	local function romper(conPedazos: boolean)
		if not conexion.Connected then
			return
		end
		conexion:Disconnect()
		sacarDeLista()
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
	sacarDeLista = anotarBorrable(function()
		return pieza.Position
	end, function()
		romper(true)
	end)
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

-- ── El bate volador ──
-- 12 piezas ancladas, sin choque; el servidor lo mueve con PivotTo. Se
-- arma a lo largo de X: la perilla en -2,5 y la punta del barril en +2,5.
-- La cara (ojos y cejas) es una SurfaceGui sobre una tablita encima del
-- barril: dibujarla con piezas pasaría de 14.
type Bate = { modelo: Model, ojos: { Frame } }

local function crearBate(B: typeof(ConfiguracionPoderes.Batazo)): Bate
	local modelo = Instance.new("Model")
	modelo.Name = "Bate"
	-- Un cilindro de Roblox va a lo largo de X: justo como el bate.
	local function cilindro(nombre: string, diametro: number, largo: number, centroX: number, color: Color3, material: Enum.Material): Part
		local p = piezaAdorno(nombre, color, Enum.PartType.Cylinder, 1)
		p.Size = Vector3.new(largo, diametro, diametro)
		p.Material = material
		p.Anchored = true
		p.CFrame = CFrame.new(centroX, 0, 0)
		p.Parent = modelo
		return p
	end
	local madera, liso = Enum.Material.Wood, Enum.Material.SmoothPlastic
	local x = -2.5
	-- 1. Perilla.
	cilindro("Perilla", B.Perilla.Diametro, B.Perilla.Largo, x + B.Perilla.Largo / 2, B.ColorMadera, madera)
	x += B.Perilla.Largo
	-- 2. Mango con cinta negra y 3-4. dos anillos blancos.
	cilindro("Mango", B.Mango.Diametro, B.Mango.Largo, x + B.Mango.Largo / 2, B.ColorCinta, liso)
	cilindro("Anillo", B.Mango.Diametro + 0.03, 0.09, x + B.Mango.Largo * 0.2, B.ColorAnillos, liso)
	cilindro("Anillo", B.Mango.Diametro + 0.03, 0.09, x + B.Mango.Largo * 0.8, B.ColorAnillos, liso)
	x += B.Mango.Largo
	-- 5-7. El cuello, que engorda.
	for i, diametro in B.Cuello do
		cilindro("Cuello" .. i, diametro, B.LargoCuello, x + B.LargoCuello / 2, B.ColorMadera, madera)
		x += B.LargoCuello
	end
	-- 8. El barril y 9. su punta redonda (una bola del mismo diámetro).
	local radio = B.Barril.Diametro / 2
	local largoCilindro = B.Barril.Largo - radio
	local barril = cilindro("Barril", B.Barril.Diametro, largoCilindro, x + largoCilindro / 2, B.ColorMadera, madera)
	local punta = piezaAdorno("Punta", B.ColorMadera, Enum.PartType.Ball, B.Barril.Diametro)
	punta.Material = madera
	punta.Anchored = true
	punta.CFrame = CFrame.new(x + largoCilindro, 0, 0)
	punta.Parent = modelo
	-- 10-11. Dos bandas rojas al principio del barril.
	cilindro("Banda", B.Barril.Diametro + 0.03, 0.12, x + 0.2, B.ColorBandas, liso)
	cilindro("Banda", B.Barril.Diametro + 0.03, 0.12, x + 0.42, B.ColorBandas, liso)
	-- 12. La tablita de la cara, encima del barril (invisible).
	local cara = piezaAdorno("Cara", B.ColorMadera, Enum.PartType.Block, 1)
	cara.Size = Vector3.new(1, 0.02, 1.1)
	cara.Transparency = 1
	cara.Anchored = true
	cara.CFrame = CFrame.new(x + largoCilindro * 0.55, radio + 0.01, 0)
	cara.Parent = modelo
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(80, 100)
	gui.LightInfluence = 0
	gui.Parent = cara
	local ojos: { Frame } = {}
	for _, lado in { -1, 1 } do
		local ojo = Instance.new("Frame")
		ojo.AnchorPoint = Vector2.new(0.5, 0.5)
		ojo.Position = UDim2.fromScale(0.45, 0.5 + lado * 0.24)
		-- Entornado (enojado) hasta justo antes de pegar.
		ojo.Size = UDim2.fromScale(0.22, 0.4)
		ojo.BackgroundColor3 = Color3.new(1, 1, 1)
		ojo.BorderSizePixel = 0
		local redondo = Instance.new("UICorner")
		redondo.CornerRadius = UDim.new(0.5, 0)
		redondo.Parent = ojo
		local pupila = Instance.new("Frame")
		pupila.AnchorPoint = Vector2.new(0.5, 0.5)
		pupila.Position = UDim2.fromScale(0.6, 0.5)
		pupila.Size = UDim2.fromScale(0.45, 0.45)
		pupila.SizeConstraint = Enum.SizeConstraint.RelativeXX
		pupila.BackgroundColor3 = Color3.new(0, 0, 0)
		pupila.BorderSizePixel = 0
		local redonda = Instance.new("UICorner")
		redonda.CornerRadius = UDim.new(0.5, 0)
		redonda.Parent = pupila
		pupila.Parent = ojo
		ojo.Parent = gui
		table.insert(ojos, ojo)
		-- La ceja negra, inclinada hacia el medio: cara de enojado.
		local ceja = Instance.new("Frame")
		ceja.AnchorPoint = Vector2.new(0.5, 0.5)
		ceja.Position = UDim2.fromScale(0.72, 0.5 + lado * 0.24)
		ceja.Size = UDim2.fromScale(0.1, 0.44)
		ceja.Rotation = -lado * 25
		ceja.BackgroundColor3 = Color3.new(0, 0, 0)
		ceja.BorderSizePixel = 0
		ceja.Parent = gui
	end
	-- La estela corta y finita, solo en la punta (entre el cuello y la punta
	-- quedaba como una sábana al girar).
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(radio * 0.6, 0, 0)
	a0.Parent = punta
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-radio * 0.2, 0, 0)
	a1.Parent = punta
	local estela = Instance.new("Trail")
	estela.Attachment0 = a0
	estela.Attachment1 = a1
	estela.Lifetime = B.DuracionEstela
	estela.Color = ColorSequence.new(Color3.fromRGB(255, 240, 210))
	estela.Transparency = NumberSequence.new(0.55, 1)
	estela.Parent = barril
	modelo.WorldPivot = CFrame.new()
	return { modelo = modelo, ojos = ojos }
end

-- Abre los ojos (justo antes de pegar).
local function abrirOjos(bate: Bate)
	for _, ojo in bate.ojos do
		ojo.Size = UDim2.fromScale(0.4, 0.4)
	end
end

-- De dónde sale: la mano derecha del conductor (o arriba de la mula).
local function manoDe(mulita: BasePart): Vector3
	local conductor = mulita:FindFirstChild("Conductor")
	local mano = conductor and conductor:FindFirstChild("RightHand", true)
	if mano ~= nil and mano:IsA("BasePart") then
		return mano.Position
	end
	return mulita.Position + Vector3.new(0, 3, 0)
end

local function batazo(piloto: Piloto, mulita: BasePart, objetivo: Piloto, fin: () -> ())
	local B = ConfiguracionPoderes.Batazo
	local bate = crearBate(B)
	local modelo = bate.modelo
	local pos = manoDe(mulita)
	modelo:PivotTo(CFrame.new(pos))
	modelo.Parent = carpetaEfectos
	local inicio = os.clock()
	local amenaza: Amenaza? = nil
	local angulo0 = 0
	local pasesSonados = 0
	local ojosAbiertos = false
	-- Esquivado: hacia dónde pasa de largo y desde cuándo.
	local deLargo: Vector3? = nil
	local deLargoDesde = 0
	local conexion: RBXScriptConnection
	local function desaparecer(espera: number)
		task.delay(espera, function()
			for _, parte in modelo:GetDescendants() do
				if parte:IsA("BasePart") and parte.Name ~= "Cara" then
					TweenService:Create(parte, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				end
			end
			task.delay(0.35, function()
				modelo:Destroy()
			end)
		end)
	end
	local sacarDeLista: () -> () = function() end
	local function terminar(espera: number)
		if not conexion.Connected then
			return
		end
		conexion:Disconnect()
		sacarDeLista()
		if amenazas[objetivo] == amenaza then
			amenazas[objetivo] = nil
		end
		fin()
		desaparecer(espera)
	end
	-- Se clava en el piso, de punta, y tiembla un rato.
	local function clavar(lugar: Vector3)
		local golpe = Workspace:Raycast(lugar + Vector3.new(0, 5, 0), Vector3.new(0, -40, 0), rayoProyectil)
		local suelo = if golpe ~= nil then golpe.Position.Y else lugar.Y - 2
		local base = CFrame.new(lugar.X, suelo + 1.2, lugar.Z) * CFrame.Angles(0, 0, math.rad(-80))
		local desde = os.clock()
		local temblor: RBXScriptConnection
		temblor = RunService.Heartbeat:Connect(function()
			local t = os.clock() - desde
			if t > B.DuracionClavado or modelo.Parent == nil then
				temblor:Disconnect()
				return
			end
			local f = 1 - t / B.DuracionClavado
			-- Tiembla de costado (sobre Y del bate acostado = de lado, ya parado),
			-- no sobre su eje largo: así casi no se notaba.
			modelo:PivotTo(base * CFrame.Angles(0, math.rad(math.sin(t * 45) * 8 * f), 0))
		end)
		desaparecer(B.DuracionClavado)
	end
	actualizarRayoProyectil()
	sacarDeLista = anotarBorrable(function()
		return if modelo.Parent ~= nil then modelo:GetPivot().Position else nil
	end, function()
		terminar(0)
	end)
	conexion = RunService.Heartbeat:Connect(function(dt: number)
		local suMulita = mulitaGolpeable(objetivo)
		local ahora = Reloj.ahora()
		local giro = CFrame.Angles(0, (os.clock() - inicio) * B.GiroPorSegundo * 2 * math.pi, 0)
		local haciaDeLargo = deLargo
		if haciaDeLargo ~= nil then
			-- Esquivado: sigue derecho y se clava.
			if os.clock() - deLargoDesde >= B.DuracionDeLargo then
				conexion:Disconnect()
				sacarDeLista()
				fin()
				clavar(pos)
				return
			end
			pos += haciaDeLargo * B.VelocidadDeLargo * dt
			modelo:PivotTo(CFrame.new(pos) * giro)
			return
		end
		if suMulita == nil or not enCarrera() then
			terminar(0)
			return
		end
		local centro = suMulita.Position + Vector3.new(0, B.AlturaVuelo, 0)
		local hacia = Vector3.new(centro.X - pos.X, 0, centro.Z - pos.Z)
		local distancia = hacia.Magnitude
		if amenaza == nil then
			if os.clock() - inicio > B.Vida then
				terminar(0)
				return
			end
			-- Persigue: vuela un poco más rápido que su objetivo, girando.
			local v = suMulita.AssemblyLinearVelocity
			local rapidez = math.max(Vector3.new(v.X, 0, v.Z).Magnitude + B.VentajaVelocidad, B.VelocidadMinima)
			if distancia > 0.01 then
				pos += hacia.Unit * math.min(rapidez * dt, distancia)
			end
			pos = Vector3.new(pos.X, pos.Y + (centro.Y - pos.Y) * math.min(dt * 8, 1), pos.Z)
			modelo:PivotTo(CFrame.new(pos) * giro)
			if distancia <= B.DistanciaAviso then
				-- Lo alcanzó: dos pasadas y el golpe, en los tres tiempos.
				local nueva: Amenaza = { golpe = ahora + 2 * B.EntreGolpes, decidido = false, esquivo = false }
				amenaza = nueva
				amenazas[objetivo] = nueva
				angulo0 = math.atan2(pos.Z - centro.Z, pos.X - centro.X)
				-- La IA decide ya si lo va a esquivar.
				if objetivo.jugador == nil then
					local chances = (B.EsquivaIA :: any)[objetivo.dificultad or "Normal"] or B.EsquivaIA.Normal
					nueva.decidido = true
					nueva.esquivo = aleatorio() < chances
				end
				AvisoEfecto:FireAllClients("BatazoAviso", suMulita, nueva.golpe)
			end
			return
		end
		-- Alrededor del objetivo: una vuelta por tiempo.
		local desdeAviso = ahora - (amenaza.golpe - 2 * B.EntreGolpes)
		local pases = math.clamp(math.floor(desdeAviso / B.EntreGolpes) + 1, 1, 2)
		if pases > pasesSonados and desdeAviso < 2 * B.EntreGolpes then
			pasesSonados = pases
			cartelEn(suMulita, B.TextoPase, Color3.fromRGB(255, 240, 210), B.EntreGolpes * 0.8)
			AvisoEfecto:FireAllClients("BatazoToc", suMulita)
		end
		local antesDelGolpe = amenaza.golpe - ahora
		if antesDelGolpe > B.Retroceso then
			local angulo = angulo0 + desdeAviso / B.EntreGolpes * 2 * math.pi
			pos = centro + Vector3.new(math.cos(angulo), 0, math.sin(angulo)) * B.RadioOrbita
			modelo:PivotTo(CFrame.new(pos) * giro)
		else
			-- Se frena, abre los ojos y se echa para atrás; en el tercer
			-- tiempo baja de golpe sobre la mula.
			if not ojosAbiertos then
				ojosAbiertos = true
				abrirOjos(bate)
			end
			local mirar = Vector3.new(centro.X, pos.Y, centro.Z)
			local apunta = if (mirar - pos).Magnitude > 0.1 then CFrame.lookAt(pos, mirar) else CFrame.new(pos)
			-- El bate va a lo largo de X: girado 90° en Y apunta hacia adelante.
			local echado = math.clamp(antesDelGolpe / B.Retroceso, 0, 1)
			local inclinacion = if antesDelGolpe > 0 then 70 * echado + 20 else -30
			modelo:PivotTo(apunta * CFrame.Angles(math.rad(inclinacion), 0, 0) * CFrame.Angles(0, math.rad(90), 0))
		end
		if ahora >= amenaza.golpe + B.DespuesEsquivar then
			local esquivo = amenaza.esquivo
			amenazas[objetivo] = nil
			if esquivo then
				cartelEn(suMulita, B.TextoEsquiva, Color3.fromRGB(120, 230, 255), B.DuracionCartel)
				AvisoEfecto:FireAllClients("BatazoEsquivado", suMulita)
				-- Pasa de largo: hacia donde va la mula, de costado.
				local mira = suMulita.CFrame.LookVector
				deLargo = Vector3.new(mira.X, 0, mira.Z).Unit
				deLargoDesde = os.clock()
				amenaza = nil
			else
				if mandarAVolar(objetivo, B) then
					cartelEn(suMulita, B.TextoGolpe, B.ColorBandas, B.DuracionCartel)
				end
				terminar(0.15)
			end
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

-- ── Johnatan ──
-- El mazo: 9 piezas ancladas, sin choque. Se arma alrededor del origen con
-- el mango a lo largo de Y (la cabeza arriba) y WorldPivot en el centro
-- de la cabeza, que es lo que gira y flota.
-- Las herraduras "en relieve" son una SurfaceGui en cada cara de la cabeza:
-- con piezas serían 6 más y pasaría de 12.
local function crearMazo(J: typeof(ConfiguracionPoderes.Johnatan)): Model
	local modelo = Instance.new("Model")
	modelo.Name = "Johnatan"
	local function pieza(nombre: string, color: Color3, forma: Enum.PartType, tamano: Vector3, cf: CFrame, material: Enum.Material): Part
		local p = piezaAdorno(nombre, color, forma, 1)
		p.Size = tamano
		p.Material = material
		p.Anchored = true
		p.CFrame = cf
		p.Parent = modelo
		return p
	end
	local C = J.Cabeza
	-- 1. La cabeza de hierro negro (larga a lo largo de X).
	local cabeza = pieza("Cabeza", J.ColorHierro, Enum.PartType.Block, C, CFrame.new(), Enum.Material.Metal)
	-- 2-3. Los bordes dorados de las dos puntas.
	for _, lado in { -1, 1 } do
		pieza("Borde", J.ColorDorado, Enum.PartType.Block, Vector3.new(0.25, C.Y + 0.1, C.Z + 0.1), CFrame.new(lado * (C.X / 2 - 0.2), 0, 0), Enum.Material.Metal)
	end
	-- 4-5. El mango de madera "torcida": dos tramos con un quiebre leve.
	local L, G = J.LargoMango, J.GrosorMango
	local medio = -C.Y / 2 - L / 4
	pieza("Mango", J.ColorMadera, Enum.PartType.Block, Vector3.new(G, L / 2 + 0.1, G), CFrame.new(0, medio, 0) * CFrame.Angles(0, 0, math.rad(4)), Enum.Material.Wood)
	pieza("Mango", J.ColorMadera, Enum.PartType.Block, Vector3.new(G * 0.9, L / 2 + 0.1, G * 0.9), CFrame.new(0.12, medio - L / 2, 0) * CFrame.Angles(0, math.rad(25), math.rad(-5)), Enum.Material.Wood)
	-- 6-7. La cuerda roja enrollada en el mango.
	for i, y in { medio - L / 2 + 0.3, medio - L / 2 - 0.3 } do
		pieza("Cuerda" .. i, J.ColorCuerda, Enum.PartType.Block, Vector3.new(G + 0.12, 0.18, G + 0.12), CFrame.new(0.12, y, 0) * CFrame.Angles(0, math.rad(25 + i * 20), 0), Enum.Material.Fabric)
	end
	-- 8-9. La cola de mula en la punta: un mechón (cuña) y la borla.
	local punta = medio - L * 0.75
	pieza("Cola", J.ColorCola, Enum.PartType.Block, Vector3.new(0.35, 0.9, 0.35), CFrame.new(0.15, punta - 0.4, 0) * CFrame.Angles(0, 0, math.rad(15)), Enum.Material.Fabric)
	pieza("Borla", J.ColorCola, Enum.PartType.Ball, Vector3.new(0.75, 0.75, 0.75), CFrame.new(0.3, punta - 1, 0), Enum.Material.Fabric)
	-- Herraduras doradas en las 6 caras: una "U" gruesa con borde oscuro
	-- (el borde la levanta, como en relieve). Con un marco y su trazo se
	-- leía como "CO".
	for _, cara in Enum.NormalId:GetEnumItems() do
		local gui = Instance.new("SurfaceGui")
		gui.Face = cara
		gui.CanvasSize = Vector2.new(100, 100)
		gui.LightInfluence = 0.5
		gui.Parent = cabeza
		local u = Instance.new("TextLabel")
		u.AnchorPoint = Vector2.new(0.5, 0.5)
		u.Position = UDim2.fromScale(0.5, 0.5)
		u.Size = UDim2.fromScale(0.8, 0.9)
		u.SizeConstraint = Enum.SizeConstraint.RelativeYY
		u.BackgroundTransparency = 1
		u.Font = Enum.Font.GothamBlack
		u.Text = "U"
		u.TextScaled = true
		u.TextColor3 = J.ColorDorado
		u.Parent = gui
		local relieve = Instance.new("UIStroke")
		relieve.Thickness = 3
		relieve.Color = Color3.fromRGB(120, 85, 20)
		relieve.Parent = u
	end
	-- Chispas amarillas al volar (se apagan al flotar).
	local chispas = Instance.new("ParticleEmitter")
	chispas.Name = "Chispas"
	chispas.Color = ColorSequence.new(J.ColorChispas)
	chispas.LightEmission = 1
	chispas.Size = NumberSequence.new(0.35, 0)
	chispas.Lifetime = NumberRange.new(0.25, 0.5)
	chispas.Speed = NumberRange.new(4, 9)
	chispas.SpreadAngle = Vector2.new(180, 180)
	chispas.Rate = J.ChispasPorSegundo
	chispas.Parent = cabeza
	modelo.WorldPivot = CFrame.new()
	return modelo
end

-- Quién tiene un Johnatan encima (o en camino): nadie puede tener dos.
local johnatanSobre: { [Piloto]: boolean } = {}

-- Lo que sabe el servidor del objetivo en el instante del rayo.
local function estadoJohnatan(objetivo: Piloto): ReglasPoderes.EstadoJohnatan
	local suMulita = mulitaGolpeable(objetivo)
	local extra, hasta = ControlGalope.turboDe(objetivo)
	return {
		cayo = suMulita == nil,
		turboExtra = extra,
		turboHasta = hasta,
		protegida = suMulita ~= nil and (Mulitas.protegida(suMulita) or Mulitas.efectoActivo(suMulita, "ProteccionGolpeHasta")),
		caldero = suMulita ~= nil and suMulita:GetAttribute("Caldero") == true,
	}
end

local function johnatan(piloto: Piloto, mulita: BasePart, objetivo: Piloto, fin: () -> ())
	local J = ConfiguracionPoderes.Johnatan
	johnatanSobre[objetivo] = true
	local modelo = crearMazo(J)
	local cabeza = modelo:FindFirstChild("Cabeza") :: BasePart
	local chispas = cabeza:FindFirstChild("Chispas") :: ParticleEmitter
	local pos = manoDe(mulita) + Vector3.new(0, 2, 0)
	modelo:PivotTo(CFrame.new(pos))
	modelo.Parent = carpetaEfectos
	local inicio = os.clock()
	-- nil mientras vuela; al llegar, la hora (Reloj) del rayo.
	local horaRayo: number? = nil
	local truenos = 0
	local marcada: BasePart? = nil
	local terminado = false
	local conexion: RBXScriptConnection
	local function terminar(espera: number)
		if terminado then
			return
		end
		terminado = true
		conexion:Disconnect()
		johnatanSobre[objetivo] = nil
		if marcada ~= nil and marcada.Parent ~= nil then
			marcada:SetAttribute("JohnatanHasta", nil)
		end
		fin()
		chispas.Enabled = false
		task.delay(espera, function()
			for _, parte in modelo:GetDescendants() do
				if parte:IsA("BasePart") then
					TweenService:Create(parte, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				elseif parte:IsA("SurfaceGui") then
					parte.Enabled = false
				end
			end
			task.delay(0.35, function()
				modelo:Destroy()
			end)
		end)
	end
	-- El rayo: sobre él (lo tumba, salvo gorra o caldero) o detrás si se
	-- escapó. Lo dibuja cada cliente (aviso JohnatanRayo con el lugar).
	local function rayo(suMulita: BasePart, escapo: boolean)
		local lugar = suMulita.Position
		if escapo then
			local mira = suMulita.CFrame.LookVector
			local atras = Vector3.new(mira.X, 0, mira.Z)
			atras = if atras.Magnitude > 0.01 then atras.Unit else Vector3.new(0, 0, 1)
			lugar -= atras * J.DetrasAlEscapar
			cartelEn(suMulita, NombresPoderes.rellenar(J.TextoEscapo, "Johnatan"), Color3.fromRGB(120, 255, 140), J.DuracionCartel)
			RegistroVelocidad.anotar(objetivo, "se le escapó a Johnatan")
		elseif mandarAVolar(objetivo, J) then
			cartelEn(suMulita, J.TextoGolpe, J.ColorCirculo, J.DuracionCartel)
		end
		local golpe = Workspace:Raycast(lugar + Vector3.new(0, 5, 0), Vector3.new(0, -40, 0), rayoProyectil)
		local suelo = if golpe ~= nil then golpe.Position else lugar - Vector3.new(0, suMulita.Size.Y / 2, 0)
		AvisoEfecto:FireAllClients("JohnatanRayo", suMulita, suelo)
		terminar(0.1)
	end
	actualizarRayoProyectil()
	conexion = RunService.Heartbeat:Connect(function(dt: number)
		local suMulita = mulitaGolpeable(objetivo)
		if suMulita == nil or not enCarrera() or (marcada ~= nil and suMulita ~= marcada) then
			-- Cayó (o reapareció con otra mulita), o terminó la carrera.
			terminar(0)
			return
		end
		local t = os.clock() - inicio
		local arriba = suMulita.Position + Vector3.new(0, J.AlturaMarca, 0)
		local hora = horaRayo
		if hora == nil then
			if t > J.VidaVuelo then
				terminar(0)
				return
			end
			-- Vuela girando, siempre más rápido que su objetivo: llega.
			local v = suMulita.AssemblyLinearVelocity
			local rapidez = math.max(J.Velocidad, v.Magnitude + J.VentajaVelocidad)
			local hacia = arriba - pos
			local distancia = hacia.Magnitude
			if distancia > 0.01 then
				pos += hacia.Unit * math.min(rapidez * dt, distancia)
			end
			modelo:PivotTo(CFrame.new(pos) * CFrame.Angles(t * J.GiroPorSegundo * 2 * math.pi, 0, math.rad(90)))
			if (arriba - pos).Magnitude <= J.RadioLlegada then
				-- Llegó: lo marca y empieza la cuenta.
				local nueva = Reloj.ahora() + J.Cuenta
				horaRayo = nueva
				marcada = suMulita
				chispas.Enabled = false
				suMulita:SetAttribute("JohnatanHasta", nueva)
				-- La IA decide ya si galopa para escaparse: abre el anillo
				-- para que el turbo perfecto esté andando en el instante del
				-- rayo (empieza 0,6 s antes y dura 1,5 s).
				if objetivo.jugador == nil then
					local chances = (J.EscapeIA :: any)[objetivo.dificultad or "Normal"] or J.EscapeIA.Normal
					if aleatorio() < chances then
						local anillo = ConfiguracionMulita.Galope.DuracionAnillo
						task.delay(math.max(J.Cuenta - 0.6 - anillo, 0), function()
							if not terminado then
								ControlGalope.empezar(objetivo)
								task.delay(anillo, function()
									ControlGalope.confirmar(objetivo)
								end)
							end
						end)
					end
				end
			end
			return
		end
		-- Flotando sobre él, con la cabeza hacia abajo y un vaivén.
		local ahora = Reloj.ahora()
		local vaiven = math.sin(t * 5) * J.VaivenFlotando
		pos = arriba + Vector3.new(0, vaiven, 0)
		modelo:PivotTo(CFrame.new(pos) * CFrame.Angles(0, t * 1.5, math.rad(90 + 15 * math.sin(t * 3))))
		-- Un trueno por número (3, 2, 1), cada uno más agudo.
		local numero = ReglasPoderes.numeroCuenta(hora, ahora, J.Cuenta)
		if numero ~= nil and J.Cuenta - numero + 1 > truenos then
			truenos = J.Cuenta - numero + 1
			AvisoEfecto:FireAllClients("JohnatanTrueno", suMulita, J.TonosTrueno[truenos] or 1)
		end
		if ahora < hora then
			return
		end
		-- El instante del rayo. Si ya lleva un turbo fuerte, se escapó; si
		-- no, se espera MargenTurbo por si su galope llega con lag.
		local resultado = ReglasPoderes.resultadoJohnatan(estadoJohnatan(objetivo), ahora, J.TurboParaEscapar)
		if resultado == "Escapa" then
			rayo(suMulita, true)
		elseif ahora >= hora + J.MargenTurbo then
			rayo(suMulita, false)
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
	local sacarDeLista: () -> () = function() end
	local function terminar()
		if not conexion.Connected then
			return
		end
		conexion:Disconnect()
		sacarDeLista()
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
	sacarDeLista = anotarBorrable(function()
		return pieza.Position
	end, terminar)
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
-- ── Vacío ──
-- Las piezas del hueco (4 piezas, 2 emisores y una estela): el centro negro
-- mate, la piel morada que late y el aro fino (un cuadrado invisible con un
-- círculo de borde blanco dibujado en una SurfaceGui: con piezas, un aro
-- necesitaría muchas). Todo anclado y sin choque: lo mueve el servidor.
type PiezasVacio = { centro: Part, piel: Part, halo: Part, aro: Part, pedacitos: ParticleEmitter, estrellas: ParticleEmitter }
local function crearVacio(V: typeof(ConfiguracionPoderes.Vacio)): PiezasVacio
	local centro = piezaAdorno("Vacio", V.ColorCentro, Enum.PartType.Ball, V.Tamano * V.Centro)
	-- Mate y sin brillo: es un hueco, no una luz.
	centro.Material = Enum.Material.SmoothPlastic
	centro.Reflectance = 0
	centro.CastShadow = false
	centro.Anchored = true
	local piel = piezaAdorno("PielVacio", V.ColorPiel, Enum.PartType.Ball, V.Tamano)
	-- ForceField brilla en el borde y es transparente al medio: así se ve
	-- el centro negro (con Neon, la piel tapaba el hueco y parecía una
	-- bola morada).
	piel.Material = Enum.Material.ForceField
	piel.CastShadow = false
	piel.Anchored = true
	piel.Parent = centro
	-- Y un halo morado muy transparente que le da color sin tapar el centro.
	local halo = piezaAdorno("HaloVacio", V.ColorPiel, Enum.PartType.Ball, V.Tamano * V.Halo)
	halo.Transparency = 0.82
	halo.CastShadow = false
	halo.Anchored = true
	halo.Parent = centro
	local aro = piezaAdorno("AroVacio", V.ColorAro, Enum.PartType.Block, 1)
	aro.Size = Vector3.new(V.Tamano * 1.35, V.Tamano * 1.35, 0.05)
	aro.Transparency = 1
	aro.Anchored = true
	aro.Parent = centro
	for _, cara in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = cara
		gui.LightInfluence = 0
		gui.CanvasSize = Vector2.new(200, 200)
		gui.Parent = aro
		local circulo = Instance.new("Frame")
		circulo.Size = UDim2.fromScale(1, 1)
		circulo.BackgroundTransparency = 1
		circulo.Parent = gui
		local redondo = Instance.new("UICorner")
		redondo.CornerRadius = UDim.new(0.5, 0)
		redondo.Parent = circulo
		local borde = Instance.new("UIStroke")
		borde.Color = V.ColorAro
		borde.Thickness = 4
		borde.Parent = circulo
	end
	-- Pedacitos de la pista (piedras y pasto) y estrellas que caen hacia
	-- adentro: nacen en la piel y viajan al centro (ShapeInOut = Inward).
	local function emisor(nombre: string, colores: ColorSequence, textura: string?): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Name = nombre
		e.Shape = Enum.ParticleEmitterShape.Sphere
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		e.Color = colores
		e.Rate = V.Pedacitos / 2
		e.Lifetime = NumberRange.new(0.5, 0.7)
		e.Speed = NumberRange.new(8, 11)
		e.Size = NumberSequence.new(0.6, 0.1)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-200, 200)
		e.Transparency = NumberSequence.new(0, 0.6)
		e.LightEmission = 0
		if textura ~= nil then
			e.Texture = textura
		end
		e.Parent = piel
		return e
	end
	local pedacitos = emisor("Pedacitos", ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 170, 70)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(130, 120, 110)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 60, 60)),
	}), nil)
	local estrellas = emisor("Estrellas", ColorSequence.new(Color3.fromRGB(255, 240, 170)), "rbxasset://textures/particles/sparkles_main.dds")
	-- La raya morada oscura que deja en el piso: una estela entre dos puntos
	-- a los costados, abajo.
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(-V.Tamano * 0.3, -V.Tamano * 0.45, 0)
	a0.Parent = centro
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(V.Tamano * 0.3, -V.Tamano * 0.45, 0)
	a1.Parent = centro
	local raya = Instance.new("Trail")
	raya.Attachment0 = a0
	raya.Attachment1 = a1
	raya.Color = ColorSequence.new(V.ColorRaya)
	raya.Transparency = NumberSequence.new(0.2, 1)
	raya.Lifetime = V.DuracionRaya
	raya.LightEmission = 0
	raya.FaceCamera = false
	raya.Parent = centro
	return { centro = centro, piel = piel, halo = halo, aro = aro, pedacitos = pedacitos, estrellas = estrellas }
end

-- Quién quiere enterarse de que el Vacío va hacia un piloto (para que la IA
-- lo esquive a veces, con sus chances: ver ControladorIA).
local alAmenazarVacio: { (objetivo: Piloto, desde: Vector3) -> () } = {}
function ControlPoderes.alAmenazarVacio(funcion: (objetivo: Piloto, desde: Vector3) -> ())
	table.insert(alAmenazarVacio, funcion)
end

-- El Vacío: carga delante de la mula y sale por la pista, a la misma
-- distancia del centro desde la que se lanzó (RutaPista.proyectar/punto: así
-- sigue las curvas). Atraviesa a todos: a cada rival le pega una vez; borra
-- varillas, peñones, tapas y bates; termina por tiempo, en un muro o en un
-- hueco.
local function vacio(piloto: Piloto, mulita: BasePart, lista: { SeguimientoCarrera.Corredor }, fin: () -> ())
	local V = ConfiguracionPoderes.Vacio
	local xs, zs = rutaActual()
	if #xs < 2 then
		fin()
		return
	end
	local largo = RutaPista.largo(xs, zs)
	local radio = V.Tamano / 2
	local anchoPista: number = (ConfiguracionPista :: any).Ancho or 40
	-- El carril: donde estaba la mula, sin meterse en el muro.
	local s, lateral = RutaPista.proyectar(xs, zs, mulita.Position.X, mulita.Position.Z)
	local limite = math.max(anchoPista / 2 - radio, 0)
	lateral = math.clamp(lateral, -limite, limite)
	local mirada = mulita.CFrame.LookVector
	local plana = Vector3.new(mirada.X, 0, mirada.Z)
	local propia = if plana.Magnitude > 0.01 then Vector3.new(mulita.AssemblyLinearVelocity.X, 0, mulita.AssemblyLinearVelocity.Z):Dot(plana.Unit) else 0
	local velocidad = math.max(V.Velocidad, propia + V.VentajaVelocidad)
	local pisoY = mulita.Position.Y - mulita.Size.Y / 2
	local caida = 0

	local p = crearVacio(V)
	p.centro.Size = Vector3.zero
	p.piel.Size = Vector3.zero
	p.halo.Size = Vector3.zero
	p.centro.Position = mulita.Position + plana * 6
	p.centro.Parent = carpetaEfectos
	actualizarRayoProyectil()

	local golpeados: { [Piloto]: boolean } = { [piloto] = true }
	local avisados: { [Piloto]: boolean } = { [piloto] = true }
	local inicio = os.clock()
	local conexion: RBXScriptConnection
	local function terminar()
		if not conexion.Connected then
			return
		end
		conexion:Disconnect()
		fin()
		p.pedacitos.Enabled = false
		p.estrellas.Enabled = false
		local cerrar = TweenInfo.new(0.25)
		TweenService:Create(p.centro, cerrar, { Size = Vector3.zero }):Play()
		TweenService:Create(p.piel, cerrar, { Size = Vector3.zero, Transparency = 1 }):Play()
		TweenService:Create(p.halo, cerrar, { Size = Vector3.zero, Transparency = 1 }):Play()
		task.delay(V.DuracionRaya + 0.3, function()
			p.centro:Destroy()
		end)
	end
	conexion = RunService.Heartbeat:Connect(function(dt: number)
		local t = os.clock() - inicio
		if not enCarrera() or t > V.Carga + V.Vida then
			terminar()
			return
		end
		local centro: Vector3
		local escala: number
		if t < V.Carga then
			-- Carga delante de la mula: la sigue y crece.
			local ms, _ = RutaPista.proyectar(xs, zs, mulita.Position.X, mulita.Position.Z)
			s = ms + mulita.Size.Z / 2 + radio + 2
			escala = t / V.Carga
		else
			s += velocidad * dt
			escala = 1
		end
		local x, z, ux, uz = RutaPista.punto(xs, zs, s, lateral)
		-- ¿Un muro adelante? (lo que encuentra no es casi horizontal)
		local direccion = Vector3.new(ux, 0, uz)
		local desde = Vector3.new(x, pisoY + radio, z)
		if t >= V.Carga then
			local frente = Workspace:Raycast(desde - direccion * (velocidad * dt), direccion * (velocidad * dt + radio * 0.5), rayoProyectil)
			if frente ~= nil and frente.Normal.Y < 0.6 then
				terminar()
				return
			end
		end
		-- El piso debajo; si no hay (un hueco), cae y termina.
		local abajo = Workspace:Raycast(Vector3.new(x, pisoY + 12, z), Vector3.new(0, -24, 0), rayoProyectil)
		if abajo ~= nil then
			pisoY = abajo.Position.Y
			caida = 0
		else
			caida += 120 * dt
			pisoY -= caida * dt
			if caida > 50 then
				terminar()
				return
			end
		end
		centro = Vector3.new(x, pisoY + radio + 0.5, z)
		local latido = 1 + math.sin(t * math.pi * 2 * V.Latidos) * V.Latido
		p.centro.Size = Vector3.one * V.Tamano * V.Centro * escala
		p.piel.Size = Vector3.one * V.Tamano * latido * escala
		p.halo.Size = Vector3.one * V.Tamano * V.Halo * latido * escala
		local orientacion = CFrame.lookAt(centro, centro + direccion)
		p.centro.CFrame = orientacion
		p.piel.CFrame = orientacion
		p.halo.CFrame = orientacion
		p.aro.Size = Vector3.new(V.Tamano * 1.35 * escala, V.Tamano * 1.35 * escala, 0.05)
		p.aro.CFrame = orientacion * CFrame.Angles(math.rad(90 - V.InclinacionAro), 0, 0) * CFrame.Angles(0, 0, t * V.GiroAro * 2 * math.pi)
		if t < V.Carga then
			return
		end

		-- A quién pega (una vez a cada rival) y a quién avisa.
		for _, corredor in lista do
			local otro = corredor.piloto
			local suMulita = if not golpeados[otro] then mulitaGolpeable(otro) else nil
			if suMulita == nil then
				continue
			end
			if (suMulita.Position - centro).Magnitude <= radio + math.max(suMulita.Size.X, suMulita.Size.Z) / 2 then
				golpeados[otro] = true
				if mandarAVolar(otro, V) then
					AvisoEfecto:FireAllClients("VacioGolpe", suMulita)
				end
				continue
			end
			if not avisados[otro] then
				local os2, ol = RutaPista.proyectar(xs, zs, suMulita.Position.X, suMulita.Position.Z)
				local delante = (os2 - s) % largo
				-- Solo a los que están en su carril (podría tocarlos): a los
				-- que ya están fuera, "quítate" los confundiría.
				if delante <= V.DistanciaAviso and math.abs(ol - lateral) < radio + 4 then
					avisados[otro] = true
					AvisoEfecto:FireAllClients("VacioAviso", suMulita)
					for _, funcion in alAmenazarVacio do
						task.spawn(funcion, otro, centro)
					end
				end
			end
		end
		-- Borra lo que toca: varillas y ataques en vuelo.
		for indice = #trampas, 1, -1 do
			local trampa = trampas[indice]
			if ReglasPoderes.distanciaASegmento(centro.X, centro.Z, trampa.ax, trampa.az, trampa.bx, trampa.bz) <= radio then
				quitarTrampa(indice)
			end
		end
		for b in borrables do
			local donde = b.donde()
			if donde ~= nil and (donde - centro).Magnitude <= radio + 2 then
				b.borrar()
			end
		end
	end)
end

-- ── Doom ──
-- Uno por carrera como mucho: ya salió (usado) o alguien lo lleva guardado.
local doomUsado = false
local doomCayendo = false

-- Quién quiere enterarse de que el círculo del Doom quedó fijo sobre un
-- piloto (la IA intenta salirse).
local alFijarDoom: { (objetivo: Piloto, desde: Vector3) -> () } = {}
function ControlPoderes.alFijarDoom(funcion: (objetivo: Piloto, desde: Vector3) -> ())
	table.insert(alFijarDoom, funcion)
end

-- El Doom: aviso de Aviso segundos; el círculo de cada rival lo sigue Seguir
-- segundos y después queda fijo en su carril (a la distancia del centro de
-- ese momento, corrida hacia adentro si estaba pegado al muro). Al caer, se
-- compara el carril de ahora con el fijado (en distancia a la línea central,
-- para que valga en curvas).
local function doom(piloto: Piloto, lista: { SeguimientoCarrera.Corredor }, fin: () -> ())
	local D = ConfiguracionPoderes.Doom
	local xs, zs = rutaActual()
	if #xs < 2 then
		fin()
		return
	end
	doomCayendo = true
	local anchoPista: number = (ConfiguracionPista :: any).Ancho or 40
	local ahora = Reloj.ahora()
	local objetivos: { Piloto } = {}
	for _, corredor in lista do
		local otro = corredor.piloto
		local suMulita = if otro ~= piloto then mulitaGolpeable(otro) else nil
		if suMulita ~= nil then
			table.insert(objetivos, otro)
			-- Lo que ve cada pantalla: el círculo sigue hasta DoomFija y cae
			-- en DoomCae; DoomLateral llega al fijarse.
			suMulita:SetAttribute("DoomFija", ahora + D.Seguir)
			suMulita:SetAttribute("DoomCae", ahora + D.Aviso)
			suMulita:SetAttribute("DoomLateral", nil)
		end
	end
	AvisoEfecto:FireAllClients("DoomAviso", ServicioMulitas.obtener(piloto), ahora + D.Aviso)

	local fijos: { [Piloto]: number } = {}
	task.delay(D.Seguir, function()
		if not enCarrera() then
			return
		end
		for _, otro in objetivos do
			local suMulita = ServicioMulitas.obtener(otro)
			if suMulita == nil then
				continue
			end
			local sAhora, lateral = RutaPista.proyectar(xs, zs, suMulita.Position.X, suMulita.Position.Z)
			local fijo = ReglasPoderes.doomFijar(lateral, anchoPista, D.Radio, D.Salida)
			fijos[otro] = fijo
			suMulita:SetAttribute("DoomLateral", fijo)
			-- A la IA se le pasa el centro de la pista: se corre hacia el muro
			-- más cercano, que es por donde siempre queda salida.
			local cx, cz = RutaPista.punto(xs, zs, sAhora, 0)
			for _, funcion in alFijarDoom do
				task.spawn(funcion, otro, Vector3.new(cx, suMulita.Position.Y, cz))
			end
		end
	end)
	task.delay(D.Aviso, function()
		doomCayendo = false
		fin()
		for _, otro in objetivos do
			local suMulita = ServicioMulitas.obtener(otro)
			local fijo = fijos[otro]
			if suMulita == nil then
				continue
			end
			suMulita:SetAttribute("DoomFija", nil)
			suMulita:SetAttribute("DoomCae", nil)
			suMulita:SetAttribute("DoomLateral", nil)
			if fijo == nil or not enCarrera() or suMulita.Anchored then
				continue
			end
			local s, lateral = RutaPista.proyectar(xs, zs, suMulita.Position.X, suMulita.Position.Z)
			local x, z = RutaPista.punto(xs, zs, s, fijo)
			local suelo = suMulita.Position.Y - suMulita.Size.Y / 2
			local abajo = Workspace:Raycast(Vector3.new(x, suelo + 10, z), Vector3.new(0, -30, 0), rayoProyectil)
			local punto = Vector3.new(x, if abajo ~= nil then abajo.Position.Y else suelo, z)
			AvisoEfecto:FireAllClients("DoomLaser", suMulita, punto)
			if ReglasPoderes.doomPega(lateral, fijo, D.Radio, D.MargenLag) then
				if mandarAVolar(otro, D) then
					RegistroVelocidad.anotar(otro, "le cayó el láser del Doom")
				end
			else
				cartelEn(suMulita, D.TextoEsquivo, D.Color, 1.5)
			end
		end
	end)
end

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
	-- MaxSpeed y Vive200 no van a la vez que un duelo: quedan guardados.
	if (poder == "MaxSpeed" or poder == "Vive200") and (ControlDuelo.enCurso() or mulita:GetAttribute("EnDuelo") == true) then
		return false
	end
	-- El Doom no cae durante GO BEYOND, en los segundos siguientes ni con
	-- otro Doom cayendo: queda guardado.
	if poder == "Doom" then
		local D = ConfiguracionPoderes.Doom
		if doomCayendo or ControlDuelo.enCurso() or mulita:GetAttribute("EnDuelo") == true or ControlDuelo.segundosDesdeFin() < D.TrasGoBeyond then
			return false
		end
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
	-- Johnatan: al de adelante (o al de atrás si vas primero), al alcance y
	-- sin otro Johnatan encima; si no, queda guardado.
	local objetivoJohnatan: Piloto? = nil
	if poder == "Johnatan" then
		local indice = ReglasPoderes.objetivoJohnatan(posicion, #lista)
		local candidato = if indice ~= nil then lista[indice].piloto else nil
		local suMulita = if candidato ~= nil then mulitaGolpeable(candidato) else nil
		if candidato == nil or suMulita == nil or johnatanSobre[candidato] or (suMulita.Position - mulita.Position).Magnitude > ConfiguracionPoderes.Johnatan.Alcance then
			return false
		end
		objetivoJohnatan = candidato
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
	if poder == "Penon" or poder == "Batazo" or poder == "Johnatan" or poder == "Tapa" or poder == "Vacio" or poder == "Doom" then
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
	elseif poder == "Vive200" then
		-- La botellita, las chispas y la cámara los pone cada cliente
		-- (Vive200Cliente); aquí solo empiezan las reglas.
		ControlGalope.activarVive200(piloto, ConfiguracionPoderes.Vive200.Duracion)
	elseif poder == "Johnatan" and fin ~= nil and objetivoJohnatan ~= nil then
		johnatan(piloto, mulita, objetivoJohnatan, fin)
	elseif poder == "Tapa" and fin ~= nil and objetivosTapa[1] ~= nil then
		tapa(piloto, mulita, objetivosTapa[1], fin)
	elseif poder == "Caldero" then
		caldero(mulita)
	elseif poder == "Vacio" and fin ~= nil then
		vacio(piloto, mulita, lista, fin)
	elseif poder == "Doom" and fin ~= nil then
		doomUsado = true
		doom(piloto, lista, fin)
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

-- El Doom sale de las cajas solo si no salió ninguno en esta carrera y nadie
-- lo lleva guardado (si quien lo llevaba se fue, sus casillas ya no están).
local function doomExcluido(): { [string]: boolean }?
	local todas: { ReglasPoderes.Casillas } = {}
	for _, c in casillasDe do
		table.insert(todas, c)
	end
	if ReglasPoderes.doomDisponible(doomUsado, todas) then
		return nil
	end
	return { Doom = true }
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
						ConfiguracionPoderes.Equilibrio.FactorFuertesConUno,
						doomExcluido()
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
			mulita:SetAttribute("DoomFija", nil)
			mulita:SetAttribute("DoomCae", nil)
			mulita:SetAttribute("DoomLateral", nil)
		end
	end
	-- Un Doom por carrera: la que viene empieza sin ninguno.
	doomUsado = false
	doomCayendo = false
	table.clear(casillasDe)
	table.clear(ultimaCargaDe)
	table.clear(amenazas)
	table.clear(johnatanSobre)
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
		johnatanSobre[piloto] = nil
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
