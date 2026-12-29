--!strict
-- GalopeCliente
-- La parte del galope que vive en la pantalla del jugador:
--   - el anillo que se cierra sobre el círculo,
--   - la barra espaciadora, que envía los pedidos al servidor.
-- La tecla y el anillo van en el mismo script porque el anillo empieza a
-- dibujarse justo cuando se aprieta la tecla: separados, tendrían que pasarse
-- esa hora de un script al otro.
--
-- Importante: aquí NO se decide nada. El cliente solo dibuja y pide; si el
-- galope sale perfecto o no lo mide el servidor (ver ControlGalope).

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local MiMulita = require(script.Parent.MiMulita)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estamina = ConfiguracionMulita.Estamina
local Galope = ConfiguracionMulita.Galope
local Interfaz = ConfiguracionMulita.Interfaz

local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local IniciarGalope = Remotos:WaitForChild("IniciarGalope") :: RemoteEvent
local ConfirmarGalope = Remotos:WaitForChild("ConfirmarGalope") :: RemoteEvent
local ResultadoGalope = Remotos:WaitForChild("ResultadoGalope") :: RemoteEvent

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- Hora (reloj de esta computadora) en que se abrió el anillo, o nil si no hay.
-- Usamos os.clock porque solo sirve para dibujar: el servidor mide por su lado.
local inicioAnillo: number? = nil

-- ── Construir la pantalla ───────────────────────────────────────────────────
-- Todo se crea por código para que viva en Git junto con el resto.

-- Pone esquinas redondeadas a un marco. Con radio 0,5 queda un círculo perfecto.
local function redondear(marco: GuiObject, radio: UDim)
	local esquinas = Instance.new("UICorner")
	esquinas.CornerRadius = radio
	esquinas.Parent = marco
end

-- ScreenGui: la "hoja" donde se dibuja todo lo que va pegado a la pantalla.
local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "InterfazGalope"
-- Sin esto, la pantalla se borraría cada vez que reaparece el personaje.
pantalla.ResetOnSpawn = false
-- Encima del velocímetro, para que la barra se vea sobre su fondo.
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Galope

-- La barra de estamina ya no está aquí: va con el velocímetro, abajo a la
-- derecha (ver Velocimetro). El anillo queda donde estaba, abajo al centro.
local Velocimetro = ConfiguracionInterfaz.Velocimetro

-- El centro del círculo, medido desde abajo: encima del velocímetro.
local circuloDesdeAbajo = Velocimetro.CentroDesdeAbajo
	+ Velocimetro.AltoFondo / 2
	+ Interfaz.SeparacionCirculo
	+ Interfaz.TamanoCirculo / 2

-- Crea un aro: un marco transparente con borde redondo (UIStroke).
local function crearAro(nombre: string, color: Color3): (Frame, UIStroke)
	local aro = Instance.new("Frame")
	aro.Name = nombre
	aro.AnchorPoint = Vector2.new(0.5, 0.5)
	aro.Position = UDim2.new(0.5, 0, 1, -circuloDesdeAbajo)
	aro.Size = UDim2.fromOffset(Interfaz.TamanoCirculo, Interfaz.TamanoCirculo)
	aro.BackgroundTransparency = 1
	aro.Visible = false
	aro.Parent = pantalla
	redondear(aro, UDim.new(0.5, 0))

	local borde = Instance.new("UIStroke")
	borde.Thickness = Interfaz.GrosorLinea
	borde.Color = color
	borde.Parent = aro
	return aro, borde
end

local circulo, bordeCirculo = crearAro("Circulo", Interfaz.ColorCirculo)
local anillo, _ = crearAro("Anillo", Interfaz.ColorAnillo)
-- El pulso: un aro que crece y se desvanece al acertar un galope.
local pulso, bordePulso = crearAro("Pulso", Interfaz.ColorPerfecto)

-- Mensaje del resultado, ENCIMA del círculo (debajo está el velocímetro).
local mensaje = Instance.new("TextLabel")
mensaje.Name = "Mensaje"
mensaje.AnchorPoint = Vector2.new(0.5, 1)
mensaje.Position = UDim2.new(0.5, 0, 1, -(circuloDesdeAbajo + Interfaz.TamanoCirculo / 2))
mensaje.Size = UDim2.fromOffset(Interfaz.AnchoMensaje, Interfaz.AltoMensaje)
mensaje.BackgroundTransparency = 1
mensaje.Font = Enum.Font.GothamBold
mensaje.TextSize = Interfaz.TamanoTexto
mensaje.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
-- Contorno negro para que se lea sobre cualquier fondo.
mensaje.TextStrokeTransparency = 0
mensaje.Text = ""
mensaje.Parent = pantalla
-- Un UIScale propio del mensaje, para el "pop" al aparecer.
local escalaMensaje = Instance.new("UIScale")
escalaMensaje.Parent = mensaje

pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- ── Mensajes ────────────────────────────────────────────────────────────────
-- Cuenta los mensajes mostrados. Al borrar uno, comprobamos que no haya llegado
-- otro después; si no, un mensaje viejo borraría al nuevo antes de tiempo.
local numeroMensaje = 0

-- TweenInfo dice cómo es una animación: cuánto dura y con qué curva. "Quad,
-- Out" = arranca rápido y frena al final, que se siente natural.
local animacionPulso = TweenInfo.new(Interfaz.DuracionPulso, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local animacionPop = TweenInfo.new(Interfaz.DuracionPopMensaje, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Un aro del color dado que sale del círculo, crece y se desvanece. Con efectos
-- reducidos no se muestra (alcanza con el mensaje).
local function soltarPulso(color: Color3)
	if PreferenciasEfectos.reducidos() then
		return
	end
	pulso.Size = UDim2.fromOffset(Interfaz.TamanoCirculo, Interfaz.TamanoCirculo)
	bordePulso.Color = color
	bordePulso.Transparency = 0
	pulso.Visible = true
	local final = Interfaz.TamanoCirculo * Interfaz.EscalaPulso
	-- TweenService:Create(objeto, cómo, {propiedad = valor final}) arma la
	-- animación; :Play() la arranca. Roblox calcula los cuadros intermedios.
	TweenService:Create(pulso, animacionPulso, { Size = UDim2.fromOffset(final, final) }):Play()
	TweenService:Create(bordePulso, animacionPulso, { Transparency = 1 }):Play()
end

local function mostrarMensaje(texto: string, color: Color3)
	numeroMensaje += 1
	local miNumero = numeroMensaje
	mensaje.Text = texto
	mensaje.TextColor3 = color
	-- "Pop": aparece un poco más grande y se acomoda.
	if PreferenciasEfectos.reducidos() then
		escalaMensaje.Scale = 1
	else
		escalaMensaje.Scale = Interfaz.EscalaPopMensaje
		TweenService:Create(escalaMensaje, animacionPop, { Scale = 1 }):Play()
	end
	task.delay(Interfaz.TiempoMensaje, function()
		if numeroMensaje == miNumero then
			mensaje.Text = ""
		end
	end)
end

local function cerrarAnillo()
	inicioAnillo = nil
	circulo.Visible = false
	anillo.Visible = false
end

-- Vive200 (lo decide el servidor: Vive200Hasta, y Vive200Pausa durante GO
-- BEYOND). Mientras dura, el galope no gasta estamina ni espera, y el
-- siguiente anillo se abre solo: después de cada toque y de cada anillo
-- perdido. Lo abre esta pantalla mandando IniciarGalope, como siempre: si
-- lo abriera el servidor, el lag correría el momento perfecto.
local function conVive200(m: BasePart): boolean
	local hasta = m:GetAttribute("Vive200Hasta")
	return typeof(hasta) == "number" and Reloj.ahora() < hasta and m:GetAttribute("Vive200Pausa") == nil
end

local function abrirAnillo()
	inicioAnillo = os.clock()
	IniciarGalope:FireServer()
end

-- ── Barra espaciadora ───────────────────────────────────────────────────────
local function alGalopar(_nombreAccion: string, estado: Enum.UserInputState, _entrada: InputObject): Enum.ContextActionResult
	-- Solo nos interesa el momento de apretar, no el de soltar.
	if estado ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Sink
	end
	local m = mulita
	if m == nil then
		return Enum.ContextActionResult.Sink
	end

	if inicioAnillo == nil then
		-- Primer toque: abrir el anillo.
		-- Revisamos lo que publicó el servidor solo para no dibujar un anillo que
		-- sabemos que va a rechazar. Quien decide de verdad es el servidor.
		local estamina = m:GetAttribute("Estamina")
		local esperaHasta = m:GetAttribute("EsperaHasta")
		local alcanza = typeof(estamina) == "number" and estamina >= Estamina.CostoGalope
		local yaEspero = typeof(esperaHasta) ~= "number" or Reloj.ahora() >= esperaHasta
		-- Anclada = congelada (cuenta regresiva) o reapareciendo: el servidor lo
		-- rechazaría y el anillo parpadearía (B10 de la auditoría).
		if (conVive200(m) or (alcanza and yaEspero)) and not m.Anchored then
			abrirAnillo()
		end
	else
		-- Segundo toque: confirmar. Cerramos el anillo ya; el resultado lo
		-- anuncia el servidor un instante después.
		cerrarAnillo()
		ConfirmarGalope:FireServer()
		-- Con Vive200, el siguiente anillo ya (llega al servidor después
		-- del confirmar: los mensajes de un jugador llegan en orden).
		if conVive200(m) then
			abrirAnillo()
		end
	end
	-- Sink = "esta tecla ya la usé yo", para que ningún otro control la use.
	return Enum.ContextActionResult.Sink
end

-- BindAction asocia la acción "Galopar" a la barra espaciadora y al botón A del
-- control. El "false" es para que Roblox no cree su propio botón en el celular:
-- el nuestro (ControlesTactiles) es más grande y está donde cae el pulgar.
ContextActionService:BindAction("Galopar", alGalopar, false, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
-- Tocar el botón GALOPE hace lo mismo que apretar la barra espaciadora.
ControlesTactiles.alTocar("Galope", function()
	alGalopar("Galopar", Enum.UserInputState.Begin, nil :: any)
end)

-- ¿Ya se reintentó tras un rechazo? (Uno solo, para no insistir sin fin.)
local reintentando = false

-- Al activarse Vive200 (o al volver de la pausa de GO BEYOND), el primer
-- anillo se abre solo.
local estabaConVive200 = false
RunService.Heartbeat:Connect(function()
	local m = mulita
	local ahora = m ~= nil and conVive200(m)
	if ahora and not estabaConVive200 and inicioAnillo == nil and m ~= nil and not m.Anchored then
		abrirAnillo()
	end
	estabaConVive200 = ahora
end)

-- ── Resultado que manda el servidor ─────────────────────────────────────────
ResultadoGalope.OnClientEvent:Connect(function(resultado: string)
	if resultado == Nombres.Galope.Perfecto then
		mostrarMensaje("¡Galope perfecto!", Interfaz.ColorPerfecto)
		soltarPulso(Interfaz.ColorPerfecto)
	elseif resultado == Nombres.Galope.Debil then
		mostrarMensaje("Galope", Interfaz.ColorAnillo)
		soltarPulso(Interfaz.ColorAnillo)
	elseif resultado == Nombres.Galope.Perdido then
		cerrarAnillo()
		mostrarMensaje("Galope perdido", Interfaz.ColorEstaminaInsuficiente)
		local m = mulita
		if m ~= nil and conVive200(m) then
			abrirAnillo()
		end
	elseif resultado == Nombres.Galope.Rechazado then
		-- El servidor no aceptó el galope: borramos el anillo sin hacer ruido.
		cerrarAnillo()
		-- Con Vive200 puede pasar que el pedido llegue justo antes de que
		-- el servidor dé por perdido el anillo anterior: se reintenta una
		-- vez, un instante después.
		local m = mulita
		if m ~= nil and conVive200(m) and not reintentando then
			reintentando = true
			task.delay(0.15, function()
				reintentando = false
				local actual = mulita
				if actual ~= nil and inicioAnillo == nil and conVive200(actual) then
					abrirAnillo()
				end
			end)
		end
	end
end)

-- ── Dibujar cada cuadro ─────────────────────────────────────────────────────
-- RenderStepped se dispara justo antes de dibujar cada imagen en pantalla.
RunService.RenderStepped:Connect(function()
	-- Anillo.
	local inicio = inicioAnillo
	if inicio == nil then
		return
	end
	local transcurrido = os.clock() - inicio
	if transcurrido > Galope.DuracionAnillo + Galope.TiempoMaximoAtraso then
		-- Ya pasó el momento. El servidor mandará "Perdido"; mientras tanto, lo
		-- escondemos para que no quede colgado en pantalla.
		cerrarAnillo()
		return
	end

	-- progreso va de 0 (recién abierto) a 1 (cerrado sobre el círculo).
	local progreso = math.min(transcurrido / Galope.DuracionAnillo, 1)
	local escala = Interfaz.EscalaInicialAnillo + (1 - Interfaz.EscalaInicialAnillo) * progreso
	local tamano = Interfaz.TamanoCirculo * escala
	anillo.Size = UDim2.fromOffset(tamano, tamano)

	-- El círculo se pone verde mientras estás dentro de la ventana perfecta:
	-- ayuda a aprender el ritmo.
	local enVentana = math.abs(transcurrido - Galope.DuracionAnillo) <= Galope.VentanaPerfecta
	bordeCirculo.Color = if enVentana then Interfaz.ColorPerfecto else Interfaz.ColorCirculo

	circulo.Visible = true
	anillo.Visible = true
end)
