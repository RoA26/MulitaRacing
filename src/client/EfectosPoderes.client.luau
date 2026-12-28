--!strict
-- EfectosPoderes
-- Lo que se ve de algunos poderes, dibujado en cada pantalla (no en el
-- servidor: así no gasta red). El servidor solo marca atributos en la mulita
-- y avisa por AvisoEfecto; aquí no se decide nada.
--   - La gorra del difunto Pupi (atributo ProtegidaHasta): corredor, mula y carreta
--     se tiñen de colores que cambian suave, con una luz del mismo color;
--     dejan estela y el conductor lleva una gorra. En el último tramo el
--     brillo se apaga de a poco.
--   - El caldero (atributo Caldero): un caldero negro colgado atrás de la
--     carreta. Al romperse (aviso CalderoRoto) salen pedazos.
--   - El batazo, cuando el muñeco TE alcanza (aviso BatazoAviso): un cartel
--     grande con tres puntos, uno por golpe, y el botón para esquivar.
--   - Las chispas de cada rebote de la tapa (aviso TapaRebote) y la nube de
--     polvo del peñón al romperse (aviso PenonRoto). Van aquí porque un
--     :Emit() hecho en el servidor no se ve en ninguna pantalla.
-- Con efectos reducidos: la gorra cambia de color más despacio y sin estela,
-- y no hay chispas ni polvo (como los golpes de ImpactoCarrera).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionAyudas = require(ReplicatedStorage.Compartido.ConfiguracionAyudas)
local ConfiguracionCarreta = require(ReplicatedStorage.Compartido.ConfiguracionCarreta)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local Dispositivo = require(script.Parent.Dispositivo)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local VistaCamara = require(script.Parent.VistaCamara)

local jugador = Players.LocalPlayer
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent
local G = ConfiguracionPoderes.Gorra
local K = ConfiguracionPoderes.Caldero
local B = ConfiguracionPoderes.Batazo
local Estilo = ConfiguracionInterfaz.Batazo

