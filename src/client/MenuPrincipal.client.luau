--!strict
-- MenuPrincipal
-- El menú de recortes: lo primero que ves al entrar al juego (se abre solo,
-- antes de que se vea el corral) y adonde vuelves desde el lobby con el botón
-- MENÚ (arriba a la izquierda), la tecla M o el botón Select del mando.
-- Mientras está abierto tu mulita no se mueve y no corres ninguna carrera
-- (el servidor sabe que estás en el menú: atributo "Lugar").
--
-- Las opciones:
--   - IR A LA PISTA: cierra el menú y vas al corral, donde te apuntas a la
--     próxima carrera (la primera vez empieza la práctica);
--   - MI MULA: elegir la mulita;
--   - TIENDA y MISIONES: abren esos paneles encima del menú;
--   - OPCIONES: las filas de FilasOpciones (también "Cuadros por segundo" y
--     "Práctica: repetir"; ya no hay panel de Opciones aparte).
-- Volver al menú estando apuntado te saca de la próxima carrera (con un
-- aviso corto). Se abre también mientras otros corren: depende de "no estoy
-- corriendo" (MiLugar), no de la fase de la partida.
--
-- Cómo se ve:
--   - a la izquierda, una mancha negra de borde quebrado con las opciones,
--     grandes, blancas, cada una con su giro; la elegida crece, se pone roja
--     y tiene detrás un recorte blanco con sombra roja que se desliza;
--   - a la derecha, un dibujo 3D por opción (una carreta galopando, tu mula,
--     una bolsa de monedas, una copa con orejas de mula y una rueda de
--     carreta), todos en una sola
--     ViewportFrame; el viejo sale y el nuevo entra desde el lado hacia el que
--     te moviste, y el fondo cambia entre rojo y blanco;
--   - al entrar a una opción, la mancha de TransicionMancha cruza la
--     pantalla, el título cae en letras recortadas y la lista entra
--     escalonada. VOLVER está siempre visible (abajo a la izquierda).
--
-- Se maneja con teclado (flechas o W/S, Enter, Retroceso), mando (cruceta,
-- A, B), mouse (pasar por encima elige, clic entra) y toque. Las filas miden
-- al menos AltoMinimo puntos, para que el dedo acierte.
--
-- Rendimiento: todo se crea una vez y se reusa. Cerrado, la pantalla queda
-- apagada (Enabled = false) y no corre ninguna animación.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local Formato = require(ReplicatedStorage.Compartido.Formato)
local EstiloRecortes = require(script.Parent.EstiloRecortes)
local FilasOpciones = require(script.Parent.FilasOpciones)
local MiLugar = require(script.Parent.MiLugar)
local MiMulita = require(script.Parent.MiMulita)
local TituloRecortado = require(script.Parent.TituloRecortado)
local TransicionMancha = require(script.Parent.TransicionMancha)
local VistaAvatar = require(script.Parent.VistaAvatar)

local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local AccionSala = Remotos:WaitForChild("AccionSala") :: RemoteEvent
local ElegirMulita = Remotos:WaitForChild("ElegirMulita") :: RemoteEvent

local jugador = Players.LocalPlayer
local Estilo = ConfiguracionInterfaz.Menu
local Colores = EstiloRecortes.Colores
local R = ConfiguracionRecortes

-- Una fila de una lista: qué dice (se vuelve a preguntar cuando algo
-- cambia) y qué hace al elegirla.
type Item = {
	texto: () -> string,
	alTocar: () -> (),
}

local mayusculas = Formato.mayusculas

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- ═════════════════════════════════════════════════════════════════════════════
-- La pantalla
-- ═════════════════════════════════════════════════════════════════════════════

local pantalla = Instance.new("ScreenGui")
pantalla.Name = "Menu"
pantalla.ResetOnSpawn = false
-- Tapa toda la pantalla (también detrás de la barra de Roblox).
pantalla.IgnoreGuiInset = true
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Menu
-- Cada hijo se dibuja encima de su padre (si no, la mancha, con su ZIndex,
-- taparía las cajas del título y el cursor).
pantalla.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- Apagada mientras el menú está cerrado: no se dibuja ni se actualiza.
pantalla.Enabled = false

-- El fondo, que cambia entre rojo y blanco según la opción.
local fondo = Instance.new("Frame")
fondo.Name = "Fondo"
fondo.Size = UDim2.fromScale(1, 1)
fondo.BackgroundColor3 = Colores.Rojo
fondo.BorderSizePixel = 0
fondo.Parent = pantalla

-- La ventana 3D de la derecha: una sola para los cuatro dibujos.
local vista = Instance.new("ViewportFrame")
vista.Name = "Dibujos"
vista.AnchorPoint = Vector2.new(1, 0)
vista.Position = UDim2.fromScale(1, 0)
vista.Size = UDim2.fromScale(1 - Estilo.AnchoMancha + 0.04, 1)
vista.BackgroundTransparency = 1
vista.Ambient = Color3.fromRGB(150, 150, 150)
vista.LightColor = Color3.new(1, 1, 1)
vista.LightDirection = Vector3.new(-1, -1.5, -1)
vista.ZIndex = 2
vista.Parent = pantalla
local camara = Instance.new("Camera")
camara.FieldOfView = 40
camara.CFrame = CFrame.lookAt(Vector3.new(0, 3, 15), Vector3.new(0, 0.6, 0))
camara.Parent = vista
vista.CurrentCamera = camara

