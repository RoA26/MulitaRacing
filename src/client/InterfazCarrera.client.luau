--!strict
-- InterfazCarrera
-- Lo que el jugador ve de la carrera:
--   - arriba a la izquierda: posición, vuelta y tiempo,
--   - en el centro: la cuenta regresiva grande (3, 2, 1, ¡YA!),
--   - arriba al centro: avisos ("La carrera empieza en 10", "Esperando jugadores…").
-- No decide nada: solo lee lo que publica el servidor (atributos de
-- EstadoPartida y del jugador) y lo dibuja en cada cuadro.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local Formato = require(ReplicatedStorage.Compartido.Formato)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.Carrera

-- Las pistas con salida lanzada (el Óvalo): ahí, en vez de "¡YA!", se ve la
-- bandera verde.
local ConfiguracionEstadio = require(ReplicatedStorage.Compartido.ConfiguracionEstadio)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local conSalidaLanzada: { [string]: boolean } = {}
for _, tema in ConfiguracionPista.Pistas do
	if tema.SalidaLanzada ~= nil then
		conSalidaLanzada[tema.Nombre] = true
	end
end
local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")

-- ── Construir la pantalla ───────────────────────────────────────────────────

local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "InterfazCarrera"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Carrera

-- Texto vacío con el estilo común (ver ElementosInterfaz); se llena cada cuadro.
local function crearTexto(nombre: string, tamanoLetra: number, padre: Instance): TextLabel
	return ElementosInterfaz.crearTexto(nombre, "", tamanoLetra, padre)
end

-- Panel de arriba a la izquierda.
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.fromOffset(Estilo.MargenPanel, Estilo.MargenPanel)
panel.Size = UDim2.fromOffset(Estilo.AnchoPanel, Estilo.AltoLinea * 3)
panel.BackgroundColor3 = Estilo.ColorPanel
panel.BackgroundTransparency = Estilo.TransparenciaPanel
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = pantalla
-- Esquinas redondeadas, como los demás recuadros (poder, tutorial, tienda).
local esquinasPanel = Instance.new("UICorner")
esquinasPanel.Parent = panel

-- UIListLayout acomoda solos a los hijos uno debajo del otro, así no hay que
-- calcular la posición de cada línea.
local lista = Instance.new("UIListLayout")
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.Parent = panel

local function crearLineaPanel(nombre: string, orden: number): TextLabel
	local linea = crearTexto(nombre, Estilo.TamanoTextoPanel, panel)
	linea.Size = UDim2.new(1, 0, 0, Estilo.AltoLinea)
	linea.TextXAlignment = Enum.TextXAlignment.Left
	linea.LayoutOrder = orden
	-- UIPadding deja un margen interno para que el texto no toque el borde.
	local margen = Instance.new("UIPadding")
	margen.PaddingLeft = UDim.new(0, Estilo.MargenPanel / 2)
	margen.Parent = linea
	return linea
end

local textoPosicion = crearLineaPanel("Posicion", 1)
local textoVuelta = crearLineaPanel("Vuelta", 2)
local textoTiempo = crearLineaPanel("Tiempo", 3)

-- Cuenta regresiva grande, en el centro.
local textoCuenta = crearTexto("Cuenta", Estilo.TamanoTextoCuenta, pantalla)
textoCuenta.AnchorPoint = Vector2.new(0.5, 0.5)
textoCuenta.Position = UDim2.fromScale(0.5, Estilo.AlturaCuenta)
textoCuenta.Size = UDim2.fromOffset(Estilo.AnchoCuenta, Estilo.TamanoTextoCuenta)
textoCuenta.TextColor3 = Estilo.ColorCuenta

-- Aviso arriba al centro.
local textoAviso = crearTexto("Aviso", Estilo.TamanoTextoAviso, pantalla)
textoAviso.AnchorPoint = Vector2.new(0.5, 0)
textoAviso.Position = UDim2.new(0.5, 0, 0, Estilo.MargenAviso)
textoAviso.Size = UDim2.fromOffset(Estilo.AnchoAviso, Estilo.AltoAviso)

pantalla.Parent = jugador:WaitForChild("PlayerGui")

-- ── Leer atributos con seguridad ────────────────────────────────────────────
-- Un atributo puede no existir todavía (nil). Estas funciones devuelven un valor
-- por defecto en ese caso, para no repetir la comprobación en cada línea.

local function numero(objeto: Instance, nombre: string): number
	local valor = objeto:GetAttribute(nombre)
	return if typeof(valor) == "number" then valor else 0
end

local function texto(objeto: Instance, nombre: string): string
	local valor = objeto:GetAttribute(nombre)
	return if typeof(valor) == "string" then valor else ""