-- Una pieza de adorno: no choca, no pesa y los rayos no la ven.
local function adorno(nombre: string, forma: Enum.PartType, tamano: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Shape = forma
	p.Size = tamano
	p.Color = color
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	return p
end

local function soldar(a: BasePart, b: BasePart, c0: CFrame)
	local union = Instance.new("Weld")
	union.Part0 = a
	union.Part1 = b
	union.C0 = c0
	union.Parent = b
end

-- ── La gorra del difunto Pupi ──────────────────────────────────────────────────────
-- La pieza de la mulita es una caja invisible (la física); lo que se ve son
-- sus piezas hijas (mula, carreta, conductor). Por eso el brillo tiñe esas
-- piezas hacia el color del momento (y al final les devuelve su color), y una
-- luz del mismo color las ilumina.
type EfectoGorra = {
	colores: { [BasePart]: Color3 },
	luz: PointLight,
	estela: Trail,
	puntos: { Attachment },
	gorra: { BasePart },
}
local gorras: { [BasePart]: EfectoGorra? } = {}

-- Fin de la carreta, detrás de la mulita (enganche + frente + largo de la
-- caja de la carreta, ver ConfiguracionCarreta): ahí sale la estela.
local function colaCarreta(mulita: BasePart): number
	local C = ConfiguracionCarreta
	return C.Enganche.Z + C.Carroceria.Inicio + C.Carroceria.Largo + (mulita.Size.Z / 2 - 3)
end

local function crearGorra(mulita: BasePart): EfectoGorra
	-- La gorra en la cabeza del conductor (si tiene cabeza): copa y visera.
	local partes: { BasePart } = {}
	local conductor = mulita:FindFirstChild("Conductor")
	local cabeza = if conductor ~= nil then conductor:FindFirstChild("Head", true) else nil
	if cabeza ~= nil and cabeza:IsA("BasePart") then
		local ancho = cabeza.Size.X * 1.05
		local copa = adorno("GorraCopa", Enum.PartType.Ball, Vector3.new(ancho, ancho * 0.6, ancho), G.ColorGorra)
		copa.Material = Enum.Material.Fabric
		soldar(cabeza, copa, CFrame.new(0, cabeza.Size.Y * 0.3, 0))
		copa.Parent = mulita
		local visera = adorno("GorraVisera", Enum.PartType.Block, Vector3.new(ancho * 0.8, ancho * 0.08, ancho * 0.5), G.ColorVisera)
		soldar(cabeza, visera, CFrame.new(0, cabeza.Size.Y * 0.22, -ancho * 0.6))
		visera.Parent = mulita
		partes = { copa, visera }
	end
	-- Las piezas que se ven (no las invisibles, ni la gorra, ni el caldero).
	local colores: { [BasePart]: Color3 } = {}
	for _, d in mulita:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and d.Name ~= "GorraCopa" and d.Name ~= "GorraVisera" and d.Name ~= "Caldero" and d.Name ~= "Borde" then
			colores[d] = d.Color
		end
	end
	local luz = Instance.new("PointLight")
	luz.Name = "LuzGorra"
	luz.Range = 14
	luz.Shadows = false
	luz.Parent = mulita
	-- La estela: entre dos puntos en la cola de la carreta, arriba y abajo.
	local cola = colaCarreta(mulita)
	local arriba = Instance.new("Attachment")
	arriba.Position = Vector3.new(0, 1.2, cola)
	arriba.Parent = mulita
	local abajo = Instance.new("Attachment")
	abajo.Position = Vector3.new(0, -1.2, cola)
	abajo.Parent = mulita
	local estela = Instance.new("Trail")
	estela.Attachment0 = arriba
	estela.Attachment1 = abajo
	estela.Lifetime = G.DuracionEstela
	estela.LightEmission = 0.6
	estela.FaceCamera = true
	estela.Parent = mulita
	return { colores = colores, luz = luz, estela = estela, puntos = { arriba, abajo }, gorra = partes }
end

local function quitarGorra(mulita: BasePart)
	local efecto = gorras[mulita]
	if efecto == nil then
		return
	end
	gorras[mulita] = nil
	-- Cada pieza vuelve a su color.
	for parte, color in efecto.colores do
		parte.Color = color
	end
	efecto.luz:Destroy()
	efecto.estela:Destroy()
	for _, punto in efecto.puntos do
		punto:Destroy()
	end
	for _, parte in efecto.gorra do
		parte:Destroy()
	end
end

local function actualizarGorra(mulita: BasePart, ahora: number)
	local hasta = mulita:GetAttribute("ProtegidaHasta")
	if typeof(hasta) ~= "number" or ahora >= hasta then
		quitarGorra(mulita)
		return
	end
	local efecto: EfectoGorra = gorras[mulita] or crearGorra(mulita)
	gorras[mulita] = efecto
	local reducidos = PreferenciasEfectos.reducidos()
	-- El color da una vuelta entera despacio (más despacio con efectos
	-- reducidos). Cambia el tono, nunca el brillo: sin destellos.
	local vuelta = if reducidos then G.VueltaColores * 2 else G.VueltaColores
	local color = Color3.fromHSV((ahora / vuelta) % 1, 0.7, 1)
	-- Al final se apaga de a poco: 1 = brillo entero, 0 = nada.
	local fuerza = math.clamp((hasta - ahora) / G.Apagado, 0, 1)
	for parte, original in efecto.colores do
		parte.Color = original:Lerp(color, G.Brillo * fuerza)
	end
	efecto.luz.Color = color
	efecto.luz.Brightness = 2 * fuerza
	efecto.estela.Enabled = not reducidos
	efecto.estela.Color = ColorSequence.new(color)
	efecto.estela.Transparency = NumberSequence.new(1 - 0.7 * fuerza, 1)
end

-- ── El caldero ───────────────────────────────────────────────────────────────
local calderos: { [BasePart]: BasePart? } = {}

local function quitarCaldero(mulita: BasePart, conPedazos: boolean)
	local pieza = calderos[mulita]
	if pieza == nil then
		return
	end
	calderos[mulita] = nil
	if conPedazos and pieza.Parent ~= nil then
		local centro = pieza.Position
		for _ = 1, 6 do
			local pedazo = adorno("PedazoCaldero", Enum.PartType.Block, Vector3.new(0.7, 0.7, 0.4), K.Color)
			pedazo.Material = Enum.Material.Metal
			pedazo.Anchored = true
			pedazo.CFrame = CFrame.new(centro) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
			pedazo.Parent = Workspace
			local salida = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.3, math.random() - 0.5).Unit * 5
			local volar = TweenService:Create(pedazo, TweenInfo.new(K.DuracionPedazos), {
				CFrame = CFrame.new(centro + salida) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
				Transparency = 1,
			})
			volar:Play()
			volar.Completed:Once(function()
				pedazo:Destroy()
			end)
		end
	end
	pieza:Destroy()