-- La mancha negra: un marco grande y torcido que sale por arriba, abajo y
-- la izquierda, con "dientes" (cuadrados girados) en su borde derecho para
-- que no sea una línea recta. Los dientes son hijos de la mancha: giran con
-- ella. Sin imágenes ni recortes.
local mancha = Instance.new("Frame")
mancha.Name = "Mancha"
mancha.AnchorPoint = Vector2.new(1, 0.5)
mancha.Position = UDim2.fromScale(Estilo.AnchoMancha, 0.5)
mancha.Size = UDim2.fromScale(Estilo.AnchoMancha + 0.3, 1.6)
mancha.Rotation = Estilo.GiroMancha
mancha.BackgroundColor3 = Colores.Negro
mancha.BorderSizePixel = 0
mancha.ZIndex = 3
mancha.Parent = pantalla
do
	local azar = Random.new(28)
	for i = 1, Estilo.Dientes do
		local diente = Instance.new("Frame")
		diente.Name = "Diente" .. i
		diente.AnchorPoint = Vector2.new(0.5, 0.5)
		-- Repartidos en la parte que se ve (el 20 % al 80 % del alto).
		diente.Position = UDim2.new(1, azar:NextInteger(-6, 10), 0.2 + 0.6 * (i - 0.5) / Estilo.Dientes, 0)
		local lado = azar:NextNumber(0.035, 0.06)
		diente.Size = UDim2.fromScale(lado, lado)
		-- Los dos lados miden lo mismo, medidos con el alto de la mancha.
		diente.SizeConstraint = Enum.SizeConstraint.RelativeYY
		diente.Rotation = azar:NextNumber(20, 70)
		diente.BackgroundColor3 = Colores.Negro
		diente.BorderSizePixel = 0
		diente.ZIndex = 3
		diente.Parent = mancha
	end
end

-- La lista: un marco que se desplaza (ScrollingFrame) por si las filas no
-- entran (un celular con muchas opciones). Las filas no se tuercen tanto
-- como para que el borde las corte.
local lista = Instance.new("ScrollingFrame")
lista.Name = "Lista"
lista.Position = UDim2.fromScale(0.035, 0.24)
lista.Size = UDim2.fromScale(Estilo.AnchoMancha - 0.08, 0.62)
lista.BackgroundTransparency = 1
lista.BorderSizePixel = 0
lista.ScrollBarThickness = 6
lista.ScrollBarImageColor3 = Colores.Blanco
lista.ScrollingDirection = Enum.ScrollingDirection.Y
lista.ElasticBehavior = Enum.ElasticBehavior.Never
lista.ZIndex = 5
lista.Parent = pantalla

-- El recorte que marca la opción elegida: blanco con sombra roja.
local cursor = EstiloRecortes.recorte("Cursor", Colores.Blanco, UDim2.fromOffset(100, 40), lista, false)
cursor.sombra.BackgroundColor3 = Colores.Rojo
cursor.soporte.ZIndex = 5
cursor.sombra.ZIndex = 5
cursor.cara.ZIndex = 6

