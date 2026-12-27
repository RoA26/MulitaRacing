--!strict
-- Velocimetro
-- Dos partes:
--   1. Un anillo de rayitas en el suelo, alrededor de TU mulita, que se
--      encienden según la velocidad. Es una herradura abierta hacia adelante,
--      para no dibujar nunca sobre el camino que viene. Reacciona:
--        - a la velocidad: cuántas rayitas se encienden;
--        - al galope (turbo): las rayitas de más allá de la máxima se pintan de
--          naranja y el anillo se agranda un poco;
--        - al súper turbo: se agranda más y lo recorren los colores del
--          arcoíris, despacio (sin destellos; quieto con efectos reducidos).
--   2. Un cartel chico abajo al centro con el número. La barra de estamina
--      (GalopeCliente) va dentro del mismo cartel.
-- El anillo es una sola pieza invisible con un dibujo (SurfaceGui) en su cara
-- de arriba. La crea este script, así que solo existe en esta computadora: los
-- demás jugadores no ven tu anillo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local MiMulita = require(script.Parent.MiMulita)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local Estilo = ConfiguracionInterfaz.Velocimetro
local Anillo = Estilo.Anillo
local Manejo = ConfiguracionMulita.Manejo

-- Velocidad que llena todo el anillo: la máxima con un galope perfecto.
-- La calculamos en vez de escribirla, para que siga bien si cambian esos números.
local velocidadTope = Manejo.VelocidadMaxima + ConfiguracionMulita.Galope.Perfecto.VelocidadExtra

local mulita: BasePart? = nil
local rayo = RaycastParams.new()
rayo.FilterType = Enum.RaycastFilterType.Exclude
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
	-- El rayo que busca el suelo no debe chocar con la propia mulita (ni con
	-- su modelo, que va adentro).
	rayo.FilterDescendantsInstances = { nueva }
end)

-- ── El cartel de la pantalla ─────────────────────────────────────────────────

local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Velocimetro"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Velocimetro

local fondo = Instance.new("Frame")
fondo.Name = "Fondo"
fondo.AnchorPoint = Vector2.new(0.5, 0.5)
fondo.Position = UDim2.new(0.5, 0, 1, -Estilo.CentroDesdeAbajo)
fondo.Size = UDim2.fromOffset(Estilo.AnchoFondo, Estilo.AltoFondo)
fondo.BackgroundColor3 = Estilo.ColorFondo
fondo.BackgroundTransparency = Estilo.TransparenciaFondo
fondo.BorderSizePixel = 0
fondo.Parent = pantalla
local esquinas = Instance.new("UICorner")
esquinas.CornerRadius = UDim.new(0.3, 0)
esquinas.Parent = fondo

local textoVelocidad = Instance.new("TextLabel")
textoVelocidad.Name = "Velocidad"
textoVelocidad.AnchorPoint = Vector2.new(0.5, 0.5)
textoVelocidad.Position = UDim2.new(0.5, 0, 1, -Estilo.CentroDesdeAbajo + Estilo.DesplazamientoTexto)
textoVelocidad.Size = UDim2.fromOffset(Estilo.AnchoFondo, Estilo.AltoTextoVelocidad)
textoVelocidad.BackgroundTransparency = 1
textoVelocidad.Font = Enum.Font.GothamBold
textoVelocidad.TextSize = Estilo.TamanoTextoVelocidad
textoVelocidad.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
textoVelocidad.Text = "0"
textoVelocidad.Parent = pantalla

pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- ── El anillo del suelo ──────────────────────────────────────────────────────

-- El lado del dibujo es el del anillo más grande, para que entre siempre; el
-- tamaño real se cambia con Size (en studs) y el dibujo se estira con él.
local ladoMaximo = (Anillo.RadioSuperTurbo + Anillo.LargoSegmento) * 2