end

local function actualizarCaldero(mulita: BasePart)
	if mulita:GetAttribute("Caldero") ~= true then
		quitarCaldero(mulita, false)
		return
	end
	if calderos[mulita] ~= nil then
		return
	end
	-- Un caldero negro (un cilindro parado), con borde, colgado en la cola
	-- de la carreta: así se ve desde atrás y no tapa la pista.
	local pieza = adorno("Caldero", Enum.PartType.Cylinder, Vector3.new(K.Tamano * 0.8, K.Tamano, K.Tamano), K.Color)
	pieza.Material = Enum.Material.Metal
	soldar(mulita, pieza, CFrame.new(0, 0, colaCarreta(mulita) + K.Tamano * 0.5) * CFrame.Angles(0, 0, math.rad(90)))
	local borde = adorno("Borde", Enum.PartType.Cylinder, Vector3.new(0.25, K.Tamano * 1.15, K.Tamano * 1.15), K.Color)
	borde.Material = Enum.Material.Metal
	soldar(pieza, borde, CFrame.new(K.Tamano * 0.4, 0, 0))
	borde.Parent = pieza
	pieza.Parent = mulita
	calderos[mulita] = pieza
end

-- ── Chispas y polvo ──────────────────────────────────────────────────────────
-- Una pieza invisible en ese punto que suelta todas sus partículas de una vez
-- (:Emit) y se borra cuando ya se apagaron. Nada si el jugador pidió efectos
-- reducidos, en calidad Baja, o si pasa fuera de cámara (nadie lo vería).
local function soltarParticulas(posicion: Vector3, cantidad: number, armar: (ParticleEmitter) -> ())
	if PreferenciasEfectos.reducidos() or not CalidadGrafica.nivel().Particulas then
		return
	end
	if not VistaCamara.seVe(posicion, CalidadGrafica.nivel().DistanciaAnimar) then
		return
	end
	local pieza = adorno("Particulas", Enum.PartType.Block, Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1))
	pieza.Anchored = true
	pieza.Transparency = 1
	pieza.Position = posicion
	pieza.Parent = Workspace
	local emisor = Instance.new("ParticleEmitter")
	emisor.Rate = 0
	armar(emisor)
	emisor.Parent = pieza
	emisor:Emit(cantidad)
	task.delay(emisor.Lifetime.Max + 0.2, function()
		pieza:Destroy()
	end)
end

-- Chispas de metal: rápidas, brillantes, para todos lados y caen.
local function chispasTapa(posicion: Vector3)
	local T = ConfiguracionPoderes.Tapa
	soltarParticulas(posicion, T.Chispas, function(emisor: ParticleEmitter)
		emisor.Color = ColorSequence.new(T.ColorChispas)
		emisor.LightEmission = 1
		emisor.Lifetime = NumberRange.new(0.2, 0.45)
		emisor.Speed = NumberRange.new(12, 24)
		emisor.SpreadAngle = Vector2.new(180, 180)
		emisor.Size = NumberSequence.new(T.TamanoChispa, 0)
		emisor.Acceleration = Vector3.new(0, -40, 0)
	end)
end

-- Polvo del peñón roto: lento, grande y se desvanece.
local function polvoPenon(posicion: Vector3)
	local P = ConfiguracionPoderes.Penon
	soltarParticulas(posicion, P.PolvoRoto, function(emisor: ParticleEmitter)
		emisor.Color = ColorSequence.new(P.ColorPolvo)
		emisor.Lifetime = NumberRange.new(0.4, 0.8)
		emisor.Speed = NumberRange.new(2, 4)
		emisor.SpreadAngle = Vector2.new(60, 60)
		emisor.Size = NumberSequence.new(1, 2.5)
		emisor.Transparency = NumberSequence.new(0.4, 1)
		emisor.EmissionDirection = Enum.NormalId.Bottom
	end)
