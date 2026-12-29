--!strict
-- PiqueCliente
-- Lo que se ve cuando una mula mete el pique (la carga llena de galopes;
-- la decide el servidor en ControlGalope y la publica en la mulita con
-- PiqueHasta, PiqueCarga y PiquePelero). Este script solo dibuja:
--   - En TU pantalla, cuando lo metes tú: el cartel recortado "¡METIÓ EL
--     PIQUE!" en el tercio de arriba (1,2 s), un envión corto de la cámara
--     y, si todos los galopes de la carga fueron perfectos, "¡DEJÓ EL
--     PELERO!" con pelos que salen volando. (El sonido lo pone
--     SonidosCarrera; el medidor de 4 segmentos, Velocimetro.)
--   - En el mundo, en TODAS las mulas con el pique activo: chispas rojas de
--     los cascos (un solo emisor por mula) y la crin echada para atrás. Las
--     chispas se apagan de a poco los últimos segundos.
--   - Sobre la mula de OTRO que lo mete: un "¡PIQUE!" chico 1,2 s. A los
--     demás nunca se les pone un cartel en la pantalla.
-- Con efectos reducidos: el cartel sin sacudida ni envión, sin pelos y con
-- pocas chispas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local EstiloRecortes = require(script.Parent.EstiloRecortes)
local EtiquetaInclinada = require(script.Parent.EtiquetaInclinada)
local MiMulita = require(script.Parent.MiMulita)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local SacudidaCamara = require(script.Parent.SacudidaCamara)
local TituloRecortado = require(script.Parent.TituloRecortado)

local Estilo = ConfiguracionInterfaz.Pique
local Marca = ConfiguracionInterfaz.MarcaCabeza
local Pata = ConfiguracionMulitas.Piezas.Pata
local Colores = EstiloRecortes.Colores
local jugador = Players.LocalPlayer

local miMulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	miMulita = nueva
end)

-- ── La pantalla del cartel ───────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Pique"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local marcoCartel = Instance.new("Frame")
marcoCartel.Name = "Cartel"
marcoCartel.BackgroundTransparency = 1
marcoCartel.Size = UDim2.fromScale(1, 1)
marcoCartel.Parent = pantalla

-- Los pelos de "¡DEJÓ EL PELERO!" (se crean una vez y se reusan).
local pelos: { Frame } = {}
for i = 1, Estilo.Pelos do
	local pelo = Instance.new("Frame")
	pelo.Name = "Pelo" .. i
	pelo.AnchorPoint = Vector2.new(0.5, 0.5)
	pelo.Size = UDim2.fromOffset(3, 18)
	pelo.BackgroundColor3 = Estilo.ColorPelo
	pelo.BorderSizePixel = 0
	pelo.ZIndex = 30
	pelo.Visible = false
	pelo.Parent = marcoCartel
	table.insert(pelos, pelo)
end

-- Salen volando desde el cartel para todos lados, girando, y caen.
local function soltarPelos()
	local azar = Random.new()
	for _, pelo in pelos do
		pelo.Visible = true
		pelo.Position = UDim2.fromScale(0.5 + azar:NextNumber(-0.12, 0.12), Estilo.AlturaCartel)
		pelo.Rotation = azar:NextNumber(-30, 30)
		local angulo = azar:NextNumber(0, 2 * math.pi)
		local lejos = azar:NextNumber(0.12, 0.3)
		local destino = UDim2.fromScale(pelo.Position.X.Scale + math.cos(angulo) * lejos, Estilo.AlturaCartel + math.sin(angulo) * lejos * 0.8 + 0.15)
		local vuelo = TweenService:Create(pelo, TweenInfo.new(azar:NextNumber(0.6, 1.1), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = destino,
			Rotation = pelo.Rotation + azar:NextNumber(-270, 270),
			BackgroundTransparency = 1,
		})
		pelo.BackgroundTransparency = 0
		vuelo.Completed:Once(function()
			pelo.Visible = false
		end)
		vuelo:Play()
	end
end

local cartel: TituloRecortado.Titulo? = nil
local cartelHasta = 0

