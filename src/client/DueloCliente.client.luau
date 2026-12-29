--!strict
-- DueloCliente
-- Lo que ve y aprieta el jugador en un duelo de flechas (el evento "GO
-- BEYOND" y el poder "¡PIQUE!"), con el estilo de recortes (EstiloRecortes).
--
-- Si estás en el duelo:
--   1. Entrada: caen franjas torcidas, una por corredor (de arriba, de abajo,
--      de arriba…), cada una con su avatar y su mula, y encima el título de
--      letras recortadas ("¡PIQUE!", "¡TRIPLE PIQUE!", "¡PIQUE CUARTO DE
--      MULA!" o "GO BEYOND"). La pantalla queda tapada como mucho 0,6 s.
--   2. Las franjas se encogen a una banda arriba (no más del 18 % del alto)
--      con un marcador de 8 cuadritos por corredor; la de quien va ganando
--      se ensancha.
--   3. Las flechas van en una cinta negra abajo en el centro: la actual,
--      grande y blanca, con un aro que muestra el tiempo; las demás, chicas.
--      Al acertar se pone roja y sale "¡ESO!", "¡DALE!"…; al fallar, gris y
--      "¡UY!".
--   4. Al final, un letrero (como mucho un tercio de la pantalla) con el
--      ganador en silueta durante 1,5 s.
-- Si NO estás en el duelo: una tarjeta chica en el borde derecho ("¡PIQUE!"
-- con los que compiten, y al final "¡FULANO METIÓ EL PIQUE!"), y una marca
-- sobre la cabeza de los que compiten.
--
-- Mientras respondes sigues manejando tu mulita:
--   - teclado: responden las teclas que NO elegiste en Opciones → "Manejo"
--     (con WASD, la de siempre, responden las flechas; con Flechas, WASD);
--     las elegidas manejan (PreferenciasManejo);
--   - mando: responde la cruz; la palanca maneja;
--   - celular: se responde deslizando el dedo en la mitad DERECHA de la
--     pantalla (una capa transparente recibe el dedo y los botones de ese
--     lado se esconden); los de la izquierda siguen girando.
-- Cada respuesta se manda al servidor, que es quien decide si vale. Aquí se
-- muestran solo datos que manda el servidor: los aciertos de los rivales
-- llegan cuando se cierra cada flecha (mensaje "Marcador").
--
-- Con "efectos reducidos": sin sacudidas, sin rebotes y sin pelos que caen;
-- todo aparece y desaparece de una. En calidad baja, las franjas muestran la
-- foto del jugador en vez del avatar en 3D.

local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ColaTarjetas = require(ReplicatedStorage.Compartido.ColaTarjetas)
local ConfiguracionDuelo = require(ReplicatedStorage.Compartido.ConfiguracionDuelo)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local Formato = require(ReplicatedStorage.Compartido.Formato)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ReglasManejo = require(ReplicatedStorage.Compartido.ReglasManejo)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local Dispositivo = require(script.Parent.Dispositivo)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local EstiloRecortes = require(script.Parent.EstiloRecortes)
local EtiquetaInclinada = require(script.Parent.EtiquetaInclinada)
local InsigniaFlecha = require(script.Parent.InsigniaFlecha)
local PreferenciasManejo = require(script.Parent.PreferenciasManejo)
local TituloRecortado = require(script.Parent.TituloRecortado)
local VistaAvatar = require(script.Parent.VistaAvatar)

local C = ConfiguracionDuelo
local Estilo = ConfiguracionInterfaz.Duelo
local EstiloTarjeta = ConfiguracionInterfaz.Tarjetas
local Marca = ConfiguracionInterfaz.MarcaCabeza
local R = ConfiguracionRecortes
local Colores = EstiloRecortes.Colores
local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local TeclaDuelo = Remotos:WaitForChild("TeclaDuelo") :: RemoteEvent
local AvisoDuelo = Remotos:WaitForChild("AvisoDuelo") :: RemoteEvent

-- Cómo se dibuja cada flecha. Triángulos de GothamBlack (las flechas finas
-- "↑" podrían salir como un cuadradito vacío).
local DIBUJO: { [string]: string } = { Arriba = "▲", Derecha = "▶", Abajo = "▼", Izquierda = "◀" }
-- Si en el teclado responde WASD (opción "Flechas"), se muestra la letra.
local LETRA: { [string]: string } = { Arriba = "W", Derecha = "D", Abajo = "S", Izquierda = "A" }

local function dibujo(simbolo: string): string
	if Dispositivo.actual() == "teclado" and PreferenciasManejo.opcion() == "Flechas" then
		return LETRA[simbolo] or "?"
	end
	return DIBUJO[simbolo] or "?"
end

local function reducidos(): boolean
	return EstiloRecortes.reducidos()
end

-- ── Pantalla ─────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
-- Cada hijo encima de su padre: los recortes (sombra, cara, texto) cuentan con eso.
pantalla.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Duelo"
pantalla.ResetOnSpawn = false
-- Las franjas tapan la pantalla entera (también la barra de arriba de Roblox).
pantalla.IgnoreGuiInset = true
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Duelo
pantalla.Parent = jugador:WaitForChild("PlayerGui")

-- Lo que no debe quedar debajo de la muesca de un celular (la cinta, las
-- tarjetas y el letrero) va en otra hoja, que respeta las zonas seguras.
local segura = Instance.new("ScreenGui")
-- Cada hijo encima de su padre: los recortes (sombra, cara, texto) cuentan con eso.
segura.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
EscalaInterfaz.aplicar(segura)
segura.Name = "DueloSeguro"
segura.ResetOnSpawn = false
segura.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
segura.DisplayOrder = ConfiguracionInterfaz.Capas.Duelo
segura.Parent = jugador:WaitForChild("PlayerGui")

-- La capa transparente que recibe el dedo en el celular (encima de los otros
-- botones). Solo la mitad derecha: en la izquierda siguen los de girar.
local capaDedo = Instance.new("TextButton")
capaDedo.Name = "CapaDedo"
capaDedo.Position = UDim2.fromScale(0.5, 0)
capaDedo.Size = UDim2.fromScale(0.5, 1)
capaDedo.BackgroundTransparency = 1
capaDedo.Text = ""
capaDedo.AutoButtonColor = false
capaDedo.ZIndex = 1
capaDedo.Visible = false
capaDedo.Parent = pantalla

-- ── Las franjas (el telón) ───────────────────────────────────────────────────
-- Un marco que llena la pantalla y, al encogerse, pasa a ser la banda de
-- arriba. Las franjas van adentro, en proporción: se encogen con él.
local telon = Instance.new("Frame")
telon.Name = "Telon"
telon.BackgroundTransparency = 1
telon.Size = UDim2.fromScale(1, 1)
telon.ZIndex = 10
telon.Visible = false
telon.Parent = pantalla

local marcoTitulo = Instance.new("Frame")
marcoTitulo.Name = "Titulo"
marcoTitulo.BackgroundTransparency = 1
marcoTitulo.Size = UDim2.fromScale(1, 1)
marcoTitulo.ZIndex = 20
marcoTitulo.Parent = pantalla

type Participante = { Nombre: string, UserId: number?, Mulita: string?, Aciertos: number }

type Franja = {
	quien: Participante,
	soporte: Frame,
	cara: Frame,
	cuadros: { Frame },
	vista: GuiObject?,
	peso: number,
	numero: number,
}

local franjas: { Franja } = {}
local franjaDe: { [string]: Franja } = {}
local FONDOS = { Colores.Negro, Colores.Blanco, Colores.Rojo }

-- Acomoda las franjas una al lado de la otra según su peso (la del que va
-- ganando pesa más). "animar": se desliza a su lugar nuevo.
local function acomodar(animar: boolean)
	local suma = 0
	for _, f in franjas do
		suma += f.peso
	end
	local x = 0
	for _, f in franjas do
		local ancho = f.peso / math.max(suma, 1e-3)
		local posicion = UDim2.fromScale(x + ancho / 2, 0.5)
		local tamano = UDim2.fromScale(ancho + Estilo.SobranteFranja, Estilo.AltoFranja)
		if animar and not reducidos() then
			TweenService:Create(f.soporte, TweenInfo.new(R.EntradaNormal, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = posicion, Size = tamano }):Play()
		else
			f.soporte.Position = posicion
			f.soporte.Size = tamano
		end
		x += ancho
	end
end

local function borrarFranjas()
	for _, f in franjas do
		f.soporte:Destroy()
	end
	table.clear(franjas)
	table.clear(franjaDe)
end

-- Una franja: fondo de color con borde blanco, el avatar (o su foto), el
-- nombre en una etiqueta y los 8 cuadritos del marcador.
local function crearFranja(quien: Participante, numero: number, flechas: number): Franja
	local fondo = FONDOS[(numero - 1) % #FONDOS + 1]
	local recorte = EstiloRecortes.recorte("Franja" .. numero, fondo, UDim2.fromScale(0.3, Estilo.AltoFranja), telon)
	local soporte = recorte.soporte
	soporte.AnchorPoint = Vector2.new(0.5, 0.5)
	soporte.Rotation = Estilo.GiroFranja
	soporte.ZIndex = 10
	-- El avatar en 3D, salvo en calidad baja o si su mulita no llegó a este
	-- cliente: entonces, su foto.
	local mulita = VistaAvatar.mulita(quien.Mulita)
	local vista: GuiObject? = nil
	if mulita ~= nil and CalidadGrafica.nombre() ~= "Baja" then
		vista = VistaAvatar.ventana(mulita, Estilo.GiroFranja, recorte.cara)
	end
	if vista == nil then
		local foto = VistaAvatar.foto(quien.UserId, quien.Nombre, recorte.cara)
		foto.AnchorPoint = Vector2.new(0.5, 0.5)
		foto.Position = UDim2.fromScale(0.5, 0.38)
		foto.Size = UDim2.fromScale(0.7, 0.4)
		local proporcion = Instance.new("UIAspectRatioConstraint")
		proporcion.Parent = foto
		vista = foto
	end
	local v = vista :: GuiObject
	v.ZIndex = 3
	-- El nombre, en una etiqueta torcida abajo de la franja.
	local fondoNombre = if fondo == Colores.Blanco then Colores.Negro else Colores.Blanco
	local letraNombre = if fondo == Colores.Blanco then Colores.Blanco else Colores.Negro
	local nombre = EtiquetaInclinada.crear(string.upper(quien.Nombre), {
		fondo = fondoNombre,
		letra = letraNombre,
		escala = Vector2.new(0.8, 0.16),
		giro = if numero % 2 == 0 then 3 else -3,
	}, recorte.cara)
	nombre.soporte.AnchorPoint = Vector2.new(0.5, 0.5)
	nombre.soporte.Position = UDim2.fromScale(0.5, 0.62)
	nombre.soporte.ZIndex = 5
	-- El marcador: 8 cuadritos que se llenan de amarillo con cada acierto.
	local fila = Instance.new("Frame")
	fila.Name = "Marcador"
	fila.AnchorPoint = Vector2.new(0.5, 0.5)
	fila.Position = UDim2.fromScale(0.5, 0.8)
	fila.Size = UDim2.fromScale(0.8, 0.08)
	fila.BackgroundTransparency = 1
	fila.ZIndex = 5
	fila.Parent = recorte.cara
	local cuadros: { Frame } = {}
	for i = 1, flechas do
		local q = Instance.new("Frame")
		q.Name = "Cuadro" .. i
		q.Position = UDim2.fromScale((i - 1) / flechas, 0)
		q.Size = UDim2.new(1 / flechas, -3, 1, 0)
		q.BackgroundColor3 = Colores.Negro
		q.BorderSizePixel = 0
		q.ZIndex = 6
		q.Parent = fila
		EstiloRecortes.borde(q, Colores.Blanco, 1)
		table.insert(cuadros, q)
	end
	local f: Franja = {
		quien = quien,
		soporte = soporte,
		cara = recorte.cara,
		cuadros = cuadros,
		vista = vista,
		peso = 1,
		numero = numero,
	}
	return f
end

local function pintarMarcador(f: Franja)
	for i, q in f.cuadros do
		q.BackgroundColor3 = if i <= f.quien.Aciertos then Colores.Amarillo else Colores.Negro
	end
end

-- El que va ganando (solo si va solo adelante) ensancha su franja.
local function marcarLider()
	local mejor, cuantos = 0, 0
	for _, f in franjas do
		if f.quien.Aciertos > mejor then
			mejor, cuantos = f.quien.Aciertos, 1
		elseif f.quien.Aciertos == mejor then
			cuantos += 1
		end
	end
	local cambio = false
	for _, f in franjas do
		local peso = if mejor > 0 and cuantos == 1 and f.quien.Aciertos == mejor then Estilo.EnsancheLider else 1
		if peso ~= f.peso then
			f.peso = peso
			cambio = true
		end
	end
	if cambio then
		acomodar(true)
	end
end

-- ── La cinta de flechas ──────────────────────────────────────────────────────
local cinta = EstiloRecortes.recorte("Cinta", Colores.Negro, UDim2.fromOffset(100, Estilo.AltoCinta), segura)
cinta.soporte.AnchorPoint = Vector2.new(0.5, 0.5)
cinta.soporte.Position = UDim2.new(0.5, 0, 1, -Estilo.CintaDesdeAbajo)
cinta.soporte.Rotation = Estilo.GiroCinta
cinta.soporte.Visible = false
local escalaCinta = Instance.new("UIScale")
escalaCinta.Parent = cinta.soporte

-- Las 8 insignias se crean una vez y se reusan en cada duelo.
local insignias: { InsigniaFlecha.Insignia } = {}
for i = 1, C.Flechas do
	local insignia = InsigniaFlecha.crear("Flecha" .. i, Estilo.TamanoActual, if i % 2 == 0 then 4 else -4, cinta.cara)
	insignia.soporte.ZIndex = 4
	table.insert(insignias, insignia)
end

-- Lo que sale al acertar o fallar, encima de la flecha actual.
local grito = EtiquetaInclinada.crear("¡ESO!", { fondo = Colores.Rojo, alto = Estilo.TamanoGrito, ancho = Estilo.TamanoGrito * 3, grito = true }, segura)
grito.soporte.AnchorPoint = Vector2.new(0.5, 1)
grito.soporte.Visible = false
local escalaGrito = Instance.new("UIScale")
escalaGrito.Parent = grito.soporte

-- La ayuda ("Responde cada flecha: …"), encima de la cinta.
local ayuda = EtiquetaInclinada.crear("", { fondo = Colores.Blanco, letra = Colores.Negro, alto = Estilo.TamanoAyuda + 12, ancho = 520, giro = 2 }, segura)
ayuda.soporte.AnchorPoint = Vector2.new(0.5, 1)
ayuda.soporte.Position = UDim2.new(0.5, 0, 1, -(Estilo.CintaDesdeAbajo + Estilo.AltoCinta / 2 + 22))
ayuda.soporte.Visible = false

-- Estado de cada flecha: nil (todavía no salió), "actual", "acierto" o "fallo".
local estadoFlecha: { [number]: InsigniaFlecha.Estado } = {}
local simboloFlecha: { [number]: string } = {}

-- Acomoda las insignias en la cinta: la actual grande, las demás chicas.
local function pintarCinta(actual: number, total: number)
	local x = Estilo.SeparacionFlechas * 2
	for i, insignia in insignias do
		insignia.soporte.Visible = i <= total
		if i > total then
			continue
		end
		local estado: InsigniaFlecha.Estado = estadoFlecha[i] or "siguiente"
		local grande = i == actual and estado == "actual"
		local tamano = if grande then Estilo.TamanoActual else Estilo.TamanoSiguiente
		insignia.soporte.Size = UDim2.fromOffset(tamano, tamano)
		insignia.soporte.Position = UDim2.new(0, x + tamano / 2, 0.5, 0)
		insignia.fijar(simboloFlecha[i] or "", estado)
		x += tamano + Estilo.SeparacionFlechas
	end
	cinta.soporte.Size = UDim2.fromOffset(x + Estilo.SeparacionFlechas, Estilo.AltoCinta)
end

local function posicionDeFlecha(i: number): UDim2
	-- Encima de la insignia i (en la hoja segura): la cinta está centrada.
	local insignia = insignias[i]
	local ancho = cinta.soporte.Size.X.Offset
	local x = insignia.soporte.Position.X.Offset - ancho / 2
	return UDim2.new(0.5, x, 1, -(Estilo.CintaDesdeAbajo + Estilo.TamanoActual / 2 + 26))
end

local gritoHasta = 0
local function gritar(texto: string, i: number, acierto: boolean)
	grito.texto.Text = texto
	EtiquetaInclinada.pintar(grito, if acierto then Colores.Rojo else Colores.Gris, if acierto then Colores.Blanco else Colores.Negro)
	grito.soporte.Position = posicionDeFlecha(i)
	grito.soporte.Rotation = if acierto then -6 else 5
	grito.soporte.Visible = true
	gritoHasta = os.clock() + Estilo.DuracionGrito
	escalaGrito.Scale = if reducidos() then 1 else 1.6
	EstiloRecortes.animar(escalaGrito, R.EntradaRapida, { Scale = 1 })
end

-- ── El letrero del final ─────────────────────────────────────────────────────
local letrero = EstiloRecortes.recorte("Letrero", Colores.Rojo, UDim2.fromScale(Estilo.AnchoLetrero, Estilo.AltoLetrero), segura)
letrero.soporte.AnchorPoint = Vector2.new(0.5, 0.5)
letrero.soporte.Position = UDim2.fromScale(0.5, Estilo.AlturaLetrero + Estilo.AltoLetrero / 2)
letrero.soporte.Rotation = -3
letrero.soporte.Visible = false
local escalaLetrero = Instance.new("UIScale")
escalaLetrero.Parent = letrero.soporte
-- Las siluetas (una, o tres en el evento), a la izquierda.
local siluetas = Instance.new("Frame")
siluetas.Name = "Siluetas"
siluetas.BackgroundTransparency = 1
siluetas.Position = UDim2.fromScale(0.02, 0.05)
siluetas.Size = UDim2.fromScale(0.34, 0.9)
siluetas.ZIndex = 3
siluetas.Parent = letrero.cara
-- El título va en un marco aparte: se arma de nuevo en cada resultado.
local marcoTituloLetrero = Instance.new("Frame")
marcoTituloLetrero.Name = "MarcoTitulo"
marcoTituloLetrero.BackgroundTransparency = 1
marcoTituloLetrero.Position = UDim2.fromScale(0.38, 0.08)
marcoTituloLetrero.Size = UDim2.fromScale(0.6, 0.45)
marcoTituloLetrero.ZIndex = 4
marcoTituloLetrero.Parent = letrero.cara
local detalle = EstiloRecortes.texto("Detalle", "", Colores.Blanco, letrero.cara)
detalle.Position = UDim2.fromScale(0.38, 0.56)
detalle.Size = UDim2.fromScale(0.58, 0.36)
detalle.TextWrapped = true
detalle.ZIndex = 4
EstiloRecortes.borde(detalle, Colores.Negro, 2, true)
local tituloLetrero: TituloRecortado.Titulo? = nil
local letreroHasta = 0

-- Los pelos que caen con "¡DEJÓ EL PELERO!" (se crean una vez).
local pelos: { Frame } = {}
for i = 1, Estilo.Pelos do
	local pelo = Instance.new("Frame")
	pelo.Name = "Pelo" .. i
	pelo.Size = UDim2.fromOffset(3, 18)
	pelo.BackgroundColor3 = Estilo.ColorPelo
	pelo.BorderSizePixel = 0
	pelo.ZIndex = 6
	pelo.Visible = false
	pelo.Parent = letrero.cara
	table.insert(pelos, pelo)
end

local function soltarPelos()
	if reducidos() then
		return
	end
	local azar = Random.new()
	for _, pelo in pelos do
		pelo.Visible = true
		pelo.Position = UDim2.fromScale(azar:NextNumber(), -0.1)
		pelo.Rotation = azar:NextNumber() * 60 - 30
		local destino = UDim2.new(pelo.Position.X.Scale + azar:NextNumber() * 0.1 - 0.05, 0, 1.05, 0)
		TweenService:Create(pelo, TweenInfo.new(0.7 + azar:NextNumber() * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = destino,
			Rotation = pelo.Rotation + azar:NextNumber() * 180 - 90,
		}):Play()
	end
end

local function borrarSiluetas()
	for _, hijo in siluetas:GetChildren() do
		hijo:Destroy()
	end
end

-- Una silueta del participante (de su carromula, o de su foto).
local function silueta(quien: Participante, posicion: UDim2, tamano: UDim2)
	local marco = Instance.new("Frame")
	marco.Name = "Silueta"
	marco.BackgroundTransparency = 1
	marco.Position = posicion
	marco.Size = tamano
	marco.ZIndex = 3
	marco.Parent = siluetas
	local mulita = VistaAvatar.mulita(quien.Mulita)
	local vista: GuiObject? = nil
	if mulita ~= nil and CalidadGrafica.nombre() ~= "Baja" then
		vista = VistaAvatar.ventana(mulita, letrero.soporte.Rotation, marco)
	end
	if vista == nil then
		vista = VistaAvatar.foto(quien.UserId, quien.Nombre, marco)
	end
	local v = vista :: GuiObject
	v.ZIndex = 3
	VistaAvatar.silueta(v)
end

local function mostrarLetrero(titulo: string, texto: string, quienes: { Participante }, perfecto: boolean)
	borrarSiluetas()
	if tituloLetrero ~= nil then
		tituloLetrero.destruir()
	end
	local t = TituloRecortado.crear(titulo, Estilo.AltoTituloLetrero, marcoTituloLetrero)
	-- Si el título es más ancho que su lugar, se achica entero.
	local escalaTitulo = Instance.new("UIScale")
	escalaTitulo.Parent = t.marco
	t.marco.AnchorPoint = Vector2.new(0.5, 0.5)
	t.marco.Position = UDim2.fromScale(0.5, 0.5)
	tituloLetrero = t
	detalle.Text = texto
	for i, quien in quienes do
		local n = #quienes
		silueta(quien, UDim2.fromScale(0, (i - 1) / n), UDim2.fromScale(1, 1 / n))
	end
	letrero.soporte.Visible = true
	letreroHasta = os.clock() + Estilo.DuracionLetrero
	escalaLetrero.Scale = if reducidos() then 1 else 0.6
	EstiloRecortes.animar(escalaLetrero, R.EntradaNormal, { Scale = 1 })
	-- El ancho real del lugar del título, ya con el letrero en pantalla.
	task.defer(function()
		local lugar = marcoTituloLetrero.AbsoluteSize.X / math.max(EscalaInterfaz.valor(), 0.01)
		escalaTitulo.Scale = math.min(1, lugar / math.max(t.ancho, 1))
		t.caer()
	end)
	EstiloRecortes.sacudir(letrero.soporte)
	for _, pelo in pelos do
		pelo.Visible = false
	end
	if perfecto then
		soltarPelos()
	end
end

-- ── Tarjetas del borde (para los que no están en el duelo) ──────────────────
local tarjeta = EstiloRecortes.recorte("Tarjeta", Colores.Negro, UDim2.fromScale(EstiloTarjeta.Ancho, EstiloTarjeta.Alto), segura)
tarjeta.soporte.AnchorPoint = Vector2.new(1, 0)
local fuera = UDim2.new(1 + EstiloTarjeta.Ancho + 0.05, 0, EstiloTarjeta.Arriba, 0)
local dentro = UDim2.new(1, -16, EstiloTarjeta.Arriba, 0)
tarjeta.soporte.Position = fuera
tarjeta.soporte.Rotation = EstiloTarjeta.Giro
tarjeta.soporte.Visible = false
-- Las fotos de los que compiten, a la izquierda.
local fotosTarjeta = Instance.new("Frame")
fotosTarjeta.Name = "Fotos"
fotosTarjeta.BackgroundTransparency = 1
fotosTarjeta.Position = UDim2.fromScale(0.03, 0.1)
fotosTarjeta.Size = UDim2.fromScale(0.4, 0.8)
fotosTarjeta.ZIndex = 3
fotosTarjeta.Parent = tarjeta.cara
local palabraTarjeta = EstiloRecortes.texto("Palabra", "", Colores.Blanco, tarjeta.cara, true)
palabraTarjeta.Position = UDim2.fromScale(0.45, 0.06)
palabraTarjeta.Size = UDim2.fromScale(0.52, 0.5)
palabraTarjeta.ZIndex = 4
local nombresTarjeta = EstiloRecortes.texto("Nombres", "", Colores.Blanco, tarjeta.cara)
nombresTarjeta.Position = UDim2.fromScale(0.45, 0.58)
nombresTarjeta.Size = UDim2.fromScale(0.52, 0.34)
nombresTarjeta.ZIndex = 4
-- La raya roja que la cruza de golpe.
local raya = Instance.new("Frame")
raya.Name = "Raya"
raya.AnchorPoint = Vector2.new(0, 0.5)
raya.Position = UDim2.fromScale(-0.05, 0.5)
raya.Size = UDim2.new(0, 0, 0.16, 0)
raya.Rotation = -8
raya.BackgroundColor3 = Colores.Rojo
raya.BorderSizePixel = 0
raya.ZIndex = 5
raya.Parent = tarjeta.cara

type DatosTarjeta = { palabra: string, nombres: string, quienes: { Participante }, conRaya: boolean, fondo: Color3 }
local cola = ColaTarjetas.nueva(EstiloTarjeta.Vejez, EstiloTarjeta.Maximo) :: ColaTarjetas.Cola<DatosTarjeta>

local function pedirTarjeta(datos: DatosTarjeta)
	ColaTarjetas.agregar(cola, datos, os.clock())
end

local function mostrarTarjeta(datos: DatosTarjeta)
	for _, hijo in fotosTarjeta:GetChildren() do
		hijo:Destroy()
	end
	local n = math.max(#datos.quienes, 1)
	for i, quien in datos.quienes do
		local marco = Instance.new("Frame")
		marco.BackgroundTransparency = 1
		marco.Position = UDim2.fromScale((i - 1) / n, 0)
		marco.Size = UDim2.fromScale(1 / n, 1)
		marco.ZIndex = 3
		marco.Parent = fotosTarjeta
		local foto = VistaAvatar.foto(quien.UserId, quien.Nombre, marco)
		foto.ZIndex = 3
	end
	tarjeta.cara.BackgroundColor3 = datos.fondo
	palabraTarjeta.Text = datos.palabra
	nombresTarjeta.Text = datos.nombres
	tarjeta.soporte.Visible = true
	raya.Size = UDim2.new(0, 0, 0.16, 0)
	if reducidos() then
		tarjeta.soporte.Position = dentro
		if datos.conRaya then
			raya.Size = UDim2.new(1.1, 0, 0.16, 0)
		end
		return
	end
	tarjeta.soporte.Position = fuera
	local entrada = TweenService:Create(tarjeta.soporte, TweenInfo.new(EstiloTarjeta.Entrada, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = dentro })
	entrada:Play()
	if datos.conRaya then
		entrada.Completed:Once(function()
			TweenService:Create(raya, TweenInfo.new(EstiloTarjeta.Raya, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1.1, 0, 0.16, 0) }):Play()
		end)
	end
end

local function esconderTarjeta()
	if not tarjeta.soporte.Visible then
		return
	end
	if reducidos() then
		tarjeta.soporte.Visible = false
		return
	end
	local salida = TweenService:Create(tarjeta.soporte, TweenInfo.new(EstiloTarjeta.Salida, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = fuera })
	salida.Completed:Once(function()
		if not ColaTarjetas.mostrando(cola, os.clock()) then
			tarjeta.soporte.Visible = false
		end
	end)
	salida:Play()
end

-- ── La marca sobre la cabeza de los que compiten ─────────────────────────────
local marcas: { BillboardGui } = {}

local function quitarMarcas()
	for _, m in marcas do
		m:Destroy()
	end
	table.clear(marcas)
end

local function ponerMarcas(lista: { Participante })
	quitarMarcas()
	for _, quien in lista do
		local mulita = VistaAvatar.mulita(quien.Mulita)
		-- La tuya no: la tienes delante y te taparía el camino.
		if mulita == nil or quien.UserId == jugador.UserId then
			continue
		end
		local cartel = Instance.new("BillboardGui")
		cartel.Name = "MarcaPique"
		cartel.Size = UDim2.fromScale(Marca.Ancho, Marca.Alto)
		cartel.StudsOffset = Vector3.new(0, Marca.Altura, 0)
		cartel.MaxDistance = Marca.DistanciaMaxima
		cartel.LightInfluence = 0
		cartel.Adornee = mulita
		local etiqueta = EtiquetaInclinada.crear("¡PIQUE!", { fondo = Colores.Rojo, escala = Vector2.new(0.92, 0.85), giro = -4, grito = true }, cartel)
		etiqueta.soporte.Position = UDim2.fromScale(0.04, 0.05)
		cartel.Parent = pantalla
		table.insert(marcas, cartel)
	end
end

-- ── Estado del duelo ─────────────────────────────────────────────────────────
local participo = false
local esEvento = false
local tiempos: { number } = {}
local total = 0
local indiceActual = 0
local cierraActual = 0
local respondida: { [number]: boolean } = {}
local misAciertos = 0
local inicioLocal = 0
local encogido = false
local tituloGrande: TituloRecortado.Titulo? = nil
local quienesDuelo: { Participante } = {}
-- Cada duelo nuevo cambia este número: así una animación con espera de un
-- duelo viejo sabe que ya no le toca.
local turno = 0

-- ── Responder ────────────────────────────────────────────────────────────────
local function responder(simbolo: string)
	if not participo or indiceActual == 0 or respondida[indiceActual] then
		return
	end
	-- Una sola respuesta por flecha (el servidor también lo controla).
	respondida[indiceActual] = true
	TeclaDuelo:FireServer(indiceActual, simbolo)
end

local function alTecla(_accion: string, estado: Enum.UserInputState, entrada: InputObject): Enum.ContextActionResult
	-- Solo cuentan las teclas que responden con la opción elegida, y nunca
	-- una que ya estaba apretada al empezar (PreferenciasManejo la bloquea
	-- hasta que la sueltes). Las que manejan siguen de largo.
	local simbolo = PreferenciasManejo.respuesta(entrada.KeyCode)
	if simbolo == nil then
		return Enum.ContextActionResult.Pass
	end
	if estado == Enum.UserInputState.Begin then
		responder(simbolo)
	end
	-- Sink: mientras dura el duelo, las teclas de responder no hacen otra cosa.
	return Enum.ContextActionResult.Sink
end

local function escuchar(si: boolean)
	PreferenciasManejo.marcarRespondiendo(si)
	if si then
		local lista = {}
		for _, nombre in ReglasManejo.Teclas do
			table.insert(lista, (Enum.KeyCode :: any)[nombre])
		end
		ContextActionService:BindActionAtPriority("RespuestaDuelo", alTecla, false, Enum.ContextActionPriority.High.Value, table.unpack(lista))
	else
		ContextActionService:UnbindAction("RespuestaDuelo")
	end
	-- La capa para deslizar y los botones de la derecha, solo en el celular.
	capaDedo.Visible = si and ControlesTactiles.activos()
	ControlesTactiles.modoDuelo(si)
end

-- Celular: deslizar el dedo. Se anota dónde apoyó cada dedo y, apenas se
-- movió DeslizarMinimo puntos, cuenta la dirección en que más se movió (sin
-- esperar a que lo levante: en las últimas flechas cada décima cuenta).
local inicioDedo: { [InputObject]: Vector3? } = {}
capaDedo.InputBegan:Connect(function(entrada: InputObject)
	if entrada.UserInputType == Enum.UserInputType.Touch then
		inicioDedo[entrada] = entrada.Position
	end
end)
UserInputService.TouchMoved:Connect(function(entrada: InputObject)
	local inicio = inicioDedo[entrada]
	if inicio == nil then
		return
	end
	local d = entrada.Position - inicio
	if math.max(math.abs(d.X), math.abs(d.Y)) < C.DeslizarMinimo then
		return
	end
	inicioDedo[entrada] = nil
	if math.abs(d.X) > math.abs(d.Y) then
		responder(if d.X > 0 then "Derecha" else "Izquierda")
	else
		-- En la pantalla, Y crece hacia abajo.
		responder(if d.Y > 0 then "Abajo" else "Arriba")
	end
end)
UserInputService.TouchEnded:Connect(function(entrada: InputObject)
	inicioDedo[entrada] = nil
end)

-- ── Entrada, banda y salida ──────────────────────────────────────────────────

-- Las franjas se encogen a la banda de arriba; el título se va.
local function encoger()
	if encogido then
		return
	end
	encogido = true
	local posicion = UDim2.fromScale(Estilo.BandaX, 0)
	local tamano = UDim2.fromScale(Estilo.BandaAncho, Estilo.BandaAlto)
	if reducidos() then
		telon.Position = posicion
		telon.Size = tamano
	else
		TweenService:Create(telon, TweenInfo.new(Estilo.Encoger, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = posicion, Size = tamano }):Play()
	end
	local t = tituloGrande
	if t ~= nil then
		tituloGrande = nil
		t.destruir()
	end
	-- La cinta entra desde abajo.
	cinta.soporte.Visible = true
	escalaCinta.Scale = if reducidos() then 1 else 0.5
	EstiloRecortes.animar(escalaCinta, R.EntradaNormal, { Scale = 1 })
	ayuda.soporte.Visible = true
end

local function terminar()
	turno += 1
	participo = false
	indiceActual = 0
	escuchar(false)
	encogido = false
	local t = tituloGrande
	if t ~= nil then
		tituloGrande = nil
		t.destruir()
	end
	-- Las franjas se van para arriba y se destruyen (con sus copias 3D).
	if telon.Visible and not reducidos() then
		local este = turno
		local salida = TweenService:Create(telon, TweenInfo.new(R.EntradaRapida, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(Estilo.BandaX, -Estilo.BandaAlto * 1.5) })
		salida.Completed:Once(function()
			if este == turno then
				telon.Visible = false
				borrarFranjas()
			end
		end)
		salida:Play()
	else
		telon.Visible = false
		borrarFranjas()
	end
	cinta.soporte.Visible = false
	ayuda.soporte.Visible = false
	grito.soporte.Visible = false
	quitarMarcas()
	table.clear(inicioDedo)
end

-- Los que se ven en las franjas: todos en el pique; en el evento, tú y los
-- que van más cerca de ti.
local function elegirFranjas(lista: { Participante }): { Participante }
	local yo: Participante? = nil
	local otros: { Participante } = {}
	for _, p in lista do
		if p.UserId == jugador.UserId then
			yo = p
		else
			table.insert(otros, p)
		end
	end
	if esEvento then
		local mia = if yo ~= nil then VistaAvatar.mulita(yo.Mulita) else nil
		local distancia: { [Participante]: number } = {}
		for _, p in otros do
			local suya = VistaAvatar.mulita(p.Mulita)
			distancia[p] = if mia ~= nil and suya ~= nil then (suya.Position - mia.Position).Magnitude else math.huge
		end
		table.sort(otros, function(a, b)
			return distancia[a] < distancia[b]
		end)
		while #otros > Estilo.CercanosEvento do
			table.remove(otros)
		end
	end
	-- Tú, primero (a la izquierda).
	local elegidos: { Participante } = {}
	if yo ~= nil then
		table.insert(elegidos, yo)
	end
	for _, p in otros do
		table.insert(elegidos, p)
	end
	return elegidos
end

local function entrar(lista: { Participante }, flechas: number)
	borrarFranjas()
	telon.Position = UDim2.fromScale(0, 0)
	telon.Size = UDim2.fromScale(1, 1)
	telon.Visible = true
	for i, quien in elegirFranjas(lista) do
		local f = crearFranja(quien, i, flechas)
		table.insert(franjas, f)
		franjaDe[quien.Nombre] = f
		pintarMarcador(f)
	end
	acomodar(false)
	-- Cada franja cae por turno: de arriba, de abajo, de arriba…
	for i, f in franjas do
		local destino = f.soporte.Position
		if reducidos() then
			continue
		end
		local desdeArriba = i % 2 == 1
		f.soporte.Position = UDim2.fromScale(destino.X.Scale, if desdeArriba then -1 else 2)
		local este = turno
		task.delay((i - 1) * Estilo.EntreFranjas, function()
			if este ~= turno then
				return
			end
			TweenService:Create(f.soporte, TweenInfo.new(Estilo.EntradaFranja, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = destino }):Play()
		end)
	end
	-- El título encima, después de la primera franja.
	local nombreTitulo = if esEvento then C.Evento.Frase else (Estilo.Titulos[#lista] or "¡PIQUE!")
	local t = TituloRecortado.crear(nombreTitulo, Estilo.AltoTitulo, marcoTitulo)
	t.marco.AnchorPoint = Vector2.new(0.5, 0.5)
	t.marco.Position = UDim2.fromScale(0.5, Estilo.AlturaTitulo)
	t.marco.ZIndex = 20
	-- Si no entra a lo ancho, se achica entero.
	local escala = Instance.new("UIScale")
	local anchoPantalla = pantalla.AbsoluteSize.X / math.max(EscalaInterfaz.valor(), 0.01)
	escala.Scale = math.min(1, anchoPantalla * 0.9 / math.max(t.ancho, 1))
	escala.Parent = t.marco
	t.esconder()
	tituloGrande = t
	local este = turno
	task.delay(if reducidos() then 0 else Estilo.EntreFranjas, function()
		if este ~= turno or tituloGrande ~= t then
			return
		end
		-- Que termine de caer antes de encogerse: con un título largo, las
		-- letras caen más seguido (TituloMaximo).
		local letras = math.max((utf8.len(nombreTitulo) or 1) - 1, 1)
		local cada = math.min(R.Titulo.EntreLetras, math.max(Estilo.TituloMaximo - R.Titulo.DuracionCaida, 0) / letras)
		local dura = t.caer(cada)
		task.delay(dura, function()
			if este == turno and tituloGrande == t then
				EstiloRecortes.sacudir(t.marco)
			end
		end)
	end)
	-- A los TapadoEntero segundos, todo se encoge.
	task.delay(Estilo.TapadoEntero, function()
		if este == turno then
			encoger()
		end
	end)
end

local function aParticipantes(crudo: any): { Participante }
	local lista: { Participante } = {}
	if typeof(crudo) ~= "table" then
		return lista
	end
	for _, p in crudo do
		if typeof(p) == "table" and typeof(p.Nombre) == "string" then
			table.insert(lista, {
				Nombre = p.Nombre,
				UserId = if typeof(p.UserId) == "number" then p.UserId else nil,
				Mulita = if typeof(p.Mulita) == "string" then p.Mulita else nil,
				Aciertos = if typeof(p.Aciertos) == "number" then p.Aciertos else 0,
			})
		end
	end
	return lista
end

local function nombresDe(lista: { Participante }): string
	local nombres = {}
	for _, p in lista do
		table.insert(nombres, p.Nombre)
	end
	return table.concat(nombres, " · ")
end

local function alEmpezar(datos: any)
	if typeof(datos) ~= "table" then
		return
	end
	terminar()
	local lista = aParticipantes(datos.Participantes)
	local estoy = false
	for _, p in lista do
		if p.UserId == jugador.UserId then
			estoy = true
		end
	end
	esEvento = datos.Tipo == "Evento"
	tiempos = if typeof(datos.Tiempos) == "table" then datos.Tiempos else {}
	total = math.min(if typeof(datos.Flechas) == "number" then datos.Flechas else C.Flechas, #insignias)
	table.clear(respondida)
	table.clear(estadoFlecha)
	table.clear(simboloFlecha)
	misAciertos = 0
	indiceActual = 0
	participo = estoy
	quienesDuelo = lista
	inicioLocal = os.clock()

	if not esEvento then
		ponerMarcas(lista)
	end
	if not estoy then
		-- Un duelo de otros (o ya terminaste la carrera): la tarjeta del borde.
		pedirTarjeta({
			palabra = if esEvento then C.Evento.Frase else "¡PIQUE!",
			nombres = if esEvento then "" else nombresDe(lista),
			quienes = if esEvento then {} else lista,
			conRaya = true,
			fondo = Colores.Negro,
		})
		return
	end
	pintarCinta(0, total)
	-- Con qué se responde, según con qué se juega y la opción ("las
	-- flechas", "W A S D", "la cruz del mando", "desliza a la derecha").
	ayuda.texto.Text = "Responde cada flecha: " .. PreferenciasManejo.textoRespuesta(Dispositivo.actual())
	entrar(lista, total)
	escuchar(true)
end

local function alFlecha(indice: any, simbolo: any, cierra: any)
	if not participo or typeof(indice) ~= "number" or typeof(simbolo) ~= "string" or typeof(cierra) ~= "number" then
		return
	end
	if indice < 1 or indice > total then
		return
	end
	-- Si por lag la flecha llega antes de que todo se encoja, se encoge ya:
	-- nunca se atrasa una flecha.
	encoger()
	-- La anterior, si se cerró sin respuesta, queda gris.
	if indiceActual > 0 and estadoFlecha[indiceActual] == "actual" then
		estadoFlecha[indiceActual] = "fallo"
	end
	indiceActual = indice
	cierraActual = cierra
	estadoFlecha[indice] = "actual"
	simboloFlecha[indice] = dibujo(simbolo)
	ayuda.soporte.Visible = indice == 1
	pintarCinta(indice, total)
	local insignia = insignias[indice]
	insignia.escala.Scale = if reducidos() then 1 else 1.35
	EstiloRecortes.animar(insignia.escala, R.EntradaRapida, { Scale = 1 })
end

local function alRespuesta(indice: any, que: any)
	if not participo or typeof(indice) ~= "number" or estadoFlecha[indice] == nil then
		return
	end
	local acierto = que == "acierto"
	estadoFlecha[indice] = if acierto then "acierto" else "fallo"
	pintarCinta(indiceActual, total)
	if acierto then
		misAciertos += 1
		local azar = Random.new()
		gritar(Estilo.Gritos[azar:NextInteger(1, #Estilo.Gritos)], indice, true)
		-- Tu marcador se llena al instante (lo tuyo ya lo sabes); el de los
		-- rivales, cuando el servidor manda el marcador.
		local mia = franjaDe[jugador.DisplayName]
		for _, f in franjas do
			if f.quien.UserId == jugador.UserId then
				mia = f
			end
		end
		if mia ~= nil then
			mia.quien.Aciertos = math.max(mia.quien.Aciertos, misAciertos)
			pintarMarcador(mia)
			marcarLider()
		end
	else
		gritar(Estilo.GritoFallo, indice, false)
	end
end

local function alMarcador(lista: any)
	for _, p in aParticipantes(lista) do
		local f = franjaDe[p.Nombre]
		if f ~= nil then
			f.quien.Aciertos = math.max(p.Aciertos, if f.quien.UserId == jugador.UserId then misAciertos else 0)
			pintarMarcador(f)
		end
	end
	marcarLider()
end

-- Busca a un participante por nombre (para su silueta en el letrero).
local function participante(nombre: string): Participante
	for _, p in quienesDuelo do
		if p.Nombre == nombre then
			return p
		end
	end
	return { Nombre = nombre, UserId = nil, Mulita = nil, Aciertos = 0 }
end

local function alResultado(datos: any)
	local estaba = participo
	terminar()
	if typeof(datos) ~= "table" then
		return
	end
	local tabla = if typeof(datos.Tabla) == "table" then datos.Tabla else {}
	local miFila: any = nil
	for _, fila in tabla do
		if typeof(fila) == "table" and fila.Nombre == jugador.DisplayName then
			miFila = fila
		end
	end
	if datos.Tipo == "Evento" then
		-- Los 3 mejores (los que se llevan premio).
		local podio: { Participante } = {}
		local lineas = {}
		for _, fila in tabla do
			if typeof(fila) == "table" and typeof(fila.Premio) == "number" and typeof(fila.Nombre) == "string" then
				local premio = C.Evento.Premios[fila.Premio]
				table.insert(podio, participante(fila.Nombre))
				table.insert(lineas, string.format("%s %s (%d) %s", Formato.ordinal(fila.Puesto), fila.Nombre, fila.Aciertos or 0, if premio then premio.Nombre else ""))
			end
		end
		if not estaba then
			return
		end
		local titulo = "GO BEYOND"
		if miFila ~= nil and typeof(miFila.Premio) == "number" then
			local premio = C.Evento.Premios[miFila.Premio]
			titulo = "¡" .. premio.Nombre .. "!"
		end
		local texto = if #lineas > 0 then table.concat(lineas, "\n") else "Nadie acertó: sin premios"
		mostrarLetrero(titulo, texto, podio, false)
		return
	end
	local ganadores = if typeof(datos.Ganadores) == "table" then datos.Ganadores else {}
	local quienes: { Participante } = {}
	for _, nombre in ganadores do
		if typeof(nombre) == "string" then
			table.insert(quienes, participante(nombre))
		end
	end
	local aciertos = if typeof(datos.Aciertos) == "number" then datos.Aciertos else 0
	if not estaba then
		-- Los demás: la tarjeta "¡FULANO METIÓ EL PIQUE!".
		if #quienes > 0 then
			pedirTarjeta({
				palabra = string.upper(table.concat(ganadores, " Y ")),
				nombres = if datos.Perfecto == true then C.Pique.TextoPerfecto else C.Pique.TextoGano,
				quienes = quienes,
				conRaya = false,
				fondo = Colores.RojoOscuro,
			})
		end
		return
	end
	if #quienes == 0 then
		mostrarLetrero("SIN GANADOR", "Nadie acertó: el pique quedó sin premio", {}, false)
		return
	end
	local titulo = if datos.Perfecto == true then C.Pique.TextoPerfecto else C.Pique.TextoGano
	local gane = table.find(ganadores, jugador.DisplayName) ~= nil
	local texto = string.format(
		"%s · %d de %d aciertos\n¡%s!",
		if gane then "¡TÚ!" else table.concat(ganadores, " y "),
		aciertos,
		if typeof(datos.Flechas) == "number" then datos.Flechas else total,
		C.Pique.Premio.Nombre
	)
	mostrarLetrero(titulo, texto, quienes, datos.Perfecto == true)
end

-- Avisos del pique propio que espera un tramo despejado.
local function alAvisoPropio(que: string)
	if que == "Esperando" then
		pedirTarjeta({ palabra = "¡PIQUE!", nombres = "Espera un tramo despejado…", quienes = {}, conRaya = false, fondo = Colores.Negro })
	elseif que == "SinTramo" then
		pedirTarjeta({ palabra = "SIN TRAMO", nombres = "El pique sigue en tu caja", quienes = {}, conRaya = false, fondo = Colores.Negro })
	elseif que == "SinRivales" then
		pedirTarjeta({ palabra = "SIN RIVALES", nombres = "El pique sigue en tu caja", quienes = {}, conRaya = false, fondo = Colores.Negro })
	end
end

AvisoDuelo.OnClientEvent:Connect(function(que: any, a: any, b: any, c: any)
	if que == "Empieza" then
		alEmpezar(a)
	elseif que == "Flecha" then
		alFlecha(a, b, c)
	elseif que == "Respuesta" then
		-- a = número de flecha, b = "acierto" o "fallo".
		alRespuesta(a, b)
	elseif que == "Marcador" then
		-- a = flecha que se cerró, b = participantes con sus aciertos.
		alMarcador(b)
	elseif que == "Resultado" then
		alResultado(a)
	elseif que == "Cancelado" then
		terminar()
	elseif typeof(que) == "string" then
		alAvisoPropio(que)
	end
end)

-- ── Color de la cámara lenta (para todos) ────────────────────────────────────
local filtro = Instance.new("ColorCorrectionEffect")
filtro.Name = "DueloLento"
filtro.Parent = Lighting
local info = TweenInfo.new(C.TiempoTransicion)

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
-- Solo se toca lo que cambia: el aro de la flecha actual (InsigniaFlecha no
-- repinta si no cambió el número de puntitos) y lo que vence.
local lentoAntes = false
RunService.RenderStepped:Connect(function()
	local ahora = Reloj.ahora()
	local reloj = os.clock()
	if grito.soporte.Visible and reloj > gritoHasta then
		grito.soporte.Visible = false
	end
	if letrero.soporte.Visible and reloj > letreroHasta then
		letrero.soporte.Visible = false
		borrarSiluetas()
	end
	-- Tarjetas: una tras otra; las viejas se descartan.
	if ColaTarjetas.mostrando(cola, reloj) then
		-- sigue la de ahora
	elseif tarjeta.soporte.Visible and tarjeta.soporte.Position == dentro then
		esconderTarjeta()
	end
	local nueva = ColaTarjetas.siguiente(cola, reloj, EstiloTarjeta.Duracion)
	if nueva ~= nil then
		mostrarTarjeta(nueva.datos)
	end
	-- El aro: cuánto le queda a la flecha. Si se cerró sin respuesta, gris.
	if participo and indiceActual > 0 and estadoFlecha[indiceActual] == "actual" then
		local duracion = tiempos[indiceActual] or C.TiempoUltima
		insignias[indiceActual].aro(math.clamp((cierraActual - ahora) / duracion, 0, 1))
		if ahora > cierraActual and not respondida[indiceActual] then
			estadoFlecha[indiceActual] = "fallo"
			pintarCinta(indiceActual, total)
		end
	end
	-- Seguro: si por algo no se encogió a tiempo, se encoge (nunca más de
	-- TapadoEntero + un poco con la pantalla tapada).
	if participo and not encogido and reloj - inicioLocal > Estilo.TapadoEntero + 0.1 then
		encoger()
	end
	-- Tinte de la cámara lenta: entra y sale con una transición suave.
	local lentoHasta = EstadoPartida:GetAttribute("LentoHasta")
	local lento = typeof(lentoHasta) == "number" and ahora < lentoHasta and not reducidos()
	if lento ~= lentoAntes then
		lentoAntes = lento
		TweenService:Create(filtro, info, { Saturation = if lento then C.Desaturacion else 0 }):Play()
	end
	-- Fuera de carrera no queda nada a medias.
	-- (El duelo de la práctica se juega sin correr.)
	if participo and jugador:GetAttribute("Corriendo") ~= true and jugador:GetAttribute("EnPractica") ~= true then
		terminar()
	end
end)