local pieza = Instance.new("Part")
pieza.Name = "AnilloVelocidad"
pieza.Anchored = true
-- Ni choca, ni la tocan los rayos, ni dispara Touched: es solo un dibujo.
pieza.CanCollide = false
pieza.CanQuery = false
pieza.CanTouch = false
pieza.CastShadow = false
pieza.Transparency = 1
pieza.Size = Vector3.new(ladoMaximo, 0.05, ladoMaximo)

-- SurfaceGui: una interfaz pegada a una cara de una pieza del mundo.
local dibujo = Instance.new("SurfaceGui")
dibujo.Name = "Dibujo"
dibujo.Face = Enum.NormalId.Top
-- PixelsPerStud: el dibujo tiene tantos puntos por stud de la pieza.
dibujo.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
dibujo.PixelsPerStud = Anillo.PixelesPorStud
-- Sin luz de la pista: el anillo se ve igual de noche (Volcán) que de día.
dibujo.LightInfluence = 0
dibujo.Parent = pieza

-- Las rayitas, repartidas en un arco. Se piensan con el ángulo 0 en la cola
-- de la mulita y ±180° adelante (donde queda el hueco). En el dibujo de la
-- cara de arriba (visto en Studio), el borde de arriba del dibujo queda a la
-- IZQUIERDA de la mulita y el de la derecha, ADELANTE; por eso cada ángulo se
-- pasa al dibujo con "-angulo - 90" (el signo menos hace que se enciendan
-- desde adelante a la izquierda, por detrás, hasta adelante a la derecha).
local centro = ladoMaximo / 2 * Anillo.PixelesPorStud
local segmentos: { Frame } = {}
local angulos: { number } = {}
for i = 0, Anillo.Segmentos - 1 do
	local angulo = -Anillo.AnguloTotal / 2 + i * Anillo.AnguloTotal / (Anillo.Segmentos - 1)
	local anguloDibujo = -angulo - 90
	local rayita = Instance.new("Frame")
	rayita.Name = "Segmento" .. i
	rayita.AnchorPoint = Vector2.new(0.5, 0.5)
	rayita.Size = UDim2.fromOffset(Anillo.AnchoSegmento * Anillo.PixelesPorStud, Anillo.LargoSegmento * Anillo.PixelesPorStud)
	-- Rotation gira el marco (en grados) para que cada rayita apunte al centro.
	rayita.Rotation = anguloDibujo
	rayita.BackgroundColor3 = Estilo.ColorApagado
	rayita.BorderSizePixel = 0
	rayita.Parent = dibujo
	table.insert(segmentos, rayita)
	table.insert(angulos, anguloDibujo)
end

-- Coloca las rayitas en un círculo del radio dado (en studs).
local function ubicarRayitas(radio: number)
	local radioPixeles = radio * Anillo.PixelesPorStud
	for indice, rayita in segmentos do
		local radianes = math.rad(angulos[indice])
		-- En el dibujo, Y crece hacia abajo: por eso "arriba" es -cos.
		rayita.Position = UDim2.fromOffset(centro + math.sin(radianes) * radioPixeles, centro - math.cos(radianes) * radioPixeles)
	end
end
ubicarRayitas(Anillo.Radio)

-- La pieza va en la cámara: así queda fuera de la carpeta de mulitas y de la
-- pista, y ningún otro script la encuentra por error.
pieza.Parent = Workspace.CurrentCamera

-- ── Cada cuadro ──────────────────────────────────────────────────────────────

local radioActual = Anillo.Radio

local function activo(m: BasePart, atributo: string, ahora: number): boolean
	local hasta = m:GetAttribute(atributo)
	return typeof(hasta) == "number" and ahora < hasta
end

