--!strict
-- EstadioCliente
-- Lo que se mueve en el Óvalo del Pelero, dibujado en esta computadora (el
-- servidor solo arma las piezas quietas, ver EstadioPista):
--   - el público salta (más durante la carrera y mucho más al llegar el
--     primero) y las banderas flamean;
--   - la pantalla gigante muestra las posiciones (el servidor publica el
--     orden en el atributo "Orden" de EstadoPartida);
--   - las puertas del atajo se ven abiertas (verdes) solo cuando TÚ corres la
--     última vuelta, con un aviso en pantalla. Que de verdad te dejen pasar lo
--     decide el servidor (ControlAtajoFinal);
--   - humo de colores en la meta y fuegos artificiales al llegar el primero.
-- Nada de esto cambia el juego: son adornos sin física.
--
-- ¿Por qué BulkMoveTo? Mover cientos de piezas una por una (pieza.CFrame = …)
-- avisa a Roblox cientos de veces por cuadro. Workspace:BulkMoveTo recibe la
-- lista de piezas y la lista de lugares, y las mueve todas de una vez: mucho
-- más barato.
--
-- El juego usa StreamingEnabled: las piezas lejanas no están en esta
-- computadora hasta que la cámara se acerca (y se van al alejarse). Por eso
-- las listas de piezas se rearman cuando llegan o se van, y la pantalla
-- espera a su pieza sin trabar lo demás.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionEstadio = require(ReplicatedStorage.Compartido.ConfiguracionEstadio)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local E = ConfiguracionEstadio

-- La pista con estadio (el Óvalo). Si no hay ninguna, no hay nada que hacer.
local tema: typeof(ConfiguracionPista.Pistas[1])? = nil
for _, t in ConfiguracionPista.Pistas do
	if t.Estadio ~= nil then
		tema = t
	end
end
if tema == nil then
	return
end
local T = tema
local nombrePista = T.Nombre

local carpetaPista = Workspace:WaitForChild("Pistas"):WaitForChild(nombrePista)
local estadio = carpetaPista:WaitForChild("Estadio")
local publico = estadio:WaitForChild("Publico")
local banderas = estadio:WaitForChild("Banderas")

local azar = Random.new()

local function enEstaPista(): boolean
	return EstadoPartida:GetAttribute("Pista") == nombrePista
end

-- ── Público y banderas ──────────────────────────────────────────────────────

-- Lo que se recuerda de cada pieza que se mueve: dónde está quieta, su ritmo
-- y en qué parte del salto empieza (así no saltan todos juntos). Se guarda
-- por pieza: si una pieza se va y vuelve (streaming), vuelve a su lugar.
type Movil = { quieta: CFrame, ritmo: number, fase: number, palo: Vector3? }
local moviles: { [BasePart]: Movil } = {}

-- Las listas que usa BulkMoveTo (se rearman cuando cambia algo).
local piezas: { BasePart } = {}
local datosPiezas: { Movil } = {}
local lugares: { CFrame } = {}
local listasViejas = true

local function anotar(pieza: BasePart, ritmo: number, fase: number, palo: Vector3?)
	if moviles[pieza] == nil then
		moviles[pieza] = { quieta = pieza.CFrame, ritmo = ritmo, fase = fase, palo = palo }
	end
end

