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
--   2. Abajo a la derecha, el velocímetro de recortes, con el estilo que
--      elegiste en Opciones (PreferenciasVelocimetro; cambia al momento):
--        - Herradura (el de siempre): una herradura negra con borde blanco,
--          abierta hacia abajo, con 16 segmentos (8 blancos, 4 rojos, 4
--          amarillos), una aguja amarilla y la cifra grande en el centro;
--        - Tajada: un recorte negro torcido con la cifra enorme y 14 barras
--          torcidas encima, cada una más alta (7 blancas, 3 rojas, 4
--          amarillas); en turbo el recorte se vuelve rojo.
--      En los dos: con turbo la cifra crece y sale una estrella roja detrás;
--      la barra de estamina (amarilla, roja por debajo del 30 %) y la
--      insignia del poder guardado van al lado.
-- La velocidad máxima de la escala es la de un galope perfecto (la misma
-- del anillo del suelo). Todo se crea una vez, y cada cuadro solo se toca
-- lo que cambió (la cifra, cuántos segmentos, el turbo).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local Dispositivo = require(script.Parent.Dispositivo)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local EstiloRecortes = require(script.Parent.EstiloRecortes)
local MiMulita = require(script.Parent.MiMulita)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local PreferenciasVelocimetro = require(script.Parent.PreferenciasVelocimetro)

local Estilo = ConfiguracionInterfaz.Velocimetro
local Anillo = Estilo.Anillo
local Manejo = ConfiguracionMulita.Manejo
local Colores = EstiloRecortes.Colores
local R = ConfiguracionRecortes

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

-- ── El velocímetro de la pantalla ────────────────────────────────────────────

local pantalla = Instance.new("ScreenGui")
-- Cada hijo encima de su padre: los recortes (sombra, cara, texto) cuentan con eso.
pantalla.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Velocimetro"
pantalla.ResetOnSpawn = false
-- Fuera de la muesca y las esquinas redondeadas del celular.
pantalla.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Velocimetro

-- El conjunto: un marco vacío pegado abajo a la derecha. En el celular,
-- encima de los botones de esa esquina.
local conjunto = Instance.new("Frame")
conjunto.Name = "Conjunto"
conjunto.AnchorPoint = Vector2.new(1, 1)
local abajo = if ControlesTactiles.activos() then ControlesTactiles.altoOcupado() else Estilo.Margen
conjunto.Position = UDim2.new(1, -Estilo.Margen, 1, -abajo)
conjunto.Size = UDim2.fromOffset(Estilo.AnchoConjunto, Estilo.AltoConjunto)
conjunto.BackgroundTransparency = 1
conjunto.Parent = pantalla
-- Si el conjunto pasa de AnchoMaximo de la pantalla, se achica entero.
local escalaConjunto = Instance.new("UIScale")
escalaConjunto.Parent = conjunto
local function ajustarAncho()
	local camara = Workspace.CurrentCamera
	if camara == nil then
		return
	end
	-- El ancho de la pantalla en puntos de diseño (sin la escala del celular).
	local ancho = camara.ViewportSize.X / math.max(EscalaInterfaz.valor(), 0.01)
	escalaConjunto.Scale = math.min(1, ancho * Estilo.AnchoMaximo / Estilo.AnchoConjunto)
end

-- La zona del velocímetro: a la derecha del conjunto.
local H = Estilo.Herradura
local zona = Instance.new("Frame")
zona.Name = "Zona"
zona.AnchorPoint = Vector2.new(1, 0)
zona.Position = UDim2.new(1, 0, 0, 0)
zona.Size = UDim2.fromOffset(H.Diametro + 10, Estilo.AltoConjunto - Estilo.AltoEstamina - 14)
zona.BackgroundTransparency = 1
zona.Parent = conjunto