end

-- ── El aviso del batazo ──────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
pantalla.Name = "AvisoBatazo"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
EscalaInterfaz.aplicar(pantalla)
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local cartel = ElementosInterfaz.crearTexto("Cartel", "", Estilo.TamanoTexto, pantalla)
cartel.AnchorPoint = Vector2.new(0.5, 0.5)
cartel.Position = UDim2.fromScale(0.5, Estilo.Altura)
cartel.Size = UDim2.fromOffset(Estilo.Ancho, Estilo.Alto)
cartel.TextColor3 = Estilo.ColorTexto
cartel.BackgroundColor3 = Estilo.ColorFondo
cartel.BackgroundTransparency = Estilo.TransparenciaFondo
cartel.TextYAlignment = Enum.TextYAlignment.Top
cartel.Visible = false
local esquinas = Instance.new("UICorner")
esquinas.Parent = cartel
local puntos = ElementosInterfaz.crearTexto("Puntos", "", Estilo.TamanoPuntos, cartel)
puntos.AnchorPoint = Vector2.new(0.5, 1)
puntos.Position = UDim2.fromScale(0.5, 1)
puntos.Size = UDim2.new(1, 0, 0.5, 0)
puntos.RichText = true

local golpeBatazo = 0

local function actualizarBatazo(ahora: number)
	if golpeBatazo == 0 then
		return
	end
	if ahora > golpeBatazo + 0.5 then
		golpeBatazo = 0
		cartel.Visible = false
		return
	end
	-- Cuántos golpes sonaron: el primero a "golpe - 2 pausas", el tercero en
	-- "golpe". El tercero va en otro color: ¡ahora!
	local sonados = math.clamp(math.floor((ahora - (golpeBatazo - 2 * B.EntreGolpes)) / B.EntreGolpes) + 1, 0, 3)
	local texto = {}
	for i = 1, 3 do
		if i <= sonados then
			local color = if i == 3 then Estilo.ColorAhora else Estilo.ColorTexto
			table.insert(texto, string.format('<font color="#%s">●</font>', color:ToHex()))
		else
			table.insert(texto, "○")
		end
	end
	puntos.Text = table.concat(texto, "  ")
end

-- ── Avisos del servidor ──────────────────────────────────────────────────────
AvisoEfecto.OnClientEvent:Connect(function(tipo: any, mulita: any, dato: any)
	-- El rebote de la tapa no trae mulita: trae dónde fue (en el tercer dato).
	if tipo == "TapaRebote" and typeof(dato) == "Vector3" then
		chispasTapa(dato)
		return
	end
	if typeof(mulita) ~= "Instance" or not mulita:IsA("BasePart") then
		return
	end
	if tipo == "PenonRoto" then
		-- Aquí "mulita" es el peñón mismo (sigue en su lugar un segundo).
		polvoPenon(mulita.Position)
	elseif tipo == "CalderoRoto" then
		quitarCaldero(mulita, true)
	elseif tipo == "BatazoAviso" and typeof(dato) == "number" then
		if mulita.Name == Mulitas.nombreDe(jugador) then
			golpeBatazo = dato
			cartel.Text = "¡ESQUIVA! " .. Dispositivo.elegir(ConfiguracionAyudas.BotonPoder) .. " en el 3.er golpe"
			cartel.Visible = true
		end
	elseif tipo == "BatazoEsquivado" and mulita.Name == Mulitas.nombreDe(jugador) then
		golpeBatazo = 0
		cartel.Visible = false
	end
end)

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
RunService.RenderStepped:Connect(function()
	local ahora = Reloj.ahora()
	local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	if carpeta ~= nil then
		for _, mulita in carpeta:GetChildren() do
			if mulita:IsA("BasePart") then
				actualizarGorra(mulita, ahora)
				actualizarCaldero(mulita)
			end
		end
	end
	-- Mulitas que ya no están (se fueron o reaparecieron con otra pieza).
	for mulita in gorras do
		if mulita.Parent == nil then
			quitarGorra(mulita)
		end
	end
	for mulita in calderos do
		if mulita.Parent == nil then
			quitarCaldero(mulita, false)
		end
	end
	actualizarBatazo(ahora)
end)