local function mostrarCartel(pelero: boolean)
	local viejo = cartel
	if viejo ~= nil then
		viejo.destruir()
	end
	local texto = if pelero then Estilo.TextoPelero else Estilo.TextoCartel
	local t = TituloRecortado.crear(texto, Estilo.AltoCartel, marcoCartel)
	t.marco.AnchorPoint = Vector2.new(0.5, 0.5)
	t.marco.Position = UDim2.fromScale(0.5, Estilo.AlturaCartel)
	t.marco.ZIndex = 20
	-- Si no entra a lo ancho (celular), se achica entero.
	local escala = Instance.new("UIScale")
	local ancho = pantalla.AbsoluteSize.X / math.max(EscalaInterfaz.valor(), 0.01)
	escala.Scale = math.min(1, ancho * 0.9 / math.max(t.ancho, 1))
	escala.Parent = t.marco
	cartel = t
	cartelHasta = os.clock() + Estilo.DuracionCartel
	if PreferenciasEfectos.reducidos() then
		t.mostrar()
		return
	end
	-- Las letras caen rápido: tienen que estar todas antes de la mitad.
	local T = ConfiguracionRecortes.Titulo
	local letras = math.max((utf8.len(texto) or 1) - 1, 1)
	local cada = math.min(T.EntreLetras, math.max(Estilo.DuracionCartel / 2 - T.DuracionCaida, 0) / letras)
	t.esconder()
	local dura = t.caer(cada)
	task.delay(dura, function()
		if cartel == t then
			EstiloRecortes.sacudir(t.marco)
		end
	end)
	SacudidaCamara.empujar(Estilo.Empujon, Estilo.DuracionEmpujon)
	if pelero then
		soltarPelos()
	end
end

-- ── El "¡PIQUE!" chico sobre la mula de otro ─────────────────────────────────
local function marcarOtro(mulita: BasePart)
	local carteles = Instance.new("BillboardGui")
	carteles.Name = "MarcaPique"
	carteles.Size = UDim2.fromScale(Marca.Ancho, Marca.Alto)
	carteles.StudsOffset = Vector3.new(0, Marca.Altura, 0)
	carteles.MaxDistance = Marca.DistanciaMaxima
	carteles.LightInfluence = 0
	carteles.Adornee = mulita
	local etiqueta = EtiquetaInclinada.crear("¡PIQUE!", { fondo = Colores.Rojo, escala = Vector2.new(0.92, 0.85), giro = -4, grito = true }, carteles)
	etiqueta.soporte.Position = UDim2.fromScale(0.04, 0.05)
	carteles.Parent = pantalla
	task.delay(Estilo.DuracionMarca, function()
		carteles:Destroy()
	end)
end

-- ── Chispas y crin (en el mundo, en todas las mulas) ─────────────────────────
type Crin = { parte: BasePart, union: WeldConstraint?, soldadura: Weld, base: CFrame }
type Efecto = { mulita: BasePart, pieza: Part, emisor: ParticleEmitter, crines: { Crin } }

local efectos: { [BasePart]: Efecto } = {}
-- La última activación vista de cada piloto (por el nombre de su mulita, no
-- por la pieza): si la mulita se vuelve a crear con el pique activo, no se
-- repite el cartel.
local ultimoHasta: { [string]: number } = {}