-- La cifra y su estrella (las comparten los dos estilos: se mueven de lugar).
local estrella = EstiloRecortes.texto("Estrella", "★", Colores.Rojo, zona)
estrella.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
estrella.AnchorPoint = Vector2.new(0.5, 0.5)
estrella.ZIndex = 4
estrella.Visible = false
EstiloRecortes.borde(estrella, Colores.Negro, 3, true)
local cifra = EstiloRecortes.texto("Cifra", "0", Colores.Blanco, zona)
cifra.AnchorPoint = Vector2.new(0.5, 0.5)
cifra.ZIndex = 6
EstiloRecortes.borde(cifra, Colores.Negro, 3, true)
local escalaCifra = Instance.new("UIScale")
escalaCifra.Parent = cifra

-- ── Herradura ──
local herradura = Instance.new("Frame")
herradura.Name = "Herradura"
herradura.AnchorPoint = Vector2.new(0.5, 0.5)
herradura.Position = UDim2.new(0.5, 0, 0, H.Diametro / 2 + 4)
herradura.Size = UDim2.fromOffset(H.Diametro, H.Diametro)
herradura.BackgroundTransparency = 1
herradura.Parent = zona

-- El cuerpo: dos aros (blanco más grueso debajo y negro encima) hechos con
-- UIStroke, con un UIGradient que vuelve transparente la parte de abajo de
-- golpe: así queda abierta hacia abajo sin imágenes ni recortes.
-- Dónde termina el arco, medido de arriba (0) a abajo (1): las puntas
-- están a Angulo/2 grados del punto de arriba, a cada lado.
local corte = 0.5 - 0.5 * math.cos(math.rad(H.Angulo / 2))
local function aro(nombre: string, color: Color3, grosor: number, z: number)
	local a = Instance.new("Frame")
	a.Name = nombre
	a.AnchorPoint = Vector2.new(0.5, 0.5)
	a.Position = UDim2.fromScale(0.5, 0.5)
	a.Size = UDim2.new(1, -H.Grosor, 1, -H.Grosor)
	a.BackgroundTransparency = 1
	a.ZIndex = z
	a.Parent = herradura
	local esquinas = Instance.new("UICorner")
	esquinas.CornerRadius = UDim.new(0.5, 0)
	esquinas.Parent = a
	local trazo = Instance.new("UIStroke")
	trazo.Color = color
	trazo.Thickness = grosor
	trazo.Parent = a
	-- El degradé va de arriba (0) a abajo (1): opaco hasta "corte" y
	-- transparente después, sin transición (dos puntos casi juntos).
	local degrade = Instance.new("UIGradient")
	degrade.Rotation = 90
	degrade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(corte, 0),
		NumberSequenceKeypoint.new(math.min(corte + 0.001, 1), 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	degrade.Parent = trazo
end
aro("Borde", Colores.Blanco, H.Grosor + R.Borde * 2, 1)
aro("Cuerpo", Colores.Negro, H.Grosor, 2)

-- Los 16 segmentos, repartidos en el arco (empiezan abajo a la izquierda y
-- van por arriba hasta abajo a la derecha).
local cantidadH = H.Blancos + H.Rojos + H.Amarillos
local segmentosH: { Frame } = {}
local coloresH: { Color3 } = {}
local radioH = (H.Diametro - H.Grosor) / 2
for i = 1, cantidadH do
	local angulo = -H.Angulo / 2 + (i - 0.5) * H.Angulo / cantidadH
	local radianes = math.rad(angulo)
	local s = Instance.new("Frame")
	s.Name = "Segmento" .. i
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.Position = UDim2.new(0.5, math.sin(radianes) * radioH, 0.5, -math.cos(radianes) * radioH)
	s.Size = UDim2.fromOffset(H.AnchoSegmento, H.LargoSegmento)
	s.Rotation = angulo
	s.BorderSizePixel = 0
	s.ZIndex = 3
	s.Parent = herradura
	local color = if i <= H.Blancos then Colores.Blanco elseif i <= H.Blancos + H.Rojos then Colores.Rojo else Colores.Amarillo
	table.insert(segmentosH, s)
	table.insert(coloresH, color)
end

-- La aguja: un marco del doble de largo centrado en la herradura, con solo
-- la mitad de arriba pintada. ¿Por qué? Rotation gira un marco alrededor de
-- su centro: así la aguja gira alrededor del centro de la herradura.
local aguja = Instance.new("Frame")
aguja.Name = "Aguja"
aguja.AnchorPoint = Vector2.new(0.5, 0.5)
aguja.Position = UDim2.fromScale(0.5, 0.5)
aguja.Size = UDim2.fromOffset(6, (radioH - 6) * 2)
aguja.BackgroundTransparency = 1
aguja.ZIndex = 5
aguja.Parent = herradura
local punta = Instance.new("Frame")
punta.Name = "Punta"
punta.Size = UDim2.fromScale(1, 0.5)
punta.BackgroundColor3 = Colores.Amarillo
punta.BorderSizePixel = 0
punta.ZIndex = 5
punta.Parent = aguja
EstiloRecortes.borde(punta, Colores.Negro, 1)

-- ── Tajada ──
local T = Estilo.Tajada
local tajada = Instance.new("Frame")
tajada.Name = "Tajada"
tajada.AnchorPoint = Vector2.new(1, 1)
tajada.Position = UDim2.fromScale(1, 1)
tajada.Size = UDim2.fromOffset(T.Ancho, T.Alto + T.AltoBarraMaximo + 8)
tajada.BackgroundTransparency = 1
tajada.Parent = zona
local recorteTajada = EstiloRecortes.recorte("Recorte", Colores.Negro, UDim2.fromOffset(T.Ancho, T.Alto), tajada)
recorteTajada.soporte.AnchorPoint = Vector2.new(0.5, 1)
recorteTajada.soporte.Position = UDim2.fromScale(0.5, 1)
recorteTajada.soporte.Rotation = T.Giro
local cantidadT = T.Blancas + T.Rojas + T.Amarillas
local barrasT: { Frame } = {}
local coloresT: { Color3 } = {}
local separacion = (T.Ancho - 16) / cantidadT
for i = 1, cantidadT do
	local alto = T.AltoBarraMinimo + (i - 1) / (cantidadT - 1) * (T.AltoBarraMaximo - T.AltoBarraMinimo)
	local b = Instance.new("Frame")
	b.Name = "Barra" .. i
	b.AnchorPoint = Vector2.new(0, 1)
	-- Las barras siguen la inclinación del recorte: las de la derecha, más
	-- arriba.
	local x = 8 + (i - 1) * separacion
	b.Position = UDim2.new(0, x, 1, -T.Alto - 4 + (x - T.Ancho / 2) * math.tan(math.rad(T.Giro)))
	b.Size = UDim2.fromOffset(T.AnchoBarra, alto)
	b.Rotation = T.Giro * 2
	b.BorderSizePixel = 0
	b.ZIndex = 3
	b.Parent = tajada
	EstiloRecortes.borde(b, Colores.Negro, 2)
	local color = if i <= T.Blancas then Colores.Blanco elseif i <= T.Blancas + T.Rojas then Colores.Rojo else Colores.Amarillo
	table.insert(barrasT, b)
	table.insert(coloresT, color)
end

-- ── Estamina: una barra torcida debajo del velocímetro ──
local fondoEstamina = EstiloRecortes.recorte("Estamina", Colores.Negro, UDim2.fromOffset(Estilo.AnchoEstamina, Estilo.AltoEstamina), conjunto)
fondoEstamina.soporte.AnchorPoint = Vector2.new(1, 1)
fondoEstamina.soporte.Position = UDim2.new(1, -4, 1, -4)
fondoEstamina.soporte.Rotation = Estilo.GiroEstamina
local relleno = Instance.new("Frame")
relleno.Name = "Relleno"
relleno.Size = UDim2.fromScale(1, 1)
relleno.BackgroundColor3 = Colores.Amarillo
relleno.BorderSizePixel = 0
relleno.ZIndex = 3
relleno.Parent = fondoEstamina.cara

-- ── El pique: 4 segmentos torcidos a la izquierda de la estamina ──
-- Cada segmento es un recorte (EstiloRecortes) inclinado, como rayas de
-- cinta pegadas. Se pintan en pintarPique.
local segmentosPique: { EstiloRecortes.Recorte } = {}
for i = 1, Estilo.SegmentosPique do
	local s = EstiloRecortes.recorte("Pique" .. i, Colores.Negro, UDim2.fromOffset(Estilo.AnchoSegmentoPique, Estilo.AltoSegmentoPique), conjunto)
	s.soporte.AnchorPoint = Vector2.new(1, 1)
	-- De izquierda a derecha: el último queda pegado a la barra amarilla.
	local desdeDerecha = 4 + Estilo.AnchoEstamina + 10 + (Estilo.SegmentosPique - i) * (Estilo.AnchoSegmentoPique + Estilo.SeparacionPique)
	s.soporte.Position = UDim2.new(1, -desdeDerecha, 1, -2)
	s.soporte.Rotation = Estilo.GiroSegmentoPique
	table.insert(segmentosPique, s)
end

-- ── El poder guardado: una insignia a la izquierda ──
local insigniaPoder = EstiloRecortes.recorte("Poder", Colores.Negro, UDim2.fromOffset(Estilo.AnchoPoder, Estilo.AltoPoder), conjunto)
insigniaPoder.soporte.AnchorPoint = Vector2.new(0, 1)
insigniaPoder.soporte.Position = UDim2.new(0, 0, 1, -(Estilo.AltoEstamina + 18))
insigniaPoder.soporte.Rotation = Estilo.GiroPoder
insigniaPoder.soporte.Visible = false
local nombrePoder = EstiloRecortes.texto("Nombre", "", Colores.Blanco, insigniaPoder.cara)
nombrePoder.Position = UDim2.fromScale(0.05, 0.06)
nombrePoder.Size = UDim2.fromScale(0.9, 0.56)
local teclaPoder = EstiloRecortes.texto("Tecla", "", Colores.Amarillo, insigniaPoder.cara)
teclaPoder.Position = UDim2.fromScale(0.05, 0.62)
teclaPoder.Size = UDim2.fromScale(0.9, 0.32)
local casaPoder = insigniaPoder.soporte.Position

-- ── La reserva: una casilla más chica y apagada, encima ──
local insigniaReserva = EstiloRecortes.recorte("Reserva", Colores.Gris, UDim2.fromOffset(Estilo.AnchoReserva, Estilo.AltoReserva), conjunto)
insigniaReserva.soporte.AnchorPoint = Vector2.new(0, 1)
local casaReserva = UDim2.new(0, 6, 1, -(Estilo.AltoEstamina + 18 + Estilo.AltoPoder + Estilo.SeparacionReserva))
insigniaReserva.soporte.Position = casaReserva
insigniaReserva.soporte.Rotation = -Estilo.GiroPoder
insigniaReserva.soporte.Visible = false
insigniaReserva.cara.BackgroundTransparency = Estilo.TransparenciaReserva
local nombreReserva = EstiloRecortes.texto("Nombre", "", Colores.Blanco, insigniaReserva.cara)
nombreReserva.Position = UDim2.fromScale(0.05, 0.08)
nombreReserva.Size = UDim2.fromScale(0.68, 0.84)
nombreReserva.TextTransparency = 0.25
local teclaReserva = EstiloRecortes.texto("Tecla", "Q", Colores.Amarillo, insigniaReserva.cara, true)
teclaReserva.Position = UDim2.fromScale(0.75, 0.08)
teclaReserva.Size = UDim2.fromScale(0.22, 0.84)

pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Nombre visible de un poder ("Rebuzno" → "Rebuzno sónico").
local function nombreVisible(poder: string): string
	local datos = (ConfiguracionPoderes :: any)[poder]
	if typeof(datos) == "table" and typeof(datos.Nombre) == "string" then
		return datos.Nombre
	end
	return poder
end

-- ── Cambiar de estilo ──
-- Lo último que se pintó: cada cuadro solo se repinta lo que cambió.
local ultimaCifra = -1
local ultimosEncendidos = -1
local ultimoTurbo: boolean? = nil
local ultimaEstamina = -1
local ultimoPoder: string? = "?"

local function aplicarEstilo()
	local esHerradura = PreferenciasVelocimetro.opcion() == "Herradura"
	herradura.Visible = esHerradura
	tajada.Visible = not esHerradura
	if esHerradura then
		cifra.Position = herradura.Position
		cifra.Size = UDim2.fromOffset(H.Diametro * 0.6, H.TamanoCifra)
	else
		cifra.Position = UDim2.new(0.5, 0, 1, -T.Alto / 2 - 2)
		cifra.Size = UDim2.fromOffset(T.Ancho * 0.8, T.TamanoCifra)
	end
	cifra.Rotation = if esHerradura then 0 else T.Giro
	estrella.Position = cifra.Position
	estrella.Size = UDim2.fromOffset(cifra.Size.Y.Offset * 1.9, cifra.Size.Y.Offset * 1.9)
	-- Que se repinte todo en el próximo cuadro.
	ultimaCifra, ultimosEncendidos, ultimoTurbo = -1, -1, nil
end
aplicarEstilo()
ajustarAncho()
PreferenciasVelocimetro.alCambiar(aplicarEstilo)
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(ajustarAncho)
if Workspace.CurrentCamera ~= nil then
	(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(ajustarAncho)
end

local function pintar(velocidad: number, turbo: boolean)
	local numero = math.floor(velocidad)
	local esHerradura = herradura.Visible
	local cantidad = if esHerradura then cantidadH else cantidadT
	local encendidos = math.floor(math.min(velocidad / velocidadTope, 1) * cantidad + 0.5)
	if numero ~= ultimaCifra then
		ultimaCifra = numero
		cifra.Text = tostring(numero)
		if esHerradura then
			-- La aguja: de un extremo del arco (0) al otro (el tope).
			aguja.Rotation = -H.Angulo / 2 + math.min(velocidad / velocidadTope, 1) * H.Angulo
		end
	end
	if encendidos ~= ultimosEncendidos then
		ultimosEncendidos = encendidos
		local lista: { Frame } = if esHerradura then segmentosH else barrasT
		local colores: { Color3 } = if esHerradura then coloresH else coloresT
		for i, s in lista do
			-- Apagados: casi transparentes (se ve el lugar, no tapan).
			s.BackgroundColor3 = if i <= encendidos then colores[i] else Colores.Gris
			s.BackgroundTransparency = if i <= encendidos then 0 else 0.6
		end
	end
	if turbo ~= ultimoTurbo then
		ultimoTurbo = turbo
		estrella.Visible = turbo
		recorteTajada.cara.BackgroundColor3 = if turbo then Colores.Rojo else Colores.Negro
		local escala = if turbo then Estilo.EscalaTurbo else 1
		if PreferenciasEfectos.reducidos() then
			escalaCifra.Scale = escala
		else
			EstiloRecortes.animar(escalaCifra, R.EntradaRapida, { Scale = escala })
		end
	end
end

local function pintarEstamina(m: BasePart?)
	local estamina = if m ~= nil then m:GetAttribute("Estamina") else nil
	local fraccion = if typeof(estamina) == "number" then math.clamp(estamina / ConfiguracionMulita.Estamina.Maxima, 0, 1) else 0
	local redondeada = math.floor(fraccion * 100 + 0.5)
	if redondeada == ultimaEstamina then
		return
	end
	ultimaEstamina = redondeada
	relleno.Size = UDim2.fromScale(fraccion, 1)
	relleno.BackgroundColor3 = if fraccion < Estilo.EstaminaBaja then Colores.Rojo else Colores.Amarillo
end

-- Medidor del pique: cuántos segmentos encendidos y de qué color. Lo que
-- se lee lo decide el servidor (PiqueCarga y PiqueHasta en la mulita).
local ultimoPique = ""
local function pintarPique(m: BasePart?)
	local n = Estilo.SegmentosPique
	local carga = if m ~= nil then m:GetAttribute("PiqueCarga") else nil
	local hasta = if m ~= nil then m:GetAttribute("PiqueHasta") else nil
	local encendidos = 0
	local activo = false
	if typeof(hasta) == "number" and Reloj.ahora() < hasta then
		-- Activo: se vacía de a un segmento (redondeado para arriba: el
		-- último se apaga justo cuando termina).
		activo = true
		local queda = (hasta - Reloj.ahora()) / ConfiguracionMulita.Pique.Duracion
		encendidos = math.clamp(math.ceil(queda * n), 0, n)
	elseif typeof(carga) == "number" then
		encendidos = math.clamp(math.floor(carga / ConfiguracionMulita.Pique.Maxima * n), 0, n)
	end
	local clave = (if activo then "R" else "B") .. encendidos
	if clave == ultimoPique then
		return
	end
	ultimoPique = clave
	for i, s in segmentosPique do
		local prendido = i <= encendidos
		s.cara.BackgroundColor3 = if not prendido then Colores.Negro elseif activo then Colores.Rojo else Colores.Blanco
	end
end

-- El texto de una casilla: el nombre y, la varilla, sus cargas ("×3").
local function textoPoder(poder: any, cargas: any): string?
	if typeof(poder) ~= "string" then
		return nil
	end
	return if typeof(cargas) == "number" then nombreVisible(poder) .. " ×" .. tostring(cargas) else nombreVisible(poder)
end

local ultimaReserva: string? = nil
local function pintarPoder(m: BasePart?)
	local texto = textoPoder(if m ~= nil then m:GetAttribute("Poder") else nil, if m ~= nil then m:GetAttribute("Cargas") else nil)
	local reserva = textoPoder(if m ~= nil then m:GetAttribute("PoderReserva") else nil, if m ~= nil then m:GetAttribute("CargasReserva") else nil)
	-- El botón cambia si agarras el mando: se revisa siempre (es barato).
	local tecla = Dispositivo.elegir({ teclado = "E para usar", mando = "X para usar", tactil = "Toca PODER" })
	local teclaCambio = Dispositivo.elegir({ teclado = "Q", mando = "B", tactil = "⇄" })
	if texto == ultimoPoder and reserva == ultimaReserva and teclaPoder.Text == tecla and teclaReserva.Text == teclaCambio then
		return
	end
	-- ¿Se cruzaron? (el activo de ahora era la reserva, y al revés)
	local cruce = texto ~= nil and reserva ~= nil and texto == ultimaReserva and reserva == ultimoPoder
	local nuevo = texto ~= nil and ultimoPoder == nil
	ultimoPoder = texto
	ultimaReserva = reserva
	insigniaReserva.soporte.Visible = reserva ~= nil
	nombreReserva.Text = reserva or ""
	teclaReserva.Text = teclaCambio
	if cruce and not PreferenciasEfectos.reducidos() then
		-- Cada una sale desde el lugar de la otra y llega a la suya.
		insigniaPoder.soporte.Position = casaReserva
		insigniaReserva.soporte.Position = casaPoder
		local info = TweenInfo.new(Estilo.CruceReserva, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(insigniaPoder.soporte, info, { Position = casaPoder }):Play()
		TweenService:Create(insigniaReserva.soporte, info, { Position = casaReserva }):Play()
	end
	insigniaPoder.soporte.Visible = texto ~= nil
	nombrePoder.Text = texto or ""
	teclaPoder.Text = tecla
	if nuevo then
		insigniaPoder.soporte.Rotation = Estilo.GiroPoder * 3
		EstiloRecortes.animar(insigniaPoder.soporte, R.EntradaNormal, { Rotation = Estilo.GiroPoder })
	end
end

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
	-- Solo mientras corres (o en la práctica): en el lobby, esa esquina es
	-- del panel de la sala de espera.
	local jugador = Players.LocalPlayer
	conjunto.Visible = jugador:GetAttribute("Corriendo") == true or jugador:GetAttribute("EnPractica") == true
	pintarEstamina(m)
	pintarPique(m)
	pintarPoder(m)
	if m == nil or m.Parent == nil then
		pieza.Parent = nil
		pintar(0, false)
		return
	end
	pieza.Parent = Workspace.CurrentCamera

	local v = m.AssemblyLinearVelocity
	local velocidad = Vector3.new(v.X, 0, v.Z).Magnitude

	local ahora = Reloj.ahora()
	local superTurbo = activo(m, "SuperTurboHasta", ahora)
	local turbo = superTurbo or activo(m, "TurboHasta", ahora)
	local reducidos = PreferenciasEfectos.reducidos()
	pintar(velocidad, turbo)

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