-- Pone el anillo en el suelo debajo de la mulita, mirando hacia donde mira
-- ella. Si no hay suelo cerca (salto, golpe), lo deja a la altura de sus patas.
local function ubicarAnillo(m: BasePart)
	local abajo = -m.Size.Y / 2
	-- El centro del carromula, no el de la mulita (ver Anillo.CentroAtras).
	local desde = (m.CFrame * CFrame.new(0, 0, Anillo.CentroAtras)).Position
	local resultado = Workspace:Raycast(desde, Vector3.new(0, -Anillo.LargoRayo, 0), rayo)
	local posicion: Vector3
	local normal: Vector3
	if resultado ~= nil then
		posicion = resultado.Position
		normal = resultado.Normal
	else
		posicion = desde + Vector3.new(0, abajo, 0)
		normal = Vector3.yAxis
	end
	-- La mirada de la mulita, apoyada sobre el suelo (sin la parte que lo
	-- atraviesa), para que el anillo se incline con la pendiente.
	local mirada = m.CFrame.LookVector
	local adelante = mirada - normal * mirada:Dot(normal)
	if adelante.Magnitude < 0.01 then
		return
	end
	adelante = adelante.Unit
	local derecha = adelante:Cross(normal)
	-- fromMatrix arma la orientación con los ejes X (derecha) e Y (arriba);
	-- el adelante de la pieza (-Z) queda hacia donde mira la mulita.
	pieza.CFrame = CFrame.fromMatrix(posicion + normal * Anillo.AlturaSobreSuelo, derecha, normal)
end

RunService.RenderStepped:Connect(function(dt: number)
	local m = mulita
	if m == nil or m.Parent == nil then
		pieza.Parent = nil
		textoVelocidad.Text = "0"
		return
	end
	pieza.Parent = Workspace.CurrentCamera

	local v = m.AssemblyLinearVelocity
	local velocidad = Vector3.new(v.X, 0, v.Z).Magnitude
	textoVelocidad.Text = tostring(math.floor(velocidad))

	local ahora = Reloj.ahora()
	local superTurbo = activo(m, "SuperTurboHasta", ahora)
	local turbo = superTurbo or activo(m, "TurboHasta", ahora)
	local reducidos = PreferenciasEfectos.reducidos()

	-- El radio se acerca de a poco al que corresponde (nunca de golpe).
	local radioObjetivo = if superTurbo then Anillo.RadioSuperTurbo elseif turbo then Anillo.RadioTurbo else Anillo.Radio
	if reducidos then
		radioObjetivo = Anillo.Radio
	end
	if radioActual ~= radioObjetivo then
		local paso = (Anillo.RadioSuperTurbo - Anillo.Radio) * dt / Anillo.TiempoTransicion
		if radioActual < radioObjetivo then
			radioActual = math.min(radioActual + paso, radioObjetivo)
		else
			radioActual = math.max(radioActual - paso, radioObjetivo)
		end
		ubicarRayitas(radioActual)
	end

	-- Cuántas rayitas encender (redondeando al más cercano).
	local encendidas = math.floor(math.min(velocidad / velocidadTope, 1) * #segmentos + 0.5)
	-- El arcoíris corre por el anillo: cada rayita, un tono corrido, y todo el
	-- anillo da una vuelta de colores cada PeriodoArcoiris segundos.
	local corrimiento = if reducidos then 0 else (ahora / Anillo.PeriodoArcoiris) % 1
	for indice, rayita in segmentos do
		local velocidadRayita = indice / #segmentos * velocidadTope
		if indice > encendidas then
			rayita.BackgroundColor3 = Estilo.ColorApagado
			rayita.BackgroundTransparency = Anillo.TransparenciaApagado
		else
			rayita.BackgroundTransparency = 0
			if superTurbo then
				rayita.BackgroundColor3 = Color3.fromHSV((indice / #segmentos + corrimiento) % 1, 0.9, 1)
			elseif velocidadRayita > Manejo.VelocidadMaxima then
				rayita.BackgroundColor3 = Estilo.ColorTurbo
			else
				rayita.BackgroundColor3 = Estilo.ColorNormal
			end
		end
	end

	ubicarAnillo(m)
end)