local function rearmarListas()
	listasViejas = false
	table.clear(piezas)
	table.clear(datosPiezas)
	for _, cuerpo in publico:GetChildren() do
		if cuerpo:IsA("BasePart") then
			local ritmo = azar:NextNumber(E.Publico.RitmoMinimo, E.Publico.RitmoMaximo)
			local fase = azar:NextNumber(0, 2 * math.pi)
			anotar(cuerpo, ritmo, fase, nil)
			local cabeza = cuerpo:FindFirstChild("Cabeza")
			if cabeza ~= nil and cabeza:IsA("BasePart") then
				-- La cabeza salta junto con su cuerpo.
				local delCuerpo = moviles[cuerpo]
				anotar(cabeza, delCuerpo.ritmo, delCuerpo.fase, nil)
			end
		end
	end
	-- Las banderas giran alrededor de su palo (atributo "Palo", lo pone el
	-- servidor).
	for _, bandera in banderas:GetChildren() do
		local palo = bandera:GetAttribute("Palo")
		if bandera:IsA("BasePart") and typeof(palo) == "Vector3" then
			anotar(bandera, E.Banderas.Ritmo * azar:NextNumber(0.85, 1.15), azar:NextNumber(0, 2 * math.pi), palo)
		end
	end
	for pieza, datos in moviles do
		if pieza.Parent == nil then
			-- Se fue (streaming): la olvidamos; si vuelve, llega en su lugar.
			moviles[pieza] = nil
		else
			table.insert(piezas, pieza)
			table.insert(datosPiezas, datos)
		end
	end
	lugares = table.create(#piezas)
end

local function marcarViejas()
	listasViejas = true
end
for _, carpeta in { publico, banderas } do
	carpeta.DescendantAdded:Connect(marcarViejas)
	carpeta.DescendantRemoving:Connect(marcarViejas)
end

-- Qué tan alto salta el público ahora.
local function altoSalto(): number
	local P = E.Publico
	local ganadorEn = EstadoPartida:GetAttribute("GanadorEn")
	local fase = EstadoPartida:GetAttribute("Fase")
	if typeof(ganadorEn) == "number" and (fase == Nombres.Fases.Carrera or fase == Nombres.Fases.Fin) and Reloj.ahora() - ganadorEn < P.Festejo then
		return P.SaltoFestejo
	elseif fase == Nombres.Fases.Carrera or fase == Nombres.Fases.CuentaRegresiva then
		return P.SaltoCarrera
	end
	return P.SaltoTranquilo
end

local acumulado = 0
RunService.Heartbeat:Connect(function(dt: number)
	acumulado += dt
	if acumulado < 1 / E.Publico.VecesPorSegundo then
		return
	end
	acumulado = 0
	-- Solo si se está viendo: en esta pista, con la cámara cerca y con
	-- calidad que tenga partículas (en Baja el público se queda quieto).
	if not enEstaPista() or not CalidadGrafica.nivel().Particulas then
		return
	end
	local camara = Workspace.CurrentCamera
	if camara == nil or (camara.CFrame.Position - T.Origen).Magnitude > E.Publico.DistanciaAnimar then
		return
	end
	if listasViejas then
		rearmarListas()
	end
	-- Con efectos reducidos, saltos chicos (menos movimiento en pantalla).
	local salto = if PreferenciasEfectos.reducidos() then E.Publico.SaltoTranquilo else altoSalto()
	local angulo = math.rad(E.Banderas.Angulo)
	local t = os.clock()
	for i, datos in datosPiezas do
		local onda = math.sin(t * datos.ritmo * 2 * math.pi + datos.fase)
		local palo = datos.palo
		if palo == nil then
			-- Un salto: solo la mitad de arriba de la onda (abajo, parado).
			lugares[i] = datos.quieta + Vector3.new(0, salto * math.max(onda, 0), 0)
		else
			local giro = CFrame.new(palo) * CFrame.Angles(0, onda * angulo, 0) * CFrame.new(-palo)
			lugares[i] = giro * datos.quieta
		end
	end
	if #piezas > 0 then
		Workspace:BulkMoveTo(piezas, lugares, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- ── Pantalla gigante ────────────────────────────────────────────────────────

local P = E.Pantalla
local renglones: { { TextLabel } } = {}
local titulos: { TextLabel } = {}
local subtitulos: { TextLabel } = {}
-- Las pantallas se arman ya y se pegan a la pieza cuando llega (streaming).
local superficies: { SurfaceGui } = {}
for _, cara in { Enum.NormalId.Front, Enum.NormalId.Back } do
	local superficie = Instance.new("SurfaceGui")
	table.insert(superficies, superficie)
	superficie.Name = "PantallaGigante"
	superficie.Face = cara
	superficie.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	superficie.PixelsPerStud = P.PixelesPorStud
	superficie.LightInfluence = 0
	superficie.ResetOnSpawn = false
	superficie.Parent = jugador:WaitForChild("PlayerGui")
	local fondo = Instance.new("Frame")
	fondo.Size = UDim2.fromScale(1, 1)
	fondo.BackgroundColor3 = P.ColorFondo
	fondo.BorderSizePixel = 0
	fondo.Parent = superficie
	local titulo = Instance.new("TextLabel")
	titulo.BackgroundTransparency = 1
	titulo.Position = UDim2.fromScale(0.04, 0.02)
	titulo.Size = UDim2.fromScale(0.92, 0.14)
	titulo.Font = Enum.Font.GothamBlack
	titulo.TextScaled = true
	titulo.TextColor3 = P.ColorTitulo
	titulo.Parent = fondo
	table.insert(titulos, titulo)
	local subtitulo = Instance.new("TextLabel")
	subtitulo.BackgroundTransparency = 1
	subtitulo.Position = UDim2.fromScale(0.04, 0.4)
	subtitulo.Size = UDim2.fromScale(0.92, 0.12)
	subtitulo.Font = Enum.Font.GothamBold
	subtitulo.TextScaled = true
	subtitulo.TextColor3 = P.ColorTexto
	subtitulo.Parent = fondo
	table.insert(subtitulos, subtitulo)
	local lista = {}
	local alto = 0.8 / P.Renglones
	for k = 1, P.Renglones do
		local renglon = Instance.new("TextLabel")
		renglon.BackgroundTransparency = 1
		renglon.Position = UDim2.fromScale(0.06, 0.18 + (k - 1) * alto)
		renglon.Size = UDim2.fromScale(0.88, alto * 0.92)
		renglon.Font = Enum.Font.GothamBold
		renglon.TextScaled = true
		renglon.TextXAlignment = Enum.TextXAlignment.Left
		renglon.TextColor3 = P.ColorTexto
		renglon.Parent = fondo
		table.insert(lista, renglon)
	end
	table.insert(renglones, lista)
end

local function actualizarPantalla()
	local fase = EstadoPartida:GetAttribute("Fase")
	local orden = EstadoPartida:GetAttribute("Orden")
	local nombres: { string } = if typeof(orden) == "string" and orden ~= "" then string.split(orden, "\n") else {}
	local enCarrera = fase == Nombres.Fases.CuentaRegresiva or fase == Nombres.Fases.Carrera or fase == Nombres.Fases.Fin
	for c = 1, #titulos do
		titulos[c].Text = if enCarrera then P.Titulo else P.TituloLobby
		subtitulos[c].Text = if enCarrera then "" else P.SubtituloLobby
		for k, renglon in renglones[c] do
			local nombre = if enCarrera then nombres[k] else nil
			renglon.Text = if nombre ~= nil then string.format("%d.  %s", k, nombre) else ""
			renglon.TextColor3 = if nombre == jugador.DisplayName or nombre == jugador.Name then P.ColorTuyo else P.ColorTexto
		end
	end
end
for _, atributo in { "Orden", "Fase" } do
	EstadoPartida:GetAttributeChangedSignal(atributo):Connect(actualizarPantalla)
end
actualizarPantalla()

-- Pega las pantallas a la pieza cada vez que llega (si se va y vuelve, es una
-- pieza nueva).
local function pegarPantallas()
	local pieza = estadio:FindFirstChild("PantallaGigante")
	if pieza ~= nil and pieza:IsA("BasePart") then
		for _, superficie in superficies do
			superficie.Adornee = pieza
		end
	end
end
estadio.ChildAdded:Connect(function(hijo: Instance)
	if hijo.Name == "PantallaGigante" then
		pegarPantallas()
	end
end)
pegarPantallas()

-- ── Puertas del atajo y aviso ───────────────────────────────────────────────

-- Las puertas que están en esta computadora ahora (streaming).
local function puertasAhora(): { BasePart }
	local lista = {}
	for _, pieza in carpetaPista:GetChildren() do
		if pieza.Name == "PuertaAtajo" and pieza:IsA("BasePart") then
			table.insert(lista, pieza)
		end
	end
	return lista
end

local aviso = Instance.new("TextLabel")
do
	local capa = Instance.new("ScreenGui")
	capa.Name = "AvisoAtajo"
	capa.ResetOnSpawn = false
	capa.Parent = jugador:WaitForChild("PlayerGui")
	aviso.AnchorPoint = Vector2.new(0.5, 0)
	aviso.Position = UDim2.fromScale(0.5, 0.25)
	aviso.Size = UDim2.new(0.6, 0, 0, 44)
	aviso.BackgroundTransparency = 1
	aviso.Font = Enum.Font.GothamBlack
	aviso.TextScaled = true
	aviso.TextColor3 = E.ColorAvisoAtajo
	aviso.TextStrokeTransparency = 0
	aviso.Visible = false
	aviso.Parent = capa
end

local abiertaAntes = false
local function actualizarPuertas()
	local vuelta = jugador:GetAttribute("Vuelta")
	local abierta = enEstaPista()
		and EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera
		and jugador:GetAttribute("Corriendo") == true
		and typeof(jugador:GetAttribute("TiempoFinal")) ~= "number"
		and typeof(vuelta) == "number"
		and vuelta >= ConfiguracionCarrera.vueltasDe(nombrePista)
	for _, puerta in puertasAhora() do
		puerta.Color = if abierta then ConfiguracionPista.ColorPuertaAbierta else ConfiguracionPista.ColorPuertaAtajo
		puerta.Transparency = if abierta then ConfiguracionPista.TransparenciaPuertaAbierta else 0
	end
	if abierta and not abiertaAntes then
		aviso.Text = E.TextoAtajo
		aviso.Visible = true
		task.delay(E.SegundosAvisoAtajo, function()
			aviso.Visible = false
		end)
	end
	abiertaAntes = abierta
end
for _, atributo in { "Vuelta", "Corriendo", "TiempoFinal" } do
	jugador:GetAttributeChangedSignal(atributo):Connect(actualizarPuertas)
end
EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(actualizarPuertas)
EstadoPartida:GetAttributeChangedSignal("Pista"):Connect(actualizarPuertas)
carpetaPista.ChildAdded:Connect(function(hijo: Instance)
	if hijo.Name == "PuertaAtajo" then
		actualizarPuertas()
	end
end)
actualizarPuertas()

-- ── Humo y fuegos artificiales al llegar el primero ─────────────────────────

local function humo(punto: BasePart, color: Color3)
	local H = E.Humo
	local emisor = Instance.new("ParticleEmitter")
	emisor.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emisor.Color = ColorSequence.new(color)
	emisor.Size = NumberSequence.new(3, 11)
	emisor.Transparency = NumberSequence.new(0.25, 1)
	emisor.Lifetime = NumberRange.new(2.5, 4)
	emisor.Speed = NumberRange.new(3, 8)
	emisor.SpreadAngle = Vector2.new(25, 25)
	emisor.Acceleration = Vector3.new(0, 3, 0)
	emisor.RotSpeed = NumberRange.new(-30, 30)
	emisor.EmissionDirection = Enum.NormalId.Top
	emisor.Rate = H.PorSegundo
	emisor.Parent = punto
	task.delay(H.Segundos, function()
		emisor.Enabled = false
		task.delay(emisor.Lifetime.Max, function()
			emisor:Destroy()
		end)
	end)
end

local function cohete(desde: Vector3, color: Color3, conLuz: boolean)
	local F = E.Fuegos
	local pieza = Instance.new("Part")
	pieza.Name = "Cohete"
	pieza.Shape = Enum.PartType.Ball
	pieza.Size = Vector3.new(0.8, 0.8, 0.8)
	pieza.Color = color
	pieza.Material = Enum.Material.Neon
	pieza.Anchored = true
	pieza.CanCollide = false
	pieza.CanQuery = false
	pieza.CanTouch = false
	pieza.CastShadow = false
	pieza.Position = desde
	pieza.Parent = Workspace.CurrentCamera
	local subida = TweenService:Create(pieza, TweenInfo.new(F.TiempoSubida, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = desde + Vector3.new(azar:NextNumber(-6, 6), azar:NextNumber(F.AlturaMinima, F.AlturaMaxima), azar:NextNumber(-6, 6)),
	})
	subida.Completed:Once(function()
		pieza.Transparency = 1
		local estallido = Instance.new("ParticleEmitter")
		estallido.Color = ColorSequence.new(color)
		estallido.LightEmission = 1
		estallido.Size = NumberSequence.new(1.2, 0)
		estallido.Transparency = NumberSequence.new(0, 1)
		estallido.Lifetime = NumberRange.new(1, 1.6)
		estallido.Speed = NumberRange.new(25, 40)
		estallido.SpreadAngle = Vector2.new(180, 180)
		estallido.Drag = 2.5
		estallido.Acceleration = Vector3.new(0, -15, 0)
		estallido.Rate = 0
		estallido.Parent = pieza
		estallido:Emit(F.Chispas)
		-- Un fogonazo de luz (no con efectos reducidos: los destellos molestan).
		if conLuz then
			local luz = Instance.new("PointLight")
			luz.Color = color
			luz.Range = 40
			luz.Brightness = 5
			luz.Parent = pieza
			TweenService:Create(luz, TweenInfo.new(0.8), { Brightness = 0 }):Play()
		end
		task.delay(1.8, function()
			pieza:Destroy()
		end)
	end)
	subida:Play()
end

local function festejar()
	if not enEstaPista() or not CalidadGrafica.nivel().Particulas then
		return
	end
	local camara = Workspace.CurrentCamera
	if camara == nil or (camara.CFrame.Position - T.Origen).Magnitude > E.Publico.DistanciaAnimar then
		return
	end
	local reducidos = PreferenciasEfectos.reducidos()
	for numero, punto in estadio:GetChildren() do
		if punto.Name == "PuntoHumo" and punto:IsA("BasePart") then
			humo(punto, E.Humo.Colores[(numero % #E.Humo.Colores) + 1])
		end
	end
	local base = estadio:FindFirstChild("PuntoFuegos")
	if base == nil or not base:IsA("BasePart") then
		return
	end
	local F = E.Fuegos
	-- Con efectos reducidos, la mitad de los cohetes y sin fogonazos.
	local cantidad = if reducidos then math.ceil(F.Cantidad / 2) else F.Cantidad
	for k = 1, cantidad do
		task.delay((k - 1) * F.Segundos / cantidad + azar:NextNumber(0, 0.3), function()
			local desde = base.Position + Vector3.new(azar:NextNumber(-8, 8), 0, azar:NextNumber(-F.Dispersion, F.Dispersion))
			cohete(desde, F.Colores[azar:NextInteger(1, #F.Colores)], not reducidos)
		end)
	end
end

EstadoPartida:GetAttributeChangedSignal("GanadorEn"):Connect(function()
	if typeof(EstadoPartida:GetAttribute("GanadorEn")) == "number" then
		festejar()
	end
end)

