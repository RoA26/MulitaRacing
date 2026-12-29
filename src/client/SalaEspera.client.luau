--!strict
-- SalaEspera
-- La sala de espera en el corral, con el estilo de recortes. Mientras
-- esperas puedes seguir manejando por el corral.
--   - Arriba, un título según el momento: "¿QUIÉN SE APUNTA?", "ARRANCA EN"
--     con el número, o "CARRERA EN CURSO" (si otros corren).
--   - A la izquierda, una tarjeta por pista con las fotos de quienes la
--     votaron; la que va ganando está en rojo y un poco más grande. Debajo,
--     el modo CARRERA / COPA (más chico). Con una copa en curso, en lugar de
--     las pistas, la tabla de la copa.
--   - A la derecha, quién está en el corral (foto, nombre y VA / NO VA /
--     PENSANDO), cuántas IA llenan los lugares y "Invitar amigos"; abajo, los
--     botones grandes: "¡ME APUNTO!" (rojo) y "ESTA NO" (negro). Ya apuntado
--     dicen "¡VAS!" y "ME SALGO".
--   - Nada tapa el centro de la pantalla. Un botón esconde y muestra la
--     votación. Si otros corren, "VER LA CARRERA" lleva la cámara a la
--     carrera (MirarCarrera) y otro botón te trae de vuelta.
-- Tocar una pista la vota; si todavía no respondiste, también te apunta
-- (votar sin apuntarse no cuenta: lo decide el servidor).
-- Se maneja con mouse, toque, teclado (F, G, 1 a 6, C, H, V) y mando (la
-- cruz, R3 y L3). Las teclas solo valen mientras se ve la sala.
-- Todo lo decide el servidor (ServicioSala y ServicioCopa): aquí se piden
-- las cosas y se dibuja lo que él publica en los atributos.