-- Las filas: se crean una vez (las que necesita la lista más larga) y se
-- reusan en todas las pantallas.
type Fila = {
	boton: TextButton,
	texto: TextLabel,
	escala: UIScale,
}
local filas: { Fila } = {}
local MAXIMO_FILAS = math.max(#FilasOpciones.lista, #ConfiguracionMulitas.Orden, 5)

local seleccionar: (indice: number, conMouse: boolean?) -> ()
local elegir: (indice: number) -> ()
local ajustarTitulo: () -> ()

for i = 1, MAXIMO_FILAS do
	local boton = Instance.new("TextButton")
	boton.Name = "Fila" .. i
	boton.Text = ""
	boton.BackgroundTransparency = 1
	boton.AutoButtonColor = false
	-- La selección la llevamos nosotros (cursor de recorte), no Roblox.
	boton.Selectable = false
	boton.Rotation = Estilo.Giros[(i - 1) % #Estilo.Giros + 1]
	boton.ZIndex = 7
	boton.Visible = false
	boton.Parent = lista
	local texto = EstiloRecortes.texto("Texto", "", Colores.Blanco, boton)
	texto.TextXAlignment = Enum.TextXAlignment.Left
	-- Un tope para el tamaño de la letra (se ajusta al alto de la fila):
	-- así todas las filas tienen la misma letra, salvo las que no entran.
	local tope = Instance.new("UITextSizeConstraint")
	tope.Parent = texto
	texto.Position = UDim2.fromScale(0.05, 0.08)
	texto.Size = UDim2.fromScale(0.9, 0.84)
	texto.ZIndex = 8
	local escala = Instance.new("UIScale")
	escala.Parent = texto
	boton.MouseEnter:Connect(function()
		seleccionar(i, true)
	end)
	boton.Activated:Connect(function()
		elegir(i)
	end)
	table.insert(filas, { boton = boton, texto = texto, escala = escala })
end

-- VOLVER, siempre visible abajo a la izquierda.
local volver = Instance.new("TextButton")
volver.Name = "Volver"
volver.Text = ""
volver.BackgroundTransparency = 1
volver.AutoButtonColor = false
volver.Selectable = false
volver.AnchorPoint = Vector2.new(0, 1)
volver.Position = UDim2.new(0.035, 0, 1, -16)
volver.Size = UDim2.fromScale(0.15, 0.08)
volver.Rotation = -3
volver.ZIndex = 9
volver.Parent = pantalla
do
	local limite = Instance.new("UISizeConstraint")
	-- Nunca más chico que un dedo.
	limite.MinSize = Vector2.new(120, Estilo.AltoMinimo)
	limite.Parent = volver
	local r = EstiloRecortes.recorte("Recorte", Colores.Rojo, UDim2.fromScale(1, 1), volver)
	r.soporte.ZIndex = 9
	r.sombra.ZIndex = 9
	r.cara.ZIndex = 10
	local t = EstiloRecortes.texto("Texto", "VOLVER", Colores.Blanco, r.cara)
	t.Position = UDim2.fromScale(0.08, 0.1)
	t.Size = UDim2.fromScale(0.84, 0.8)
	t.ZIndex = 11
end

-- El título de arriba (se crea de nuevo en cada pantalla: tiene sus letras).
local titulo: TituloRecortado.Titulo? = nil

-- El aviso corto de abajo ("te saliste de la próxima carrera").
local aviso = EstiloRecortes.recorte("Aviso", Colores.Blanco, UDim2.fromScale(0.4, 0.07), pantalla)
aviso.soporte.AnchorPoint = Vector2.new(0.5, 1)
aviso.soporte.Position = UDim2.new(0.5, 0, 1, -20)
aviso.soporte.Rotation = -2
aviso.soporte.ZIndex = 12
aviso.sombra.ZIndex = 12
aviso.cara.ZIndex = 13
aviso.soporte.Visible = false
do
	local t = EstiloRecortes.texto("Texto", Estilo.AvisoRetiro, Colores.Negro, aviso.cara)
	t.Position = UDim2.fromScale(0.05, 0.12)
	t.Size = UDim2.fromScale(0.9, 0.76)
	t.ZIndex = 14
end
local numeroAviso = 0
local function avisarRetiro()
	numeroAviso += 1
	local este = numeroAviso
	aviso.soporte.Visible = true
	task.delay(Estilo.DuracionAviso, function()
		if numeroAviso == este then
			aviso.soporte.Visible = false
		end
	end)
end

pantalla.Parent = jugador:WaitForChild("PlayerGui")

-- ═════════════════════════════════════════════════════════════════════════════
-- Los dibujos 3D (piezas sueltas, sin imágenes)
-- ═════════════════════════════════════════════════════════════════════════════

type Pata = { parte: Part, relativa: CFrame, fase: number }
type Dibujo = {
	modelo: Model,
	x: NumberValue,
	-- El giro de "tres cuartos" con que se ve mejor.
	giroBase: number,
	-- Qué hace cada cuadro: galopar (patas), girar (rueda) o nada.
	tipo: "carreta" | "girar" | "quieto",
	patas: { Pata },
	-- Si está en la ventana (entrando, quieto o saliendo).
	visible: boolean,
}

local function pieza(modelo: Model, tamano: Vector3, donde: CFrame, color: Color3, forma: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Size = tamano
	p.CFrame = donde
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	if forma ~= nil then
		p.Shape = forma
	end
	p.Parent = modelo
	return p
end

-- El eje de los cilindros de Roblox es X; para una rueda que mira al costado
-- lo giramos para que quede a lo largo de Z.
local EJE_Z = CFrame.Angles(0, math.rad(90), 0)

-- Una mula de bloques (para la carreta y por si no hay mulita que copiar).
local function mulaDeBloques(modelo: Model, centro: Vector3, patas: { Pata })
	local negro = Colores.Negro
	pieza(modelo, Vector3.new(2.4, 1.1, 1), CFrame.new(centro), negro)
	pieza(modelo, Vector3.new(0.6, 1.2, 0.6), CFrame.new(centro + Vector3.new(1.2, 0.8, 0)) * CFrame.Angles(0, 0, math.rad(-30)), negro)
	pieza(modelo, Vector3.new(1, 0.55, 0.6), CFrame.new(centro + Vector3.new(1.75, 1.3, 0)), negro)
	-- Las orejas, largas como de mula (blancas para que se lean sobre el
	-- fondo negro de la mancha si se cruzan).
	for _, lado in { -0.18, 0.18 } do
		pieza(modelo, Vector3.new(0.18, 0.75, 0.14), CFrame.new(centro + Vector3.new(1.45, 1.85, lado)) * CFrame.Angles(lado, 0, math.rad(-12)), Colores.Blanco)
	end
	-- El ojo.
	pieza(modelo, Vector3.new(0.14, 0.14, 0.62), CFrame.new(centro + Vector3.new(1.9, 1.42, 0)), Colores.Blanco)
	-- Las patas (galopan: las de adelante y las de atrás a destiempo).
	for _, d in { { 0.9, 0.3, 0 }, { 0.9, -0.3, 0.5 }, { -0.9, 0.3, 1 }, { -0.9, -0.3, 1.5 } } do
		local donde = CFrame.new(centro + Vector3.new(d[1], -1.05, d[2]))
		local p = pieza(modelo, Vector3.new(0.28, 1.2, 0.28), donde, negro)
		table.insert(patas, { parte = p, relativa = donde, fase = d[3] })
	end
end

local function nuevoDibujo(modelo: Model, giroBase: number, tipo: "carreta" | "girar" | "quieto", patas: { Pata }): Dibujo
	local x = Instance.new("NumberValue")
	x.Value = 0
	-- Tamaño parecido para todos, con el centro en el medio de sus piezas:
	-- ScaleTo agranda o achica el modelo alrededor de su pivote.
	-- El pivote va derecho (solo la posición del centro): si no, heredaría el
	-- giro de la primera pieza y el dibujo saldría acostado.
	local centro, tamano = modelo:GetBoundingBox()
	modelo.WorldPivot = CFrame.new(centro.Position)
	local mayor = math.max(tamano.X, tamano.Y, tamano.Z)
	if mayor > 0 then
		modelo:ScaleTo(7 / mayor)
	end
	-- Cada pata guarda dónde está respecto del pivote (ya escalada).
	for _, pata in patas do
		pata.relativa = modelo:GetPivot():ToObjectSpace(pata.parte.CFrame)
	end
	return { modelo = modelo, x = x, giroBase = giroBase, tipo = tipo, patas = patas, visible = false }
end

local function crearCarreta(): Dibujo
	local m = Instance.new("Model")
	m.Name = "Carreta"
	local patas: { Pata } = {}
	-- La caja roja con borde blanco y las ruedas negras.
	pieza(m, Vector3.new(3, 1.3, 2.2), CFrame.new(-2, 1.4, 0), Colores.Rojo)
	pieza(m, Vector3.new(3.2, 0.2, 2.4), CFrame.new(-2, 2.1, 0), Colores.Blanco)
	for _, z in { -1.25, 1.25 } do
		pieza(m, Vector3.new(0.3, 1.9, 1.9), CFrame.new(-2.2, 0.95, z) * EJE_Z, Colores.Negro, Enum.PartType.Cylinder)
		pieza(m, Vector3.new(0.34, 0.6, 0.6), CFrame.new(-2.2, 0.95, z) * EJE_Z, Colores.Blanco, Enum.PartType.Cylinder)
	end
	-- Las varas que unen la carreta con la mula.
	for _, z in { -0.55, 0.55 } do
		pieza(m, Vector3.new(2.4, 0.14, 0.14), CFrame.new(0.4, 1.6, z), Colores.Blanco)
	end
	mulaDeBloques(m, Vector3.new(2.6, 1.9, 0), patas)
	return nuevoDibujo(m, -25, "carreta", patas)
end

local function crearCopa(): Dibujo
	local m = Instance.new("Model")
	m.Name = "Copa"
	-- La copa es premio: amarilla (el único lugar donde va el amarillo).
	local amarillo = Colores.Amarillo
	pieza(m, Vector3.new(2.6, 2.4, 2.4), CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, math.rad(90)), amarillo, Enum.PartType.Cylinder)
	pieza(m, Vector3.new(0.4, 2.7, 2.7), CFrame.new(0, 3.7, 0) * CFrame.Angles(0, 0, math.rad(90)), Colores.Blanco, Enum.PartType.Cylinder)
	pieza(m, Vector3.new(1.2, 0.5, 0.5), CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), amarillo, Enum.PartType.Cylinder)
	pieza(m, Vector3.new(0.4, 2, 2), CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Colores.Negro, Enum.PartType.Cylinder)
	-- Las asas son orejas de mula: largas, paradas y un poco abiertas.
	for _, lado in { -1, 1 } do
		pieza(m, Vector3.new(0.45, 2.2, 0.3), CFrame.new(lado * 1.85, 3.9, 0) * CFrame.Angles(0, 0, math.rad(-lado * 18)), Colores.Negro)
		pieza(m, Vector3.new(0.22, 1.5, 0.32), CFrame.new(lado * 1.88, 3.95, 0.02) * CFrame.Angles(0, 0, math.rad(-lado * 18)), Colores.Rojo)
	end
	return nuevoDibujo(m, 0, "girar", {})
end

-- La tienda: una bolsa de monedas atada, con monedas apiladas al lado.
local function crearBolsa(): Dibujo
	local m = Instance.new("Model")
	m.Name = "Tienda"
	-- Negra: el fondo de esta opción es rojo y una bolsa roja no se vería.
	pieza(m, Vector3.new(3.2, 3.2, 3.2), CFrame.new(0, 1.8, 0), Colores.Negro, Enum.PartType.Ball)
	-- El cuello atado (una cinta blanca) y la boca de la bolsa.
	pieza(m, Vector3.new(1.3, 0.5, 1.3), CFrame.new(0, 3.45, 0), Colores.Blanco)
	pieza(m, Vector3.new(1.9, 0.7, 1.9), CFrame.new(0, 3.9, 0) * CFrame.Angles(0, math.rad(45), 0), Colores.Negro)
	-- El signo de la moneda en el frente (blanco sobre negro).
	pieza(m, Vector3.new(0.3, 1.4, 0.3), CFrame.new(0, 1.9, 1.55), Colores.Blanco)
	pieza(m, Vector3.new(0.9, 0.25, 0.3), CFrame.new(0, 2.3, 1.55), Colores.Blanco)
	pieza(m, Vector3.new(0.9, 0.25, 0.3), CFrame.new(0, 1.5, 1.55), Colores.Blanco)
	-- Las monedas: amarillas como la copa (son premio).
	for i = 0, 3 do
		pieza(m, Vector3.new(0.25, 1.3, 1.3), CFrame.new(2.4, 0.15 + i * 0.28, 0.4) * CFrame.Angles(0, 0, math.rad(90)), Colores.Amarillo, Enum.PartType.Cylinder)
	end
	return nuevoDibujo(m, 0, "girar", {})
end

local function crearRueda(): Dibujo
	local m = Instance.new("Model")
	m.Name = "Rueda"
	-- La rueda mira hacia la cámara: su eje va a lo largo de Z.
	pieza(m, Vector3.new(0.5, 5, 5), EJE_Z, Colores.Negro, Enum.PartType.Cylinder)
	pieza(m, Vector3.new(0.55, 4.1, 4.1), EJE_Z, Colores.Blanco, Enum.PartType.Cylinder)
	pieza(m, Vector3.new(0.6, 3.6, 3.6), EJE_Z, Colores.Rojo, Enum.PartType.Cylinder)
	for i = 0, 5 do
		pieza(m, Vector3.new(0.3, 3.6, 0.65), CFrame.Angles(0, 0, math.rad(i * 30)), Colores.Negro)
	end
	pieza(m, Vector3.new(0.8, 1.1, 1.1), EJE_Z, Colores.Negro, Enum.PartType.Cylinder)
	pieza(m, Vector3.new(0.85, 0.45, 0.45), EJE_Z, Colores.Blanco, Enum.PartType.Cylinder)
	return nuevoDibujo(m, 0, "girar", {})
end

-- Tu mula: una copia quieta de tu carromula (con tu skin). Si todavía no
-- hay mulita, una de bloques.
local function crearTuMula(): Dibujo
	local m = Instance.new("Model")
	m.Name = "TuMula"
	local original = mulita
	local copia = if original ~= nil and original.Parent ~= nil then VistaAvatar.copiar(original) else nil
	if copia ~= nil then
		-- Solo la mula: el personaje sentado en la carreta (un modelo con
		-- Humanoid) se saca, que este dibujo es de la mula.
		for _, d in copia:GetDescendants() do
			if d:IsA("Humanoid") and d.Parent ~= nil and d.Parent ~= copia then
				(d.Parent :: Instance):Destroy()
			end
		end
		copia.Parent = m
	else
		mulaDeBloques(m, Vector3.zero, {})
	end
	return nuevoDibujo(m, -35, "quieto", {})
end

-- Uno por opción del menú principal, en el mismo orden.
local INDICE_TU_MULA = 2
local dibujos: { Dibujo } = { crearCarreta(), crearTuMula(), crearBolsa(), crearCopa(), crearRueda() }
local dibujoActual = 0

-- Pone cada dibujo visible en su lugar. Corre solo con el menú abierto.
local tiempo = 0
local function colocarDibujos(dt: number)
	local quieto = EstiloRecortes.reducidos()
	if not quieto then
		tiempo += dt
	end
	for _, d in dibujos do
		if not d.visible then
			continue
		end
		local giro = math.rad(d.giroBase)
		local salto = 0
		if d.tipo == "girar" and (d.modelo.Name == "Copa" or d.modelo.Name == "Tienda") and not quieto then
			giro += math.rad(Estilo.Giro3D) * tiempo
		elseif d.tipo == "carreta" and not quieto then
			-- Galopa: sube y baja un poquito.
			salto = math.abs(math.sin(tiempo * 9)) * 0.35
		end
		local pivote = CFrame.new(d.x.Value, salto, 0) * CFrame.Angles(0, giro, 0)
		if d.modelo.Name == "Rueda" and not quieto then
			-- La rueda rueda: gira sobre su propio eje.
			pivote *= CFrame.Angles(0, 0, -math.rad(Estilo.Giro3D * 3) * tiempo)
		end
		d.modelo:PivotTo(pivote)
		for _, pata in d.patas do
			local angulo = if quieto then 0 else math.sin(tiempo * 18 + pata.fase * math.pi) * math.rad(30)
			-- Gira desde arriba de la pata (la cadera), no desde el medio.
			local alto = pata.parte.Size.Y / 2
			pata.parte.CFrame = pivote * pata.relativa * CFrame.new(0, alto, 0) * CFrame.Angles(0, 0, angulo) * CFrame.new(0, -alto, 0)
		end
	end
end

-- Cambia de dibujo: el viejo sale hacia un lado y el nuevo entra desde el
-- otro ("hacia" = +1 si bajaste en la lista: entra por la derecha).
local function cambiarDibujo(indice: number, hacia: number)
	if indice == dibujoActual then
		return
	end
	local viejo = dibujos[dibujoActual]
	local nuevo = dibujos[indice]
	dibujoActual = indice
	-- El fondo: rojo en las opciones impares, blanco en las pares.
	local color = if indice % 2 == 1 then Colores.Rojo else Colores.Blanco
	if EstiloRecortes.reducidos() then
		fondo.BackgroundColor3 = color
	else
		EstiloRecortes.animar(fondo, R.EntradaRapida, { BackgroundColor3 = color })
	end
	if viejo ~= nil then
		if EstiloRecortes.reducidos() then
			viejo.visible = false
			viejo.modelo.Parent = nil
		else
			local tween = EstiloRecortes.salir(viejo.x, R.EntradaRapida, { Value = -hacia * Estilo.Corrimiento })
			if tween ~= nil then
				tween.Completed:Once(function()
					if dibujos[dibujoActual] ~= viejo then
						viejo.visible = false
						viejo.modelo.Parent = nil
					end
				end)
			end
		end
	end
	if nuevo ~= nil then
		nuevo.visible = true
		nuevo.modelo.Parent = vista
		nuevo.x.Value = if EstiloRecortes.reducidos() then 0 else hacia * Estilo.Corrimiento
		EstiloRecortes.animar(nuevo.x, Estilo.Entrada3D, { Value = 0 })
	end
end

-- ═════════════════════════════════════════════════════════════════════════════
-- Las listas
-- ═════════════════════════════════════════════════════════════════════════════

local abierto = false
local items: { Item } = {}
local elegida = 1
-- "principal" o el nombre de la pantalla de adentro.
local enPantalla = "principal"

-- El tamaño de la pantalla. Recién entrado al juego la cámara puede decir
-- un tamaño falso (1 x 1): ahí se usa uno común.
local function tamanoPantalla(): Vector2
	local camara = Workspace.CurrentCamera
	local tamano = if camara ~= nil then camara.ViewportSize else Vector2.zero
	return if tamano.Y < 100 then Vector2.new(1280, 720) else tamano
end

-- Mide las filas con el alto real de la pantalla: nunca menos que un dedo.
-- En el menú principal, además, que entren todas sin desplazar.
local function altoDeFila(): (number, number)
	local alto = tamanoPantalla().Y
	local principal = enPantalla == "principal"
	local fraccion = if principal then Estilo.AltoOpcion else Estilo.AltoFila
	local fila = math.floor(alto * fraccion)
	if not principal or #items == 0 or lista.AbsoluteSize.Y <= 100 then
		fila = math.max(Estilo.AltoMinimo, fila)
		return fila, math.floor(fila * 0.2)
	end
	-- En el principal tienen que entrar todas sin desplazar: primero se
	-- achican las filas (hasta 44, un dedo), después la separación.
	local espacio = lista.AbsoluteSize.Y - 16
	fila = math.min(fila, math.floor(espacio / (#items * 1.2)))
	fila = math.max(Estilo.AltoMinimoBajo, fila)
	local separacion = math.floor(fila * 0.2)
	if #items * (fila + separacion) > espacio then
		separacion = math.max(Estilo.SeparacionMinima, math.floor(espacio / #items) - fila)
	end
	return fila, separacion
end

-- Ubica las filas visibles una debajo de otra y ajusta el desplazamiento.
local function disponer()
	-- En el principal VOLVER sobra (IR A LA PISTA hace lo mismo): se esconde
	-- y la lista usa ese lugar, que en un celular apaisado hace falta.
	local principal = enPantalla == "principal"
	volver.Visible = not principal
	lista.Size = if principal
		then UDim2.new(Estilo.AnchoMancha - 0.08, 0, 0.76, -12)
		else UDim2.fromScale(Estilo.AnchoMancha - 0.08, 0.62)
	local alto, separacion = altoDeFila()
	-- En las listas largas (filas más anchas que altas) se tuercen menos: si
	-- no, las puntas de una fila pisan la de al lado.
	local torcido = if enPantalla == "principal" then 1 else 0.35
	for i, f in filas do
		local visible = items[i] ~= nil
		f.boton.Visible = visible
		f.boton.Rotation = Estilo.Giros[(i - 1) % #Estilo.Giros + 1] * torcido
		local tope = f.texto:FindFirstChildOfClass("UITextSizeConstraint")
		if tope ~= nil then
			tope.MaxTextSize = math.floor(alto * 0.62)
		end
		if visible then
			f.boton.Position = UDim2.fromOffset(12, (i - 1) * (alto + separacion) + 8)
			f.boton.Size = UDim2.new(1, -36, 0, alto)
		end
	end
	lista.CanvasSize = UDim2.fromOffset(0, #items * (alto + separacion) + 16)
end

-- Pinta la elegida: roja, más grande y con el cursor detrás.
local function pintarElegida(animado: boolean)
	for i, f in filas do
		local es = i == elegida
		f.texto.TextColor3 = if es then Colores.Rojo else Colores.Blanco
		local escala = if es then Estilo.EscalaElegida else 1
		if animado then
			EstiloRecortes.animar(f.escala, R.EntradaRapida, { Scale = escala })
		else
			f.escala.Scale = escala
		end
	end
	local f = filas[elegida]
	if f == nil or not f.boton.Visible then
		cursor.soporte.Visible = false
		return
	end
	cursor.soporte.Visible = true
	local destino = {
		Position = f.boton.Position - UDim2.fromOffset(6, 0),
		Size = f.boton.Size + UDim2.fromOffset(12, 0),
		Rotation = f.boton.Rotation,
	}
	if animado then
		EstiloRecortes.animar(cursor.soporte, R.EntradaNormal, destino)
	else
		cursor.soporte.Position = destino.Position
		cursor.soporte.Size = destino.Size
		cursor.soporte.Rotation = destino.Rotation
	end
	-- Que la elegida se vea aunque la lista se desplace.
	local arriba = f.boton.Position.Y.Offset
	local abajo = arriba + f.boton.Size.Y.Offset
	local visto = lista.AbsoluteSize.Y
	if arriba < lista.CanvasPosition.Y then
		lista.CanvasPosition = Vector2.new(0, arriba - 8)
	elseif abajo > lista.CanvasPosition.Y + visto then
		lista.CanvasPosition = Vector2.new(0, abajo - visto + 8)
	end
end

local function refrescar()
	if not abierto then
		return
	end
	for i, item in items do
		local f = filas[i]
		if f ~= nil then
			f.texto.Text = item.texto()
		end
	end
end

function seleccionar(indice: number, conMouse: boolean?)
	if indice < 1 or indice > #items or indice == elegida then
		return
	end
	local hacia = if indice > elegida then 1 else -1
	elegida = indice
	pintarElegida(true)
	if enPantalla == "principal" then
		cambiarDibujo(indice, hacia)
	end
	-- Con el mouse no hace falta sacudir: ya se ve dónde está el puntero.
	if not conMouse then
		EstiloRecortes.sacudir(filas[indice].boton, 2)
	end
end

function elegir(indice: number)
	local item = items[indice]
	-- Con la tienda o las misiones abiertas encima, el menú no responde.
	if item == nil or TransicionMancha.cruzando() or MiLugar.hayPanelAbierto() then
		return
	end
	seleccionar(indice, true)
	item.alTocar()
	refrescar()
end

-- Achica el título si no entra en la mancha (también al girar el celular).
function ajustarTitulo()
	local t = titulo
	local escala = if t ~= nil then t.marco:FindFirstChildOfClass("UIScale") else nil
	if t == nil or escala == nil then
		return
	end
	local tamano = tamanoPantalla()
	escala.Scale = math.min(1, tamano.X * (Estilo.AnchoMancha - 0.08) / t.ancho, tamano.Y * 0.12 / t.alto)
end

-- Cuenta las entradas: si la pantalla cambia de tamaño a mitad de una (al
-- entrar al juego pasa), las filas que todavía no salieron ya no deben ir a
-- las posiciones viejas.
local entrada = 0

-- Muestra una lista (con su título) y la hace entrar escalonada.
local function mostrar(nuevos: { Item }, textoTitulo: string)
	items = nuevos
	elegida = 1
	if titulo ~= nil then
		titulo.destruir()
	end
	local nuevoTitulo = TituloRecortado.crear(textoTitulo, Estilo.AltoTitulo, pantalla)
	-- Debajo de la barra de Roblox (la pantalla la ignora para tapar todo).
	nuevoTitulo.marco.Position = UDim2.new(0.035, 0, 0, math.max(GuiService.TopbarInset.Height, 56) + 6)
	nuevoTitulo.marco.Rotation = -3
	nuevoTitulo.marco.ZIndex = 9
	-- Se achica si no entra en la mancha (o en el alto que le toca).
	-- (Cada título trae su UIScale: se destruye junto con él.)
	local escalaTitulo = Instance.new("UIScale")
	escalaTitulo.Parent = nuevoTitulo.marco
	titulo = nuevoTitulo
	ajustarTitulo()
	disponer()
	refrescar()
	lista.CanvasPosition = Vector2.zero
	pintarElegida(false)
	nuevoTitulo.caer()
	-- La lista entra desde la izquierda, una fila detrás de otra.
	entrada += 1
	local estaEntrada = entrada
	if not EstiloRecortes.reducidos() then
		for i, f in filas do
			if items[i] == nil then
				continue
			end
			local final = f.boton.Position
			f.boton.Position = final - UDim2.fromOffset(400, 0)
			task.delay((i - 1) * R.Titulo.EntreLetras, function()
				if entrada ~= estaEntrada then
					return
				end
				EstiloRecortes.animar(f.boton, R.EntradaNormal, { Position = final })
			end)
		end
	end
end

-- ── Las pantallas ──

local function pantallaMula(): { Item }
	local lista: { Item } = {}
	for _, nombre in ConfiguracionMulitas.Orden do
		local datos = (ConfiguracionMulitas :: any)[nombre]
		local visible = if typeof(datos) == "table" and typeof(datos.Nombre) == "string" then datos.Nombre else nombre
		table.insert(lista, {
			texto = function(): string
				local m = mulita
				local tuya = m ~= nil and m:GetAttribute("Modelo") == nombre
				return mayusculas(visible) .. (if tuya then " · TUYA" else "")
			end,
			alTocar = function()
				ElegirMulita:FireServer(nombre)
			end,
		})
	end
	return lista
end

local function pantallaOpciones(): { Item }
	local lista: { Item } = {}
	for _, f in FilasOpciones.lista do
		table.insert(lista, {
			texto = function(): string
				return mayusculas(f.texto())
			end,
			alTocar = f.alTocar,
		})
	end
	return lista
end

local principal: { Item }
local function entrar(nombre: string, textoTitulo: string, armar: () -> { Item })
	TransicionMancha.cruzar(function()
		enPantalla = nombre
		mostrar(armar(), textoTitulo)
	end)
end

-- Se define más abajo (cierra el menú): IR A LA PISTA lo necesita antes.
local irALaPista: () -> ()

principal = {
	{
		texto = function(): string
			return "IR A LA PISTA"
		end,
		alTocar = function()
			irALaPista()
		end,
	},
	{
		texto = function(): string
			return "MI MULA"
		end,
		alTocar = function()
			entrar("Mula", "MI MULA", pantallaMula)
		end,
	},
	{
		texto = function(): string
			return "TIENDA"
		end,
		alTocar = function()
			MiLugar.abrirPanel("Tienda")
		end,
	},
	{
		texto = function(): string
			return "MISIONES"
		end,
		alTocar = function()
			MiLugar.abrirPanel("Misiones")
		end,
	},
	{
		texto = function(): string
			return "OPCIONES"
		end,
		alTocar = function()
			entrar("Opciones", "OPCIONES", pantallaOpciones)
		end,
	},
}
-- Las pantallas de adentro, con el número de su opción (para volver a ella).
local OPCION_DE: { [string]: number } = { Mula = 2, Opciones = 5 }

-- ═════════════════════════════════════════════════════════════════════════════
-- Abrir, cerrar y los controles
-- ═════════════════════════════════════════════════════════════════════════════

local conexionCuadro: RBXScriptConnection? = nil
local ACCIONES = { "MenuArriba", "MenuAbajo", "MenuElegir", "MenuVolver" }
-- Por encima de los controles del juego: con el menú abierto, las teclas
-- son del menú.
local PRIORIDAD = Enum.ContextActionPriority.High.Value + 10

local function soltarControles()
	for _, accion in ACCIONES do
		ContextActionService:UnbindAction(accion)
	end
end

local function apagar()
	abierto = false
	pantalla.Enabled = false
	soltarControles()
	if conexionCuadro ~= nil then
		conexionCuadro:Disconnect()
		conexionCuadro = nil
	end
	for _, d in dibujos do
		d.visible = false
		d.modelo.Parent = nil
	end
	dibujoActual = 0
	if titulo ~= nil then
		titulo.destruir()
		titulo = nil
	end
end

local function irAPrincipal()
	enPantalla = "principal"
	mostrar(principal, "MENÚ")
	-- El dibujo de la primera opción, sin animación de entrada.
	cambiarDibujo(1, 1)
end

local atras: () -> ()

local function enlazarControles()
	ContextActionService:BindActionAtPriority("MenuArriba", function(_, estado)
		if estado == Enum.UserInputState.Begin then
			seleccionar(elegida - 1)
		end
		return Enum.ContextActionResult.Sink
	end, false, PRIORIDAD, Enum.KeyCode.Up, Enum.KeyCode.W, Enum.KeyCode.DPadUp)
	ContextActionService:BindActionAtPriority("MenuAbajo", function(_, estado)
		if estado == Enum.UserInputState.Begin then
			seleccionar(elegida + 1)
		end
		return Enum.ContextActionResult.Sink
	end, false, PRIORIDAD, Enum.KeyCode.Down, Enum.KeyCode.S, Enum.KeyCode.DPadDown)
	ContextActionService:BindActionAtPriority("MenuElegir", function(_, estado)
		if estado == Enum.UserInputState.Begin then
			elegir(elegida)
		end
		return Enum.ContextActionResult.Sink
	end, false, PRIORIDAD, Enum.KeyCode.Return, Enum.KeyCode.KeypadEnter, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	ContextActionService:BindActionAtPriority("MenuVolver", function(_, estado)
		if estado == Enum.UserInputState.Begin then
			atras()
		end
		return Enum.ContextActionResult.Sink
	end, false, PRIORIDAD, Enum.KeyCode.Backspace, Enum.KeyCode.ButtonB)
end

-- Lo que se hace al quedar abierto (con o sin la mancha de transición).
local function encender()
	-- Tu mula puede haber cambiado (otra mulita, otra skin): se copia de
	-- nuevo cada vez que se abre.
	dibujos[INDICE_TU_MULA].modelo:Destroy()
	dibujos[INDICE_TU_MULA] = crearTuMula()
	pantalla.Enabled = true
	tiempo = 0
	conexionCuadro = RunService.RenderStepped:Connect(colocarDibujos)
	irAPrincipal()
end

-- "deUna" = sin la mancha de transición (al entrar al juego: así no se ve
-- el corral ni un salto de la cámara antes del menú).
local function abrir(deUna: boolean?)
	if abierto or TransicionMancha.cruzando() or MiLugar.corriendo() then
		return
	end
	abierto = true
	-- Volver al menú estando apuntado te saca de la próxima carrera (lo hace
	-- el servidor al cambiar de lugar): se avisa.
	if jugador:GetAttribute("Respuesta") == "Va" then
		avisarRetiro()
	end
	AccionSala:FireServer("Lugar", "Menu")
	-- Que el mando no quede marcando un botón de atrás del menú.
	GuiService.SelectedObject = nil
	enlazarControles()
	if deUna then
		encender()
	else
		TransicionMancha.cruzar(encender)
	end
end

-- Cerrar el menú es ir a la pista: vuelves al corral.
local function cerrar()
	if not abierto or TransicionMancha.cruzando() then
		return
	end
	MiLugar.cerrarPanelAbierto()
	AccionSala:FireServer("Lugar", "Lobby")
	TransicionMancha.cruzar(apagar, true)
end
irALaPista = cerrar

function atras()
	if TransicionMancha.cruzando() then
		return
	end
	-- Primero se cierra la tienda o las misiones, si están abiertas encima.
	if MiLugar.cerrarPanelAbierto() then
		return
	end
	if enPantalla == "principal" then
		cerrar()
	else
		local volverA = enPantalla
		TransicionMancha.cruzar(function()
			irAPrincipal()
			-- Vuelve con la opción de la que saliste elegida.
			local i = OPCION_DE[volverA]
			if i ~= nil then
				elegida = i
				pintarElegida(false)
				cambiarDibujo(i, 1)
			end
		end, true)
	end
end

volver.Activated:Connect(function()
	atras()
end)

-- ── El botón MENÚ del lobby ──
local pantallaBoton = Instance.new("ScreenGui")
-- Cada hijo encima de su padre: los recortes (sombra, cara, texto) cuentan con eso.
pantallaBoton.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pantallaBoton.Name = "BotonMenu"
pantallaBoton.ResetOnSpawn = false
pantallaBoton.DisplayOrder = ConfiguracionInterfaz.Capas.Carrera
pantallaBoton.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local botonMenu = Instance.new("TextButton")
botonMenu.Name = "Menu"
botonMenu.Text = ""
botonMenu.BackgroundTransparency = 1
botonMenu.Position = UDim2.fromOffset(16, 16)
botonMenu.Size = UDim2.fromOffset(Estilo.AnchoBoton, Estilo.AltoBoton)
botonMenu.Rotation = Estilo.GiroBoton
botonMenu.Parent = pantallaBoton
do
	local r = EstiloRecortes.recorte("Recorte", Colores.Negro, UDim2.fromScale(1, 1), botonMenu)
	local t = EstiloRecortes.texto("Texto", "MENÚ (" .. Estilo.Tecla .. ")", Colores.Blanco, r.cara)
	t.Position = UDim2.fromScale(0.08, 0.12)
	t.Size = UDim2.fromScale(0.84, 0.76)
end
pantallaBoton.Parent = jugador:WaitForChild("PlayerGui")
botonMenu.Activated:Connect(function()
	abrir()
end)

-- El botón MENÚ está en el corral, sin correr (también mientras otros
-- corren: una carrera ajena no cierra ni abre nada).
local function revisarLugar()
	pantallaBoton.Enabled = MiLugar.enLobby()
	if abierto and MiLugar.corriendo() then
		-- No debería pasar (en el menú no corres): se cierra de una.
		apagar()
	end
end
MiLugar.alCambiar(revisarLugar)
revisarLugar()

-- Si el servidor te pone en el corral con el menú abierto (por ejemplo, al
-- pedir la práctica desde OPCIONES), el menú se cierra.
jugador:GetAttributeChangedSignal("Lugar"):Connect(function()
	if abierto and jugador:GetAttribute("Lugar") == "Lobby" and not TransicionMancha.cruzando() then
		TransicionMancha.cruzar(apagar, true)
	end
end)

-- M o Select abren y cierran. Corriendo, la tecla sigue de largo.
ContextActionService:BindAction("MenuAbrir", function(_, estado)
	if MiLugar.corriendo() then
		return Enum.ContextActionResult.Pass
	end
	if estado == Enum.UserInputState.Begin then
		if abierto then
			cerrar()
		else
			abrir()
		end
	end
	return Enum.ContextActionResult.Sink
end, false, (Enum.KeyCode :: any)[Estilo.Tecla], Enum.KeyCode.ButtonSelect)

-- Los textos cambian cuando cambia algo que muestran (votos, listo, opciones,
-- tu mulita).
jugador.AttributeChanged:Connect(refrescar)
FilasOpciones.alCambiar(refrescar)
MiMulita.alAparecer(function(nueva: BasePart)
	nueva:GetAttributeChangedSignal("Modelo"):Connect(refrescar)
end)
-- Si cambia el tamaño de la pantalla (girar el celular), se vuelve a medir.
local function alCambiarTamano()
	if abierto then
		-- Corta la entrada a medias: las filas van directo al lugar nuevo
		-- (una animación nueva sobre Position reemplaza a la que iba).
		entrada += 1
		disponer()
		for i, f in filas do
			if items[i] ~= nil then
				EstiloRecortes.animar(f.boton, R.EntradaRapida, { Position = f.boton.Position })
			end
		end
		pintarElegida(false)
		ajustarTitulo()
	end
end
if Workspace.CurrentCamera ~= nil then
	(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(alCambiarTamano)
end

-- Al entrar al juego el menú se abre solo, de una (sin transición).
abrir(true)
