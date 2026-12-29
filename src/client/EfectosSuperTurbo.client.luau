--!strict
-- EfectosSuperTurbo
-- Lo que se ve en TU pantalla durante el súper turbo:
--   - la pantalla se tiñe de un color que va cambiando de tono DESPACIO
--     (sin destellos: nunca cambia el brillo, y una vuelta de colores tarda
--     varios segundos), con los colores más vivos y más contraste;
--   - bordes arcoíris en los cuatro lados, que van corriendo los colores
--     (el centro queda libre para ver la pista);
--   - el aviso "¡SÚPER TURBO!".
-- (El campo de visión y el vaivén de la cámara los pone CamaraMulita; la
-- música deformada, SonidosCarrera; la estela arcoíris, el servidor.)
-- Con efectos reducidos no hay tinte, ni bordes, ni vaivén: queda el aviso.
-- La opción de reducir efectos está en el menú → OPCIONES (FilasOpciones).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local MiMulita = require(script.Parent.MiMulita)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.SuperTurbo

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- ColorCorrectionEffect: un filtro sobre toda la imagen. Creado por este
-- script, solo existe en esta computadora (los demás no lo ven).
local filtro = Instance.new("ColorCorrectionEffect")
filtro.Name = "SuperTurbo"
filtro.TintColor = Color3.new(1, 1, 1) -- blanco = sin tinte
filtro.Parent = Lighting

-- ── Pantalla ─────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "EfectosSuperTurbo"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Los bordes arcoíris: dos franjas por lado (una fina y fuerte pegada al
-- borde, otra más ancha y suave), cada una con un UIGradient (un degradé de
-- colores) que se recalcula en cada cuadro corriendo los tonos.
-- Van en una pantalla propia, SIN la escala del celular (EscalaInterfaz
-- achicaría las franjas y no llegarían a los bordes), debajo de todo lo demás
-- (DisplayOrder 0) y sobre toda la pantalla, también donde están los botones
-- de Roblox de arriba (IgnoreGuiInset).
local pantallaBordes = Instance.new("ScreenGui")
pantallaBordes.Name = "BordesSuperTurbo"
pantallaBordes.ResetOnSpawn = false
pantallaBordes.DisplayOrder = 0
pantallaBordes.IgnoreGuiInset = true
pantallaBordes.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local degradados: { UIGradient } = {}
local franjas: { Frame } = {}

local function crearFranja(posicion: UDim2, tamano: UDim2, ancla: Vector2, giro: number, transparencia: number)
	local franja = Instance.new("Frame")
	franja.Name = "BordeArcoiris"
	franja.AnchorPoint = ancla
	franja.Position = posicion
	franja.Size = tamano
	franja.BackgroundColor3 = Color3.new(1, 1, 1) -- blanco: el degradé pone el color
	franja.BackgroundTransparency = transparencia
	franja.BorderSizePixel = 0
	franja.Visible = false
	franja.Parent = pantallaBordes
	local degradado = Instance.new("UIGradient")
	-- Rotation 90 = el degradé va de arriba abajo (para las franjas de los
	-- costados).
	degradado.Rotation = giro
	degradado.Parent = franja
	table.insert(franjas, franja)
	table.insert(degradados, degradado)
end

for _, grosor in { { Estilo.GrosorBorde, Estilo.TransparenciaBorde }, { Estilo.GrosorBordeSuave, Estilo.TransparenciaBordeSuave } } do
	local g, t = grosor[1], grosor[2]
	crearFranja(UDim2.fromScale(0, 0), UDim2.fromScale(1, g), Vector2.new(0, 0), 0, t) -- arriba
	crearFranja(UDim2.fromScale(0, 1), UDim2.fromScale(1, g), Vector2.new(0, 1), 180, t) -- abajo
	crearFranja(UDim2.fromScale(0, 0), UDim2.fromScale(g, 1), Vector2.new(0, 0), 90, t) -- izquierda
	crearFranja(UDim2.fromScale(1, 0), UDim2.fromScale(g, 1), Vector2.new(1, 0), 270, t) -- derecha
end

-- Un degradé con los colores del arcoíris, corrido "corrimiento" (0 a 1).
-- Siete puntos alcanzan para que se vea suave.
local function arcoiris(corrimiento: number): ColorSequence
	local puntos: { ColorSequenceKeypoint } = {}
	for i = 0, 6 do
		local lugar = i / 6
		table.insert(puntos, ColorSequenceKeypoint.new(lugar, Color3.fromHSV((lugar + corrimiento) % 1, 1, 1)))
	end
	return ColorSequence.new(puntos)
end

local aviso = ElementosInterfaz.crearTexto("Aviso", "", Estilo.TamanoTextoAviso, pantalla)
aviso.AnchorPoint = Vector2.new(0.5, 0.5)
aviso.Position = UDim2.fromScale(0.5, Estilo.AlturaAviso)
aviso.Size = UDim2.fromOffset(Estilo.AnchoAviso, Estilo.TamanoTextoAviso + 10)
aviso.TextColor3 = Estilo.ColorAviso

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
-- intensidad: 0 = sin tinte, 1 = tinte completo. Sube y baja de a poco
-- (TiempoTransicion), nunca de golpe.
local intensidad = 0

local function actualizar(dt: number)
	local m = mulita
	local hasta = if m ~= nil then m:GetAttribute("SuperTurboHasta") else nil
	local ahora = Reloj.ahora()
	local activo = typeof(hasta) == "number" and ahora < hasta

	aviso.Text = if activo then "¡SÚPER TURBO!" else ""

	local objetivo = if activo and not PreferenciasEfectos.reducidos() then 1 else 0
	local paso = dt / Estilo.TiempoTransicion
	if intensidad < objetivo then
		intensidad = math.min(intensidad + paso, objetivo)
	else
		intensidad = math.max(intensidad - paso, objetivo)
	end

	if intensidad <= 0 then
		filtro.TintColor = Color3.new(1, 1, 1)
		filtro.Saturation = 0
		filtro.Contrast = 0
		for _, franja in franjas do
			franja.Visible = false
		end
		return
	end
	filtro.Saturation = Estilo.SaturacionExtra * intensidad
	filtro.Contrast = Estilo.ContrasteExtra * intensidad
	-- Los bordes aparecen con la misma intensidad (más transparentes al
	-- principio y al final) y corren los colores una vuelta cada PeriodoBorde.
	local colores = arcoiris((ahora / Estilo.PeriodoBorde) % 1)
	for indice, franja in franjas do
		franja.Visible = true
		local base = if indice <= 4 then Estilo.TransparenciaBorde else Estilo.TransparenciaBordeSuave
		franja.BackgroundTransparency = 1 - (1 - base) * intensidad
		degradados[indice].Color = colores
	end
	-- Tono que da una vuelta cada PeriodoColor segundos; el brillo queda en 1.
	-- (Es la misma cuenta que ReglasSuperTurbo.tono, que está probada; aquí se
	-- repite porque el cliente no puede usar módulos del servidor.)
	local tono = (ahora / Estilo.PeriodoColor) % 1
	local color = Color3.fromHSV(tono, 1, 1)
	filtro.TintColor = Color3.new(1, 1, 1):Lerp(color, Estilo.Saturacion * intensidad)
end
RunService.RenderStepped:Connect(actualizar)