end

-- ── Dibujar cada cuadro ─────────────────────────────────────────────────────

local function actualizar()
	local ahora = Reloj.ahora()
	local fase = texto(EstadoPartida, "Fase")
	local finFase = numero(EstadoPartida, "FinFase")
	local inicioCarrera = numero(EstadoPartida, "InicioCarrera")
	-- Segundos que faltan para el fin de la fase, redondeados hacia arriba
	-- (si faltan 2,3 segundos se muestra "3", como cualquier cuenta regresiva).
	-- Si ya pasó, 0 escrito a mano: math.ceil(-0.3) da "-0" (cero negativo) y
	-- math.max(-0, 0) lo deja igual, así que la pantalla decía "empieza en -0".
	local restante = math.ceil(finFase - ahora)
	if restante <= 0 then
		restante = 0
	end

	local corriendo = jugador:GetAttribute("Corriendo") == true
	local tiempoFinal = jugador:GetAttribute("TiempoFinal")
	local terminado = typeof(tiempoFinal) == "number"

	-- Panel: solo para quien corre, durante la cuenta y la carrera.
	panel.Visible = corriendo and (fase == Nombres.Fases.CuentaRegresiva or fase == Nombres.Fases.Carrera)
	if panel.Visible then
		local posicion = numero(jugador, "Posicion")
		local cantidad = numero(EstadoPartida, "CantidadCorredores")
		textoPosicion.Text = "Posición " .. Formato.ordinal(posicion) .. " / " .. tostring(cantidad)
		textoVuelta.Text = "Vuelta " .. tostring(numero(jugador, "Vuelta")) .. " / " .. tostring(ConfiguracionCarrera.vueltasDe(EstadoPartida:GetAttribute("Pista")))

		local segundos = 0
		if typeof(tiempoFinal) == "number" then
			segundos = tiempoFinal -- terminó: el reloj se queda quieto
		elseif fase == Nombres.Fases.Carrera then
			segundos = ahora - inicioCarrera
		end
		textoTiempo.Text = "Tiempo " .. Formato.tiempo(segundos)
	end

	-- Cuenta regresiva grande.
	if fase == Nombres.Fases.CuentaRegresiva and corriendo then
		textoCuenta.Text = tostring(math.max(restante, 1))
		textoCuenta.TextColor3 = Estilo.ColorCuenta
	elseif fase == Nombres.Fases.Carrera and corriendo and ahora - inicioCarrera < ConfiguracionCarrera.TiempoMensajeYa then
		local pista = EstadoPartida:GetAttribute("Pista")
		local lanzada = typeof(pista) == "string" and conSalidaLanzada[pista] == true
		textoCuenta.Text = if lanzada then ConfiguracionEstadio.TextoBanderaVerde else "¡YA!"
		textoCuenta.TextColor3 = if lanzada then ConfiguracionEstadio.ColorBanderaVerde else Estilo.ColorCuenta
	else
		textoCuenta.Text = ""
	end

	-- Aviso de arriba.
	if fase == Nombres.Fases.Lobby then
		-- Qué pista toca (la elige el servidor: atributo "Pista").
		local pista = EstadoPartida:GetAttribute("Pista")
		local nombrePista = if typeof(pista) == "string" then " · Pista: " .. pista else ""
		-- Con una copa en curso, cuál de sus carreras viene (lo escribe
		-- ServicioCopa en "Copa", en JSON; aquí basta con saber si hay).
		local enCopa = typeof(EstadoPartida:GetAttribute("Copa")) == "string"
		local queEmpieza = if enCopa then "La próxima carrera de la copa empieza en " else "La carrera empieza en "
		textoAviso.Text = (if finFase > 0
			then queEmpieza .. tostring(restante)
			else "Esperando jugadores…") .. nombrePista
	elseif (fase == Nombres.Fases.Carrera or fase == Nombres.Fases.CuentaRegresiva) and not corriendo then
		-- Llegó tarde o no había lugar: la cámara sigue a la que va primera
		-- (CamaraMulita) y corre la siguiente.
		textoAviso.Text = "Mirando la carrera: corres la próxima"
	elseif fase == Nombres.Fases.Carrera and terminado then
		textoAviso.Text = "¡Terminaste " .. Formato.ordinal(numero(jugador, "Posicion")) .. "!"
	elseif fase == Nombres.Fases.Carrera and finFase > 0 then
		-- Ya llegó alguien: corre el tiempo límite para los demás.
		textoAviso.Text = "La carrera termina en " .. tostring(restante)
	else
		textoAviso.Text = ""
	end
end

RunService.RenderStepped:Connect(actualizar)