local function crearEfecto(mulita: BasePart): Efecto
	local aspecto = mulita:FindFirstChild("Aspecto")
	local cuerpo = aspecto and aspecto:FindFirstChild("Cuerpo")
	local base: BasePart = if cuerpo ~= nil and cuerpo:IsA("BasePart") then cuerpo else mulita
	-- Una pieza invisible a la altura de los cascos que cubre las 4 patas:
	-- el emisor (con forma de caja) tira chispas desde toda ella.
	local pieza = Instance.new("Part")
	pieza.Name = "ChispasPique"
	pieza.Transparency = 1
	pieza.CanCollide = false
	pieza.CanQuery = false
	pieza.CanTouch = false
	pieza.Massless = true
	pieza.CastShadow = false
	pieza.Size = Vector3.new(Pata.X * 2 + Pata.Casco.Tamano.X, 0.2, Pata.ZAtras - Pata.ZAdelante + Pata.Casco.Tamano.Z)
	pieza.CFrame = base.CFrame * CFrame.new(0, Pata.Casco.Y - Pata.Casco.Tamano.Y / 2, (Pata.ZAdelante + Pata.ZAtras) / 2)
	local union = Instance.new("WeldConstraint")
	union.Part0 = base
	union.Part1 = pieza
	union.Parent = pieza
	local emisor = Instance.new("ParticleEmitter")
	emisor.Name = "Chispas"
	emisor.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emisor.Color = ColorSequence.new(Estilo.ColorChispa, Color3.fromRGB(255, 170, 60))
	emisor.LightEmission = 1
	emisor.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	emisor.Lifetime = NumberRange.new(0.25, 0.45)
	emisor.Speed = NumberRange.new(5, 9)
	emisor.SpreadAngle = Vector2.new(50, 50)
	emisor.Acceleration = Vector3.new(0, -30, 0)
	emisor.Shape = Enum.ParticleEmitterShape.Box
	emisor.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emisor.EmissionDirection = Enum.NormalId.Top
	emisor.Rate = 0
	emisor.Parent = pieza
	pieza.Parent = mulita

	-- La crin (y el mechón de la frente): cambia su soldadura fija por una
	-- que este script puede inclinar, solo en esta pantalla. Al terminar
	-- se deja todo como estaba.
	local crines: { Crin } = {}
	if aspecto ~= nil and base ~= mulita then
		for _, parte in aspecto:GetChildren() do
			if parte:IsA("BasePart") and (parte.Name == "Crin" or parte.Name == "Mechon") then
				local fija = parte:FindFirstChildOfClass("WeldConstraint")
				local soldadura = Instance.new("Weld")
				soldadura.Name = "CrinPique"
				soldadura.Part0 = base
				soldadura.Part1 = parte
				local relativa = base.CFrame:ToObjectSpace(parte.CFrame)
				soldadura.C0 = relativa
				if fija ~= nil then
					fija.Enabled = false
				end
				soldadura.Parent = parte
				table.insert(crines, { parte = parte, union = fija, soldadura = soldadura, base = relativa })
			end
		end
	end
	return { mulita = mulita, pieza = pieza, emisor = emisor, crines = crines }
end

local function quitarEfecto(efecto: Efecto)
	efecto.pieza:Destroy()
	for _, c in efecto.crines do
		c.soldadura:Destroy()
		local fija = c.union
		if fija ~= nil then
			fija.Enabled = true
		end
	end
	efectos[efecto.mulita] = nil
end

local function actualizarEfecto(efecto: Efecto, hasta: number, ahora: number)
	local reducidos = PreferenciasEfectos.reducidos()
	-- Los últimos ApagarUltimos segundos, cada vez menos chispas.
	local queda = math.clamp((hasta - ahora) / Estilo.ApagarUltimos, 0, 1)
	efecto.emisor.Rate = (if reducidos then Estilo.ChispasReducidas else Estilo.ChispasPorSegundo) * queda
	local flameo = if reducidos then 0 else Estilo.FlameoCrin * math.sin(ahora * Estilo.RitmoFlameo * 2 * math.pi)
	-- Girar sobre X en positivo echa para atrás lo que apunta arriba.
	local giro = CFrame.Angles(math.rad((Estilo.CrinAtras + flameo) * queda), 0, 0)
	for _, c in efecto.crines do
		c.soldadura.C0 = c.base * giro
	end
end

local function alActivarse(mulita: BasePart)
	if mulita == miMulita then
		mostrarCartel(mulita:GetAttribute("PiquePelero") == true)
	else
		marcarOtro(mulita)
	end
end

RunService.RenderStepped:Connect(function()
	local ahora = Reloj.ahora()
	-- El cartel se va a los DuracionCartel segundos.
	local t = cartel
	if t ~= nil and os.clock() > cartelHasta then
		cartel = nil
		t.destruir()
	end
	-- Mulitas que ya no están (terminó la carrera, se volvió a crear).
	for mulita, efecto in efectos do
		if mulita.Parent == nil then
			quitarEfecto(efecto)
		end
	end
	local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	if carpeta == nil then
		return
	end
	for _, mulita in carpeta:GetChildren() do
		if not mulita:IsA("BasePart") then
			continue
		end
		local hasta = mulita:GetAttribute("PiqueHasta")
		local efecto = efectos[mulita]
		if typeof(hasta) == "number" and ahora < hasta then
			if ultimoHasta[mulita.Name] ~= hasta then
				ultimoHasta[mulita.Name] = hasta
				alActivarse(mulita)
			end
			if efecto == nil then
				efecto = crearEfecto(mulita)
				efectos[mulita] = efecto
			end
			actualizarEfecto(efecto :: Efecto, hasta, ahora)
		elseif efecto ~= nil then
			quitarEfecto(efecto)
		end
	end
end)