local ContextActionService = game:GetService("ContextActionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local Workspace = game:GetService("Workspace")

local ConfiguracionCopa = require(ReplicatedStorage.Compartido.ConfiguracionCopa)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local Formato = require(ReplicatedStorage.Compartido.Formato)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Dispositivo = require(script.Parent.Dispositivo)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local EstiloRecortes = require(script.Parent.EstiloRecortes)
local EtiquetaInclinada = require(script.Parent.EtiquetaInclinada)
local MiLugar = require(script.Parent.MiLugar)
local MirarCarrera = require(script.Parent.MirarCarrera)
local TituloRecortado = require(script.Parent.TituloRecortado)

local Estilo = ConfiguracionInterfaz.Sala
local Colores = EstiloRecortes.Colores
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local VotarModo = Remotos:WaitForChild("VotarModo") :: RemoteEvent
local AccionSala = Remotos:WaitForChild("AccionSala") :: RemoteEvent
local jugador = Players.LocalPlayer

local PISTAS: { string } = {}
for _, pista in ConfiguracionPista.Pistas do
	table.insert(PISTAS, pista.Nombre)
end

-- Se definen más abajo; las usan los botones que se crean antes.
local actualizar: () -> ()
local votarPista: (nombre: string) -> ()

local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "SalaEspera"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Carrera
-- Cada hijo encima de su padre: los recortes (sombra, cara, texto) cuentan con eso.
pantalla.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pantalla.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
pantalla.Enabled = false
pantalla.Parent = jugador:WaitForChild("PlayerGui")

-- ═════════════════════════════════════════════════════════════════════════════
-- Piezas
-- ═════════════════════════════════════════════════════════════════════════════

-- Un botón de recorte: un TextButton invisible (recibe mouse, toque y mando)
-- con un recorte adentro, su texto y, chiquito, el atajo (la tecla o el
-- botón del mando que lo hace, según con qué juegas).
type Boton = {
	boton: TextButton,
	recorte: EstiloRecortes.Recorte,
	texto: TextLabel,
	atajo: TextLabel,
}
local function botonRecorte(nombre: string, color: Color3, tamano: UDim2, padre: Instance): Boton
	local b = Instance.new("TextButton")
	b.Name = nombre
	b.Text = ""
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Size = tamano
	b.Parent = padre
	local r = EstiloRecortes.recorte("Recorte", color, UDim2.fromScale(1, 1), b)
	local t = EstiloRecortes.texto("Texto", "", Colores.Blanco, r.cara)
	t.Position = UDim2.fromScale(0.06, 0.12)
	t.Size = UDim2.fromScale(0.88, 0.76)
	local atajo = EstiloRecortes.texto("Atajo", "", Colores.Blanco, r.cara)
	atajo.AnchorPoint = Vector2.new(1, 1)
	atajo.Position = UDim2.new(1, -4, 1, -2)
	atajo.Size = UDim2.fromScale(0.3, 0.28)
	atajo.TextXAlignment = Enum.TextXAlignment.Right
	atajo.TextTransparency = 0.25
	atajo.ZIndex = 4
	return { boton = b, recorte = r, texto = t, atajo = atajo }
end

local function pintar(b: Boton, fondo: Color3, letra: Color3)
	b.recorte.cara.BackgroundColor3 = fondo
	b.texto.TextColor3 = letra
	b.atajo.TextColor3 = letra
end

-- Un texto suelto, blanco con borde negro (se lee sobre el corral).
local function letrero(nombre: string, padre: Instance): TextLabel
	local t = EstiloRecortes.texto(nombre, "", Colores.Blanco, padre)
	EstiloRecortes.borde(t, Colores.Negro, 2, true)
	t.TextXAlignment = Enum.TextXAlignment.Left
	return t
end

-- El ancho de la pantalla en puntos de diseño (la escala del celular achica
-- todo: hay más puntos de diseño que reales).
local function anchoDiseno(): number
	local camara = Workspace.CurrentCamera
	local real = if camara ~= nil and camara.ViewportSize.X > 100 then camara.ViewportSize.X else 1280
	return real / EscalaInterfaz.valor()
end

-- ═════════════════════════════════════════════════════════════════════════════
-- Título (arriba, centrado)
-- ═════════════════════════════════════════════════════════════════════════════

local zonaTitulo = Instance.new("Frame")
zonaTitulo.Name = "ZonaTitulo"
zonaTitulo.AnchorPoint = Vector2.new(0.5, 0)
zonaTitulo.Position = UDim2.new(0.5, 0, 0, 8)
zonaTitulo.Size = UDim2.fromOffset(10, Estilo.AltoTitulo)
zonaTitulo.BackgroundTransparency = 1
zonaTitulo.Parent = pantalla
local escalaTitulo = Instance.new("UIScale")
escalaTitulo.Parent = zonaTitulo

-- El número de la cuenta: una etiqueta aparte (cambia cada segundo; el
-- título de letras recortadas se arma una sola vez).
local numero = EtiquetaInclinada.crear(
	"20",
	{ alto = Estilo.AltoTitulo, ancho = math.floor(Estilo.AltoTitulo * 1.3), fondo = Colores.Rojo, giro = 4, grito = true },
	zonaTitulo
)
numero.soporte.AnchorPoint = Vector2.new(0, 0.5)
numero.soporte.Position = UDim2.new(1, 12, 0.5, 0)
numero.soporte.Visible = false

local titulo: TituloRecortado.Titulo? = nil
local textoTitulo = ""

local function ponerTitulo(texto: string)
	if texto == textoTitulo then
		return
	end
	textoTitulo = texto
	if titulo ~= nil then
		titulo.destruir()
	end
	local nuevo = TituloRecortado.crear(texto, Estilo.AltoTitulo, zonaTitulo)
	nuevo.marco.Position = UDim2.fromOffset(0, 0)
	zonaTitulo.Size = UDim2.fromOffset(nuevo.ancho, Estilo.AltoTitulo)
	titulo = nuevo
	if EstiloRecortes.reducidos() then
		nuevo.mostrar()
	else
		nuevo.caer()
	end
end

local function ajustarTitulo()
	local t = titulo
	if t == nil then
		return
	end
	-- Con el número al lado, el conjunto es más ancho.
	local extra = if numero.soporte.Visible then Estilo.AltoTitulo * 1.6 else 0
	local maximo = anchoDiseno() * Estilo.AnchoMaximoTitulo
	escalaTitulo.Scale = math.min(1, maximo / (t.ancho + extra))
end

-- ═════════════════════════════════════════════════════════════════════════════
-- Botón VER LA CARRERA (debajo del título)
-- ═════════════════════════════════════════════════════════════════════════════

local ver = botonRecorte("VerCarrera", Colores.Rojo, UDim2.fromOffset(Estilo.AnchoVer, Estilo.AltoVer), pantalla)
ver.boton.AnchorPoint = Vector2.new(0.5, 0)
ver.boton.Position = UDim2.new(0.5, 0, 0, 8 + Estilo.AltoTitulo + 10)
ver.boton.Rotation = -2
ver.boton.Activated:Connect(function()
	MirarCarrera.alternar()
end)

-- ═════════════════════════════════════════════════════════════════════════════
-- Columna izquierda: las pistas (o la copa) y el modo
-- ═════════════════════════════════════════════════════════════════════════════

local filasTarjetas = math.ceil(#PISTAS / 2)
local altoGrilla = filasTarjetas * Estilo.AltoTarjeta + (filasTarjetas - 1) * Estilo.EntreTarjetas
local izquierda = Instance.new("Frame")
izquierda.Name = "Pistas"
izquierda.Position = UDim2.fromOffset(Estilo.Margen, Estilo.ArribaColumnas)
izquierda.Size = UDim2.fromOffset(Estilo.AnchoIzquierda, Estilo.AltoEncabezado + 8 + altoGrilla + 10 + Estilo.AltoModo)
izquierda.BackgroundTransparency = 1
izquierda.Parent = pantalla

local encabezado = letrero("Encabezado", izquierda)
encabezado.Size = UDim2.new(0.58, 0, 0, Estilo.AltoEncabezado * 0.55)
encabezado.Position = UDim2.fromOffset(0, Estilo.AltoEncabezado * 0.22)

-- Esconder / mostrar la votación: fuera de la columna, para que se vea
-- también con la columna escondida.
local ocultar = botonRecorte("Ocultar", Colores.Negro, UDim2.fromOffset(Estilo.AnchoIzquierda * 0.4, Estilo.AltoEncabezado), pantalla)
ocultar.boton.Position = UDim2.fromOffset(Estilo.Margen + Estilo.AnchoIzquierda * 0.6, Estilo.ArribaColumnas)
ocultar.boton.Rotation = 2
local oculto = false
ocultar.boton.Activated:Connect(function()
	oculto = not oculto
	actualizar()
end)

-- ── Tarjetas de pista ──
type Tarjeta = {
	nombre: string,
	boton: TextButton,
	escala: UIScale,
	recorte: EstiloRecortes.Recorte,
	votos: TextLabel,
	fotos: { ImageLabel },
	mas: TextLabel,
	marca: TextLabel,
	atajo: TextLabel,
}
local tarjetas: { Tarjeta } = {}
local grilla = Instance.new("Frame")
grilla.Name = "Grilla"
grilla.Position = UDim2.fromOffset(0, Estilo.AltoEncabezado + 8)
grilla.Size = UDim2.new(1, 0, 0, altoGrilla)
grilla.BackgroundTransparency = 1
grilla.Parent = izquierda

for i, nombre in PISTAS do
	local columna = (i - 1) % 2
	local filaN = math.floor((i - 1) / 2)
	local b = Instance.new("TextButton")
	b.Name = "Pista" .. i
	b.Text = ""
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Position = UDim2.new(columna * 0.5, if columna == 1 then Estilo.EntreTarjetas / 2 else 0, 0, filaN * (Estilo.AltoTarjeta + Estilo.EntreTarjetas))
	b.Size = UDim2.new(0.5, -Estilo.EntreTarjetas / 2, 0, Estilo.AltoTarjeta)
	b.Rotation = if i % 2 == 1 then -1.5 else 1.5
	b.Parent = grilla
	local escala = Instance.new("UIScale")
	escala.Parent = b
	local r = EstiloRecortes.recorte("Recorte", Colores.Negro, UDim2.fromScale(1, 1), b)
	local t = EstiloRecortes.texto("Nombre", Formato.mayusculas(nombre), Colores.Blanco, r.cara)
	t.Position = UDim2.fromScale(0.06, 0.06)
	t.Size = UDim2.fromScale(0.66, 0.42)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local votos = EstiloRecortes.texto("Votos", "", Colores.Blanco, r.cara, true)
	votos.AnchorPoint = Vector2.new(1, 0)
	votos.Position = UDim2.new(1, -6, 0.04, 0)
	votos.Size = UDim2.fromScale(0.26, 0.5)
	votos.TextXAlignment = Enum.TextXAlignment.Right
	-- Las fotos de quienes la votaron, en fila abajo.
	local fotos: { ImageLabel } = {}
	for k = 1, Estilo.FotosPorTarjeta do
		local f = Instance.new("ImageLabel")
		f.Name = "Foto" .. k
		f.AnchorPoint = Vector2.new(0, 1)
		f.Position = UDim2.new(0.06, (k - 1) * (Estilo.LadoFoto + 4), 0.92, 0)
		f.Size = UDim2.fromOffset(Estilo.LadoFoto, Estilo.LadoFoto)
		f.BackgroundColor3 = Colores.Blanco
		f.BorderSizePixel = 0
		f.ZIndex = 4
		f.Visible = false
		f.Parent = r.cara
		local redondo = Instance.new("UICorner")
		redondo.CornerRadius = UDim.new(0.5, 0)
		redondo.Parent = f
		table.insert(fotos, f)
	end
	local mas = EstiloRecortes.texto("Mas", "", Colores.Blanco, r.cara)
	mas.AnchorPoint = Vector2.new(0, 1)
	mas.Position = UDim2.new(0.06, Estilo.FotosPorTarjeta * (Estilo.LadoFoto + 4), 0.92, 0)
	mas.Size = UDim2.fromOffset(Estilo.LadoFoto * 1.4, Estilo.LadoFoto)
	mas.TextXAlignment = Enum.TextXAlignment.Left
	-- "VA GANANDO" / "TU VOTO", abajo a la derecha.
	local marca = EstiloRecortes.texto("Marca", "", Colores.Blanco, r.cara)
	marca.AnchorPoint = Vector2.new(1, 1)
	marca.Position = UDim2.new(1, -6, 0.94, 0)
	marca.Size = UDim2.fromScale(0.42, 0.26)
	marca.TextXAlignment = Enum.TextXAlignment.Right
	local atajo = EstiloRecortes.texto("Atajo", "", Colores.Blanco, r.cara)
	atajo.Position = UDim2.fromScale(0.72, 0.5)
	atajo.Size = UDim2.fromScale(0.2, 0.22)
	atajo.TextTransparency = 0.3
	b.Activated:Connect(function()
		votarPista(nombre)
	end)
	table.insert(tarjetas, {
		nombre = nombre,
		boton = b,
		escala = escala,
		recorte = r,
		votos = votos,
		fotos = fotos,
		mas = mas,
		marca = marca,
		atajo = atajo,
	})
end

-- ── Modo: CARRERA / COPA ──
local filaModo = Instance.new("Frame")
filaModo.Name = "Modo"
filaModo.Position = UDim2.fromOffset(0, Estilo.AltoEncabezado + 8 + altoGrilla + 10)
filaModo.Size = UDim2.new(1, 0, 0, Estilo.AltoModo)
filaModo.BackgroundTransparency = 1
filaModo.Parent = izquierda
local modoCarrera = botonRecorte("Carrera", Colores.Negro, UDim2.new(0.5, -5, 1, 0), filaModo)
local modoCopa = botonRecorte("Copa", Colores.Negro, UDim2.new(0.5, -5, 1, 0), filaModo)
modoCopa.boton.Position = UDim2.new(0.5, 5, 0, 0)
modoCarrera.boton.Activated:Connect(function()
	VotarModo:FireServer("Carrera")
end)
modoCopa.boton.Activated:Connect(function()
	VotarModo:FireServer("Copa")
end)

-- ── La copa en curso (en lugar de las pistas y el modo) ──
local tablaCopa = Instance.new("Frame")
tablaCopa.Name = "TablaCopa"
tablaCopa.Position = grilla.Position
tablaCopa.Size = UDim2.new(1, 0, 0, altoGrilla + 10 + Estilo.AltoModo)
tablaCopa.BackgroundTransparency = 1
tablaCopa.Visible = false
tablaCopa.Parent = izquierda
type FilaCopaUI = { soporte: Frame, cara: Frame, puesto: TextLabel, nombre: TextLabel, puntos: TextLabel }
local filasCopa: { FilaCopaUI } = {}
for i = 1, Estilo.MaximoCorredores do
	local r = EstiloRecortes.recorte("Fila" .. i, Colores.Negro, UDim2.new(1, 0, 0, Estilo.AltoFilaCopa - 4), tablaCopa, false)
	r.soporte.Position = UDim2.fromOffset(0, (i - 1) * Estilo.AltoFilaCopa)
	local puesto = EstiloRecortes.texto("Puesto", "", Colores.Blanco, r.cara, true)
	puesto.Position = UDim2.fromScale(0.02, 0.1)
	puesto.Size = UDim2.fromScale(0.12, 0.8)
	local nombre = EstiloRecortes.texto("Nombre", "", Colores.Blanco, r.cara)
	nombre.Position = UDim2.fromScale(0.16, 0.12)
	nombre.Size = UDim2.fromScale(0.54, 0.76)
	nombre.TextXAlignment = Enum.TextXAlignment.Left
	local puntos = EstiloRecortes.texto("Puntos", "", Colores.Blanco, r.cara)
	puntos.Position = UDim2.fromScale(0.7, 0.12)
	puntos.Size = UDim2.fromScale(0.27, 0.76)
	puntos.TextXAlignment = Enum.TextXAlignment.Right
	r.soporte.Visible = false
	table.insert(filasCopa, { soporte = r.soporte, cara = r.cara, puesto = puesto, nombre = nombre, puntos = puntos })
end

-- ═════════════════════════════════════════════════════════════════════════════
-- Columna derecha: quién está, las IA, invitar y los botones grandes
-- ═════════════════════════════════════════════════════════════════════════════

local derecha = Instance.new("Frame")
derecha.Name = "Corredores"
derecha.AnchorPoint = Vector2.new(1, 0)
-- Debajo del contador de monedas (TiendaCliente, arriba a la derecha).
derecha.Position = UDim2.new(1, -Estilo.Margen, 0, Estilo.ArribaDerecha)
derecha.Size = UDim2.fromOffset(Estilo.AnchoDerecha, 0)
derecha.BackgroundTransparency = 1
derecha.Parent = pantalla

local tituloLista = letrero("Titulo", derecha)
tituloLista.Size = UDim2.new(1, 0, 0, 30)
tituloLista.Text = "EN EL CORRAL"

type FilaCorredor = { marco: Frame, foto: ImageLabel, nombre: TextLabel, estado: EtiquetaInclinada.Etiqueta }
local filasCorredor: { FilaCorredor } = {}
for i = 1, Estilo.MaximoCorredores do
	local marco = Instance.new("Frame")
	marco.Name = "Fila" .. i
	marco.BackgroundTransparency = 1
	marco.Position = UDim2.fromOffset(0, 34 + (i - 1) * Estilo.AltoFilaCorredor)
	marco.Size = UDim2.new(1, 0, 0, Estilo.AltoFilaCorredor - 4)
	marco.Visible = false
	marco.Parent = derecha
	local foto = Instance.new("ImageLabel")
	foto.Name = "Foto"
	foto.Size = UDim2.fromOffset(Estilo.AltoFilaCorredor - 4, Estilo.AltoFilaCorredor - 4)
	foto.BackgroundColor3 = Colores.Blanco
	foto.BorderSizePixel = 0
	foto.Parent = marco
	local redondo = Instance.new("UICorner")
	redondo.CornerRadius = UDim.new(0.5, 0)
	redondo.Parent = foto
	local nombre = letrero("Nombre", marco)
	nombre.Position = UDim2.fromOffset(Estilo.AltoFilaCorredor + 4, 2)
	nombre.Size = UDim2.new(0.62, -Estilo.AltoFilaCorredor, 1, -4)
	nombre.TextTruncate = Enum.TextTruncate.AtEnd
	local estado = EtiquetaInclinada.crear("PENSANDO", { escala = Vector2.new(0.36, 0.9), giro = -3 }, marco)
	estado.soporte.AnchorPoint = Vector2.new(1, 0.5)
	estado.soporte.Position = UDim2.new(1, -4, 0.5, 0)
	table.insert(filasCorredor, { marco = marco, foto = foto, nombre = nombre, estado = estado })
end

local textoIA = letrero("IA", derecha)
textoIA.Size = UDim2.new(1, 0, 0, 26)

local invitar = botonRecorte("Invitar", Colores.Blanco, UDim2.new(1, 0, 0, Estilo.AltoInvitar), derecha)
pintar(invitar, Colores.Blanco, Colores.Negro)
invitar.texto.Text = "INVITAR AMIGOS"
invitar.boton.Visible = false

-- ¿Puede invitar desde este dispositivo? Lo dice Roblox (puede variar según
-- la plataforma o la cuenta); si no puede, el botón no aparece.
local function puedeInvitar(): boolean
	local bien, puede = pcall(function()
		return SocialService:CanSendGameInviteAsync(jugador)
	end)
	return bien and puede == true
end
local conInvitar = false
task.spawn(function()
	conInvitar = puedeInvitar()
	actualizar()
end)
invitar.boton.Activated:Connect(function()
	if puedeInvitar() then
		SocialService:PromptGameInvite(jugador)
	end
end)

-- Los botones grandes: abajo a la derecha, siempre a la vista en el corral.
local grandes = Instance.new("Frame")
grandes.Name = "Responder"
grandes.AnchorPoint = Vector2.new(1, 1)
grandes.Position = UDim2.new(1, -Estilo.Margen, 1, -Estilo.Margen)
grandes.Size = UDim2.fromOffset(Estilo.AnchoDerecha, Estilo.AltoBotonGrande)
grandes.BackgroundTransparency = 1
grandes.Parent = pantalla
local apunto = botonRecorte("MeApunto", Colores.Rojo, UDim2.new(0.55, -6, 1, 0), grandes)
apunto.boton.Rotation = -3
apunto.texto.FontFace = EstiloRecortes.fuente(true)
local estaNo = botonRecorte("EstaNo", Colores.Negro, UDim2.new(0.45, -6, 1, 0), grandes)
estaNo.boton.Position = UDim2.new(0.55, 6, 0, 0)
estaNo.boton.Rotation = 2

local function respuesta(): string?
	local r = jugador:GetAttribute("Respuesta")
	return if typeof(r) == "string" then r else nil
end

local function apuntarse()
	-- Ya apuntado, "¡VAS!" no hace nada (para salir está "ME SALGO").
	if respuesta() ~= "Va" then
		AccionSala:FireServer("Responder", "Va")
	end
end
local function noVa()
	AccionSala:FireServer("Responder", "NoVa")
end
apunto.boton.Activated:Connect(apuntarse)
estaNo.boton.Activated:Connect(noVa)

function votarPista(nombre: string)
	AccionSala:FireServer("Pista", nombre)
	-- Votar sin apuntarse no cuenta: si todavía no respondiste, te apunta.
	if respuesta() == nil then
		AccionSala:FireServer("Responder", "Va")
	end
end

-- ═════════════════════════════════════════════════════════════════════════════
-- Leer lo que publica el servidor
-- ═════════════════════════════════════════════════════════════════════════════

type FilaCopa = { Nombre: string, Puntos: number, Ultimos: number, Presente: boolean }
type Copa = { Carrera: number, Hechas: number, Total: number, Tabla: { FilaCopa } }

local function leerJSON(atributo: string): any
	local crudo = EstadoPartida:GetAttribute(atributo)
	if typeof(crudo) ~= "string" then
		return nil
	end
	local bien, datos = pcall(function()
		return HttpService:JSONDecode(crudo)
	end)
	return if bien then datos else nil
end

local function leerCopa(): Copa?
	local datos = leerJSON("Copa")
	if typeof(datos) ~= "table" or typeof(datos.Carrera) ~= "number" or typeof(datos.Tabla) ~= "table" then
		return nil
	end
	local tabla: { FilaCopa } = {}
	for _, f in datos.Tabla do
		if typeof(f) == "table" and typeof(f.Nombre) == "string" and typeof(f.Puntos) == "number" then
			table.insert(tabla, {
				Nombre = f.Nombre,
				Puntos = f.Puntos,
				Ultimos = if typeof(f.Ultimos) == "number" then f.Ultimos else 0,
				Presente = f.Presente ~= false,
			})
		end
	end
	return {
		Carrera = datos.Carrera,
		Hechas = if typeof(datos.Hechas) == "number" then datos.Hechas else 0,
		Total = if typeof(datos.Total) == "number" then datos.Total else ConfiguracionCopa.Carreras,
		Tabla = tabla,
	}
end

local function numeroDe(atributo: string): number
	local v = EstadoPartida:GetAttribute(atributo)
	return if typeof(v) == "number" then v else 0
end

-- Las fotos de las caras: se piden una vez por jugador y se guardan.
local fotosGuardadas: { [number]: string } = {}
local pidiendo: { [number]: boolean } = {}
local function foto(userId: number): string
	local guardada = fotosGuardadas[userId]
	if guardada ~= nil then
		return guardada
	end
	if not pidiendo[userId] and userId > 0 then
		pidiendo[userId] = true
		-- GetUserThumbnailAsync espera la respuesta de Roblox: en otro hilo.
		task.spawn(function()
			local bien, url = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			end)
			if bien then
				fotosGuardadas[userId] = url
				actualizar()
			end
		end)
	end
	return ""
end

-- ¿Su voto cuenta? (Como en el servidor: en el corral, sin correr y apuntado.)
local function apuntado(p: Player): boolean
	return p:GetAttribute("Lugar") == "Lobby"
		and p:GetAttribute("Corriendo") ~= true
		and p:GetAttribute("EnPractica") ~= true
		and p:GetAttribute("Respuesta") == "Va"
end

-- ═════════════════════════════════════════════════════════════════════════════
-- Atajos (solo mientras se ve la sala)
-- ═════════════════════════════════════════════════════════════════════════════

local function tecla(nombre: string): Enum.KeyCode
	return (Enum.KeyCode :: any)[nombre]
end

local function siguientePista()
	local mia = jugador:GetAttribute("VotoPista")
	local indice = if typeof(mia) == "string" then table.find(PISTAS, mia) or 0 else 0
	votarPista(PISTAS[indice % #PISTAS + 1])
end

local function cambiarModo()
	if not ConfiguracionCopa.Activada or leerCopa() ~= nil then
		return
	end
	VotarModo:FireServer(if jugador:GetAttribute("VotoModo") == "Copa" then "Carrera" else "Copa")
end

type Atajo = { nombre: string, hacer: () -> (), teclas: { Enum.KeyCode } }
local ATAJOS: { Atajo } = {
	{
		nombre = "SalaApuntarse",
		-- La misma tecla apunta y saca (en el mando no hay un botón libre
		-- para cada cosa).
		hacer = function()
			if respuesta() == "Va" then
				noVa()
			else
				apuntarse()
			end
		end,
		teclas = { tecla(Estilo.Teclas.Apuntarse), tecla(Estilo.Mando.Apuntarse) },
	},
	{ nombre = "SalaNoVa", hacer = noVa, teclas = { tecla(Estilo.Teclas.NoVa), tecla(Estilo.Mando.NoVa) } },
	{ nombre = "SalaPista", hacer = siguientePista, teclas = { tecla(Estilo.Mando.Pista) } },
	{ nombre = "SalaModo", hacer = cambiarModo, teclas = { tecla(Estilo.Teclas.Modo), tecla(Estilo.Mando.Modo) } },
	{
		nombre = "SalaOcultar",
		hacer = function()
			oculto = not oculto
			actualizar()
		end,
		teclas = { tecla(Estilo.Teclas.Ocultar), tecla(Estilo.Mando.Ocultar) },
	},
	{ nombre = "SalaVer", hacer = MirarCarrera.alternar, teclas = { tecla(Estilo.Teclas.Ver), tecla(Estilo.Mando.Ver) } },
}
-- 1 a 8 votan la pista de ese número.
local NUMEROS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
	Enum.KeyCode.Eight,
}

local enlazados = false
local function enlazar(si: boolean)
	if si == enlazados then
		return
	end
	enlazados = si
	if si then
		for _, a in ATAJOS do
			ContextActionService:BindActionAtPriority(a.nombre, function(_, estado)
				if estado == Enum.UserInputState.Begin then
					a.hacer()
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value, table.unpack(a.teclas))
		end
		for i, nombre in PISTAS do
			local codigo = NUMEROS[i]
			if codigo ~= nil then
				ContextActionService:BindActionAtPriority("SalaVotar" .. i, function(_, estado)
					if estado == Enum.UserInputState.Begin then
						votarPista(nombre)
					end
					return Enum.ContextActionResult.Sink
				end, false, Enum.ContextActionPriority.High.Value, codigo)
			end
		end
	else
		for _, a in ATAJOS do
			ContextActionService:UnbindAction(a.nombre)
		end
		for i in PISTAS do
			ContextActionService:UnbindAction("SalaVotar" .. i)
		end
	end
end

-- El texto chiquito de cada atajo, según con qué juegas (en el celular, nada).
local function atajos()
	local tipo = Dispositivo.actual()
	local function cual(teclado: string, mando: string): string
		return if tipo == "teclado" then teclado elseif tipo == "mando" then mando else ""
	end
	apunto.atajo.Text = cual(Estilo.Teclas.Apuntarse, "↑")
	estaNo.atajo.Text = cual(Estilo.Teclas.NoVa, "↓")
	modoCarrera.atajo.Text = cual(Estilo.Teclas.Modo, "←")
	modoCopa.atajo.Text = cual(Estilo.Teclas.Modo, "←")
	ocultar.atajo.Text = cual(Estilo.Teclas.Ocultar, "R3")
	ver.atajo.Text = cual(Estilo.Teclas.Ver, "L3")
	for i, t in tarjetas do
		t.atajo.Text = cual(tostring(i), if i == 1 then "→" else "")
	end
end

-- ═════════════════════════════════════════════════════════════════════════════
-- Dibujar
-- ═════════════════════════════════════════════════════════════════════════════

local liderAnterior: string? = nil

-- En el corral, sin correr y sin la práctica (mientras practicas no te
-- puedes apuntar: el servidor no te cuenta).
local function seVe(): boolean
	return MiLugar.enLobby() and jugador:GetAttribute("EnPractica") ~= true
end

local function dibujarCorredores()
	local personas: { Player } = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Lugar") == "Lobby" or p:GetAttribute("Corriendo") == true then
			table.insert(personas, p)
		end
	end
	-- Primero los que van, después los que piensan, los que no van y los
	-- que están corriendo.
	local function orden(p: Player): number
		if p:GetAttribute("Corriendo") == true then
			return 4
		end
		local r = p:GetAttribute("Respuesta")
		return if r == "Va" then 1 elseif r == nil then 2 else 3
	end
	table.sort(personas, function(a: Player, b: Player): boolean
		local oa, ob = orden(a), orden(b)
		if oa ~= ob then
			return oa < ob
		end
		return a.DisplayName < b.DisplayName
	end)
	for i, f in filasCorredor do
		local p: Player? = personas[i]
		f.marco.Visible = p ~= nil
		if p == nil then
			continue
		end
		f.foto.Image = foto(p.UserId)
		f.nombre.Text = p.DisplayName
		local o = orden(p)
		if o == 1 then
			f.estado.texto.Text = "VA"
			EtiquetaInclinada.pintar(f.estado, Colores.Rojo, Colores.Blanco)
		elseif o == 2 then
			f.estado.texto.Text = "PENSANDO"
			EtiquetaInclinada.pintar(f.estado, Colores.Blanco, Colores.Negro)
		elseif o == 3 then
			f.estado.texto.Text = "NO VA"
			EtiquetaInclinada.pintar(f.estado, Colores.Negro, Colores.Blanco)
		else
			f.estado.texto.Text = "CORRIENDO"
			EtiquetaInclinada.pintar(f.estado, Colores.Gris, Colores.Blanco)
		end
	end
	local filasVistas = math.min(#personas, Estilo.MaximoCorredores)
	local abajo = 34 + filasVistas * Estilo.AltoFilaCorredor + 4
	local ia = numeroDe("CantidadIA")
	textoIA.Position = UDim2.fromOffset(0, abajo)
	-- Con nadie apuntado el servidor dice 0 IA (no hay carrera que llenar):
	-- eso no es "todos son personas".
	textoIA.Text = if ia > 0
		then string.format("+ %d MULITAS IA", ia)
		elseif numeroDe("Apuntados") > 0 then "SIN IA: TODOS SON PERSONAS"
		else "LAS MULITAS IA LLENAN LOS LUGARES"
	abajo += 30
	invitar.boton.Position = UDim2.fromOffset(0, abajo)
	invitar.boton.Visible = conInvitar
	derecha.Size = UDim2.fromOffset(Estilo.AnchoDerecha, abajo + (if conInvitar then Estilo.AltoInvitar else 0))
end

local function dibujarCopa(copa: Copa)
	encabezado.Text = string.format("COPA · CARRERA %d DE %d", copa.Carrera, copa.Total)
	local miNombre = jugador.DisplayName
	for i, f in filasCopa do
		local datos = copa.Tabla[i]
		f.soporte.Visible = datos ~= nil
		if datos == nil then
			continue
		end
		f.cara.BackgroundColor3 = if datos.Nombre == miNombre then Colores.Rojo else Colores.Negro
		f.puesto.Text = Formato.ordinal(i)
		f.nombre.Text = if datos.Presente then datos.Nombre else datos.Nombre .. " (SE FUE)"
		local nuevos = if copa.Hechas > 0 and datos.Ultimos > 0 then "  +" .. datos.Ultimos else ""
		f.puntos.Text = tostring(datos.Puntos) .. nuevos
	end
end

local function dibujarPistas()
	encabezado.Text = "VOTA LA PISTA"
	local votantes: { [string]: { Player } } = {}
	for _, p in Players:GetPlayers() do
		local voto = p:GetAttribute("VotoPista")
		if typeof(voto) == "string" and apuntado(p) then
			local lista = votantes[voto] or {}
			table.insert(lista, p)
			votantes[voto] = lista
		end
	end
	-- La que va ganando: más votos; si empatan, la que el servidor muestra
	-- (atributo "Pista") o la primera de la lista.
	local lider: string? = nil
	local maximo = 0
	local pistaServidor = EstadoPartida:GetAttribute("Pista")
	for _, nombre in PISTAS do
		local lista = votantes[nombre]
		local n = if lista ~= nil then #lista else 0
		if n > maximo or (n == maximo and n > 0 and nombre == pistaServidor) then
			lider = nombre
			maximo = n
		end
	end
	local miVoto = jugador:GetAttribute("VotoPista")
	for _, t in tarjetas do
		local lista = votantes[t.nombre] or {}
		local esLider = t.nombre == lider
		-- La que gana, encima de las vecinas (crece y las pisaría).
		t.boton.ZIndex = if esLider then 2 else 1
		t.recorte.cara.BackgroundColor3 = if esLider then Colores.Rojo else Colores.Negro
		t.votos.Text = if #lista > 0 then tostring(#lista) else ""
		for k, f in t.fotos do
			local p: Player? = lista[k]
			f.Visible = p ~= nil
			if p ~= nil then
				f.Image = foto(p.UserId)
			end
		end
		t.mas.Text = if #lista > #t.fotos then "+" .. (#lista - #t.fotos) else ""
		local esMio = miVoto == t.nombre
		t.marca.Text = if esLider and esMio then "GANA · TU VOTO" elseif esLider then "VA GANANDO" elseif esMio then "TU VOTO" else ""
		-- Tu voto: borde más grueso.
		local borde = t.recorte.cara:FindFirstChildOfClass("UIStroke")
		if borde ~= nil then
			borde.Thickness = if esMio then EtiquetaInclinada.Borde * 2 else EtiquetaInclinada.Borde
		end
		local escala = if esLider then Estilo.EscalaLider else 1
		if esLider and lider ~= liderAnterior then
			-- La que pasa a ganar crece con un saltito (de una con efectos reducidos).
			t.escala.Scale = 1
			EstiloRecortes.animar(t.escala, 0.3, { Scale = escala })
		elseif t.escala.Scale ~= escala then
			EstiloRecortes.animar(t.escala, 0.2, { Scale = escala })
		end
	end
	liderAnterior = lider

	local miModo = jugador:GetAttribute("VotoModo")
	modoCarrera.texto.Text = string.format("CARRERA (%d)", numeroDe("VotosCarrera"))
	modoCopa.texto.Text = string.format("COPA ×%d (%d)", ConfiguracionCopa.Carreras, numeroDe("VotosCopa"))
	pintar(modoCarrera, if miModo ~= "Copa" then Colores.Rojo else Colores.Negro, Colores.Blanco)
	pintar(modoCopa, if miModo == "Copa" then Colores.Rojo else Colores.Negro, Colores.Blanco)
end

function actualizar()
	local visible = seVe()
	pantalla.Enabled = visible
	enlazar(visible)
	if not visible then
		return
	end
	atajos()
	local mirando = MirarCarrera.activo()
	local carreraAjena = MirarCarrera.hayCarreraAjena()
	local copa = leerCopa()
	local mia = respuesta()

	-- ── Título ──
	local fase = EstadoPartida:GetAttribute("Fase")
	local finFase = numeroDe("FinFase")
	if carreraAjena then
		ponerTitulo("CARRERA EN CURSO")
		numero.soporte.Visible = false
	elseif fase == Nombres.Fases.Lobby and finFase > 0 then
		ponerTitulo(if copa ~= nil then "LA COPA SIGUE EN" else "ARRANCA EN")
		numero.soporte.Visible = true
		numero.texto.Text = tostring(math.max(math.ceil(finFase - Reloj.ahora()), 0))
	else
		ponerTitulo("¿QUIÉN SE APUNTA?")
		numero.soporte.Visible = false
	end
	ajustarTitulo()

	-- ── Qué se ve ──
	local columnas = not mirando and not oculto
	izquierda.Visible = columnas
	derecha.Visible = columnas
	ocultar.boton.Visible = not mirando
	ocultar.texto.Text = if oculto then "VER VOTACIÓN" else "OCULTAR"
	ver.boton.Visible = carreraAjena
	ver.texto.Text = if mirando then "VOLVER AL CORRAL" else "VER LA CARRERA"
	pintar(ver, if mirando then Colores.Blanco else Colores.Rojo, if mirando then Colores.Negro else Colores.Blanco)

	-- ── Botones grandes ──
	apunto.texto.Text = if mia == "Va" then "¡VAS!" else "¡ME APUNTO!"
	estaNo.texto.Text = if mia == "Va" then "ME SALGO" else "ESTA NO"
	-- Si dijiste ESTA NO, se nota cuál elegiste.
	local dijoNo = mia == "NoVa"
	pintar(estaNo, if dijoNo then Colores.Blanco else Colores.Negro, if dijoNo then Colores.Negro else Colores.Blanco)

	if not columnas then
		return
	end
	dibujarCorredores()
	grilla.Visible = copa == nil
	filaModo.Visible = copa == nil and ConfiguracionCopa.Activada
	tablaCopa.Visible = copa ~= nil
	if copa ~= nil then
		dibujarCopa(copa)
	else
		dibujarPistas()
	end
end

-- ═════════════════════════════════════════════════════════════════════════════
-- Cuándo se vuelve a dibujar
-- ═════════════════════════════════════════════════════════════════════════════

EstadoPartida.AttributeChanged:Connect(actualizar)
local function seguirJugador(p: Player)
	p.AttributeChanged:Connect(actualizar)
end
Players.PlayerAdded:Connect(function(p: Player)
	seguirJugador(p)
	actualizar()
end)
Players.PlayerRemoving:Connect(function()
	task.defer(actualizar)
end)
for _, p in Players:GetPlayers() do
	seguirJugador(p)
end
MirarCarrera.alCambiar(actualizar)
if Workspace.CurrentCamera ~= nil then
	(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(ajustarTitulo)
end
-- El número de la cuenta baja cada segundo sin que cambie ningún atributo.
task.spawn(function()
	while true do
		task.wait(0.25)
		if pantalla.Enabled and numero.soporte.Visible then
			numero.texto.Text = tostring(math.max(math.ceil(numeroDe("FinFase") - Reloj.ahora()), 0))
		end
	end
end)
actualizar()
