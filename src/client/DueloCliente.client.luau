--!strict
-- DueloCliente
-- Lo que ve y aprieta el jugador en un duelo de flechas (el evento "LAS
-- PALABRAS NO IMPORTAN" y el poder "¡PIQUE!"):
--   - el aviso: pantalla oscurecida y la frase en grande;
--   - la flecha que toca, grande en el centro, con una barra del tiempo que
--     queda; se pone verde o roja según lo que diga el servidor;
--   - en el pique, franjas inclinadas a la izquierda con cada participante;
--   - el resultado.
-- Se responde con flechas, WASD o la cruz del mando; en el celular,
-- deslizando el dedo en cualquier dirección y lugar de la pantalla (una capa
-- transparente encima de todo recibe el dedo, así no se aprietan otros
-- botones ni se mueve nada más).
-- Sin destellos: lo que aparece entra suave, y con "efectos reducidos" la
-- pantalla se oscurece menos, no pierde color y las flechas no hacen "pop".
-- Cada respuesta se manda al servidor, que es quien decide si vale.

local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ConfiguracionDuelo = require(ReplicatedStorage.Compartido.ConfiguracionDuelo)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local Formato = require(ReplicatedStorage.Compartido.Formato)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ConfiguracionAyudas = require(ReplicatedStorage.Compartido.ConfiguracionAyudas)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local Dispositivo = require(script.Parent.Dispositivo)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local C = ConfiguracionDuelo
local Estilo = ConfiguracionInterfaz.Duelo
local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local TeclaDuelo = Remotos:WaitForChild("TeclaDuelo") :: RemoteEvent
local AvisoDuelo = Remotos:WaitForChild("AvisoDuelo") :: RemoteEvent

-- Cómo se dibuja cada flecha. Triángulos: la letra GothamBold los tiene (las
-- flechas finas "↑" podrían salir como un cuadradito vacío).
local DIBUJO: { [string]: string } = { Arriba = "▲", Derecha = "▶", Abajo = "▼", Izquierda = "◀" }
-- Qué teclas son cada flecha.
local TECLAS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Up] = "Arriba",
	[Enum.KeyCode.W] = "Arriba",
	[Enum.KeyCode.DPadUp] = "Arriba",
	[Enum.KeyCode.Right] = "Derecha",
	[Enum.KeyCode.D] = "Derecha",
	[Enum.KeyCode.DPadRight] = "Derecha",
	[Enum.KeyCode.Down] = "Abajo",
	[Enum.KeyCode.S] = "Abajo",
	[Enum.KeyCode.DPadDown] = "Abajo",
	[Enum.KeyCode.Left] = "Izquierda",
	[Enum.KeyCode.A] = "Izquierda",
	[Enum.KeyCode.DPadLeft] = "Izquierda",
}

-- ── Pantalla ─────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Duelo"
pantalla.ResetOnSpawn = false
pantalla.IgnoreGuiInset = true
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Duelo
pantalla.Parent = jugador:WaitForChild("PlayerGui")

-- La capa oscura del aviso.
local oscuro = Instance.new("Frame")
oscuro.Name = "Oscuro"
oscuro.Size = UDim2.fromScale(1, 1)
oscuro.BackgroundColor3 = Color3.new(0, 0, 0)
oscuro.BackgroundTransparency = 1
oscuro.BorderSizePixel = 0
oscuro.ZIndex = 1
oscuro.Parent = pantalla

-- La capa transparente que recibe el dedo en el celular (encima de los otros
-- botones, debajo de lo que se dibuja del duelo).
local capaDedo = Instance.new("TextButton")
capaDedo.Name = "CapaDedo"
capaDedo.Size = UDim2.fromScale(1, 1)
capaDedo.BackgroundTransparency = 1
capaDedo.Text = ""
capaDedo.AutoButtonColor = false
capaDedo.ZIndex = 2
capaDedo.Visible = false
capaDedo.Parent = pantalla

local function texto(nombre: string, tamano: number, altura: number, ancho: number): TextLabel
	local t = ElementosInterfaz.crearTexto(nombre, "", tamano, pantalla)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, altura)
	t.Size = UDim2.fromOffset(ancho, tamano + 12)
	t.ZIndex = 5
	t.TextWrapped = true
	return t
end

local frase = texto("Frase", Estilo.TamanoFrase, Estilo.AlturaFrase, 900)
frase.TextColor3 = Estilo.ColorFrase
frase.Font = Enum.Font.GothamBlack
local ayuda = texto("Ayuda", Estilo.TamanoAyuda, Estilo.AlturaFrase + 0.08, 800)
local resultado = texto("Resultado", Estilo.TamanoResultado, Estilo.AlturaResultado, 900)
resultado.TextColor3 = Estilo.ColorFrase
resultado.Font = Enum.Font.GothamBlack
local detalle = texto("Detalle", Estilo.TamanoDetalle, Estilo.AlturaResultado + 0.08, 800)
detalle.TextColor3 = Estilo.ColorAviso
-- El podio del evento puede ser largo: entra en dos líneas en vez de cortarse.
detalle.AnchorPoint = Vector2.new(0.5, 0)
detalle.Position = UDim2.fromScale(0.5, Estilo.AlturaResultado + 0.05)
detalle.Size = UDim2.fromOffset(800, Estilo.TamanoDetalle * 2 + 16)

-- La flecha grande, con su barra y el contador.
local flecha = ElementosInterfaz.crearTexto("Flecha", "", Estilo.TamanoTextoFlecha, pantalla)
flecha.AnchorPoint = Vector2.new(0.5, 0.5)
flecha.Position = UDim2.fromScale(0.5, Estilo.AlturaFlecha)
flecha.Size = UDim2.fromOffset(Estilo.TamanoFlecha, Estilo.TamanoFlecha)
flecha.BackgroundColor3 = Estilo.ColorFlecha
flecha.BackgroundTransparency = 0.1
flecha.ZIndex = 5
flecha.Visible = false
local esquinasFlecha = Instance.new("UICorner")
esquinasFlecha.CornerRadius = UDim.new(0, 16)
esquinasFlecha.Parent = flecha
local escalaFlecha = Instance.new("UIScale")
escalaFlecha.Parent = flecha

local fondoBarra = Instance.new("Frame")
fondoBarra.Name = "Barra"
fondoBarra.AnchorPoint = Vector2.new(0.5, 0)
fondoBarra.Position = UDim2.new(0.5, 0, 1, 10)
fondoBarra.Size = UDim2.new(1.4, 0, 0, Estilo.AltoBarra)
fondoBarra.BackgroundColor3 = Estilo.ColorFondoBarra
fondoBarra.BorderSizePixel = 0
fondoBarra.ZIndex = 5
fondoBarra.Parent = flecha
local barra = Instance.new("Frame")
barra.Size = UDim2.fromScale(1, 1)
barra.BackgroundColor3 = Estilo.ColorBarra
barra.BorderSizePixel = 0
barra.ZIndex = 6
barra.Parent = fondoBarra
local contador = ElementosInterfaz.crearTexto("Contador", "", Estilo.TamanoContador, flecha)
contador.AnchorPoint = Vector2.new(0.5, 0)
contador.Position = UDim2.new(0.5, 0, 1, 14 + Estilo.AltoBarra)
contador.Size = UDim2.fromOffset(420, Estilo.TamanoContador + 8)
contador.ZIndex = 5

-- Las franjas del pique.
local franjas = Instance.new("Frame")
franjas.Name = "Franjas"
franjas.BackgroundTransparency = 1
franjas.Position = UDim2.fromScale(Estilo.FranjaX, Estilo.FranjaY)
franjas.Size = UDim2.fromOffset(Estilo.AnchoFranja + 40, 4 * (Estilo.AltoFranja + Estilo.SeparacionFranjas))
franjas.ZIndex = 4
franjas.Visible = false
franjas.Parent = pantalla

-- ── Estado ───────────────────────────────────────────────────────────────────
type Participante = { Nombre: string, UserId: number?, Aciertos: number }

local participo = false
local tiempos: { number } = {}
local total = 0
local indiceActual = 0
local cierraActual = 0
local respondida: { [number]: boolean } = {}
local aciertos = 0
local mensajeHasta = 0
local franjaDe: { [string]: Frame? } = {}

local function reducidos(): boolean
	return PreferenciasEfectos.reducidos()
end

local function oscurecer(si: boolean)
	local objetivo = if si then 1 - (if reducidos() then C.OscuridadReducida else C.Oscuridad) else 1
	TweenService:Create(oscuro, TweenInfo.new(C.TiempoOscurecer), { BackgroundTransparency = objetivo }):Play()
end

local function pintarContador()
	contador.Text = string.format("Flecha %d de %d · %d %s", indiceActual, total, aciertos, if aciertos == 1 then "acierto" else "aciertos")
end

-- ── Franjas del pique ────────────────────────────────────────────────────────
local function armarFranjas(lista: { Participante })
	for _, hijo in franjas:GetChildren() do
		hijo:Destroy()
	end
	table.clear(franjaDe)
	for i, p in lista do
		local f = Instance.new("Frame")
		f.Name = "Franja" .. i
		f.Position = UDim2.fromOffset((i - 1) * 8, (i - 1) * (Estilo.AltoFranja + Estilo.SeparacionFranjas))
		f.Size = UDim2.fromOffset(Estilo.AnchoFranja, Estilo.AltoFranja)
		f.Rotation = Estilo.InclinacionFranja
		f.BackgroundColor3 = Estilo.ColoresFranja[(i - 1) % #Estilo.ColoresFranja + 1]
		f.BackgroundTransparency = 0.15
		f.BorderSizePixel = 0
		f.ZIndex = 4
		f.Parent = franjas
		local esquinas = Instance.new("UICorner")
		esquinas.CornerRadius = UDim.new(0, 10)
		esquinas.Parent = f
		-- La cara: la foto del avatar de un jugador, o la inicial de una IA.
		local cara = Instance.new("ImageLabel")
		cara.Name = "Cara"
		cara.Position = UDim2.fromOffset(6, 4)
		cara.Size = UDim2.fromOffset(Estilo.AltoFranja - 8, Estilo.AltoFranja - 8)
		cara.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
		cara.ZIndex = 5
		cara.Parent = f
		local redonda = Instance.new("UICorner")
		redonda.CornerRadius = UDim.new(0.5, 0)
		redonda.Parent = cara
		local userId = p.UserId
		if userId ~= nil then
			task.spawn(function()
				local bien, imagen = pcall(function()
					return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
				end)
				if bien then
					cara.Image = imagen
				end
			end)
		else
			local inicial = ElementosInterfaz.crearTexto("Inicial", string.sub(p.Nombre, 1, 1), Estilo.TamanoNombreFranja, cara)
			inicial.Size = UDim2.fromScale(1, 1)
			inicial.ZIndex = 6
		end
		local nombre = ElementosInterfaz.crearTexto("Nombre", p.Nombre, Estilo.TamanoNombreFranja, f)
		nombre.Position = UDim2.fromOffset(Estilo.AltoFranja + 4, 0)
		nombre.Size = UDim2.new(1, -Estilo.AltoFranja - 60, 1, 0)
		nombre.TextXAlignment = Enum.TextXAlignment.Left
		nombre.TextTruncate = Enum.TextTruncate.AtEnd
		nombre.ZIndex = 5
		local puntos = ElementosInterfaz.crearTexto("Aciertos", tostring(p.Aciertos), Estilo.TamanoNombreFranja + 6, f)
		puntos.AnchorPoint = Vector2.new(1, 0)
		puntos.Position = UDim2.new(1, -10, 0, 0)
		puntos.Size = UDim2.new(0, 50, 1, 0)
		puntos.TextXAlignment = Enum.TextXAlignment.Right
		puntos.ZIndex = 5
		franjaDe[p.Nombre] = f
	end
end

local function actualizarFranjas(lista: { Participante })
	for _, p in lista do
		local f = franjaDe[p.Nombre]
		if f ~= nil then
			(f:FindFirstChild("Aciertos") :: TextLabel).Text = tostring(p.Aciertos)
		end
	end
end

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
	if estado == Enum.UserInputState.Begin then
		local simbolo = TECLAS[entrada.KeyCode]
		if simbolo ~= nil then
			responder(simbolo)
		end
	end
	-- Sink: mientras dura el duelo, estas teclas no hacen otra cosa.
	return Enum.ContextActionResult.Sink
end

local function escuchar(si: boolean)
	if si then
		local lista = {}
		for tecla in TECLAS do
			table.insert(lista, tecla)
		end
		ContextActionService:BindActionAtPriority("RespuestaDuelo", alTecla, false, Enum.ContextActionPriority.High.Value, table.unpack(lista))
	else
		ContextActionService:UnbindAction("RespuestaDuelo")
	end
	-- La capa para deslizar, solo en el celular.
	capaDedo.Visible = si and ControlesTactiles.activos()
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

-- ── Mostrar y esconder ───────────────────────────────────────────────────────
local function mostrarMensaje(arriba: string, abajo: string, segundos: number)
	resultado.Text = arriba
	detalle.Text = abajo
	mensajeHasta = os.clock() + segundos
end

local function terminar()
	participo = false
	indiceActual = 0
	escuchar(false)
	flecha.Visible = false
	franjas.Visible = false
	frase.Text = ""
	ayuda.Text = ""
	oscurecer(false)
	table.clear(inicioDedo)
end

local function alEmpezar(datos: any)
	if typeof(datos) ~= "table" or typeof(datos.Participantes) ~= "table" then
		return
	end
	local lista: { Participante } = {}
	local estoy = false
	for _, p in datos.Participantes do
		if typeof(p) == "table" and typeof(p.Nombre) == "string" then
			table.insert(lista, {
				Nombre = p.Nombre,
				UserId = if typeof(p.UserId) == "number" then p.UserId else nil,
				Aciertos = if typeof(p.Aciertos) == "number" then p.Aciertos else 0,
			})
			if p.UserId == jugador.UserId then
				estoy = true
			end
		end
	end
	local esEvento = datos.Tipo == "Evento"
	tiempos = if typeof(datos.Tiempos) == "table" then datos.Tiempos else {}
	total = if typeof(datos.Flechas) == "number" then datos.Flechas else C.Flechas
	table.clear(respondida)
	aciertos = 0
	indiceActual = 0
	participo = estoy
	mensajeHasta = 0
	resultado.Text = ""
	detalle.Text = ""

	if not estoy then
		-- Un duelo de otros (o ya terminaste la carrera): solo un aviso chico.
		local nombres = {}
		for _, p in lista do
			table.insert(nombres, p.Nombre)
		end
		local aviso = if esEvento then C.Evento.Frase else "¡Pique! " .. table.concat(nombres, " vs ")
		mostrarMensaje("", aviso, C.TiempoMensaje)
		return
	end
	if esEvento then
		frase.Text = C.Evento.Frase
		oscurecer(true)
	else
		local retador = if typeof(datos.Retador) == "string" then datos.Retador else "Alguien"
		frase.Text = if retador == jugador.DisplayName then "¡PIQUE!" else "¡PIQUE! " .. retador .. " te reta"
		armarFranjas(lista)
		franjas.Visible = true
	end
	-- Con qué se responde, según con qué se juega ("flechas o WASD", "la cruz
	-- del mando", "desliza el dedo").
	local como = Dispositivo.elegir(ConfiguracionAyudas.Flechas)
	ayuda.Text = "Responde cada flecha: " .. como
	escuchar(true)
end

local function alFlecha(indice: any, simbolo: any, cierra: any)
	if not participo or typeof(indice) ~= "number" or typeof(simbolo) ~= "string" or typeof(cierra) ~= "number" then
		return
	end
	indiceActual = indice
	cierraActual = cierra
	-- Al salir la primera, el aviso se va.
	frase.Text = ""
	ayuda.Text = ""
	oscurecer(false)
	flecha.Visible = true
	flecha.Text = DIBUJO[simbolo] or "?"
	flecha.BackgroundColor3 = Estilo.ColorFlecha
	pintarContador()
	if not reducidos() then
		escalaFlecha.Scale = Estilo.EscalaPop
		TweenService:Create(escalaFlecha, TweenInfo.new(Estilo.DuracionPop), { Scale = 1 }):Play()
	end
end

local function alResultado(datos: any)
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
		local podio = {}
		for _, fila in tabla do
			if typeof(fila) == "table" and typeof(fila.Premio) == "number" and typeof(fila.Nombre) == "string" then
				table.insert(podio, string.format("%s %s (%d)", Formato.ordinal(fila.Puesto), fila.Nombre, fila.Aciertos))
			end
		end
		local resumen = if #podio > 0 then table.concat(podio, " · ") else "Nadie acertó: sin premios"
		if miFila ~= nil and typeof(miFila.Premio) == "number" then
			local premio = C.Evento.Premios[miFila.Premio]
			mostrarMensaje("¡" .. premio.Nombre .. "!", string.format("%s puesto con %d aciertos · %s", Formato.ordinal(miFila.Puesto), miFila.Aciertos, resumen), C.TiempoMensaje)
		elseif miFila ~= nil then
			mostrarMensaje(string.format("%d de %d", miFila.Aciertos, datos.Flechas or total), "Sin premio esta vez · " .. resumen, C.TiempoMensaje)
		else
			mostrarMensaje("", resumen, C.TiempoMensaje)
		end
	else
		local ganadores = if typeof(datos.Ganadores) == "table" then datos.Ganadores else {}
		if #ganadores == 0 then
			if miFila ~= nil then
				mostrarMensaje("Nadie acertó", "El pique quedó sin ganador", C.TiempoMensaje)
			end
			return
		end
		local grito = if datos.Perfecto == true then C.Pique.TextoPerfecto else C.Pique.TextoGano
		local nombres = table.concat(ganadores, " y ")
		local gane = table.find(ganadores, jugador.DisplayName) ~= nil
		local turbo = string.format("%d aciertos · %s", datos.Aciertos or 0, C.Pique.Premio.Nombre)
		if miFila ~= nil then
			mostrarMensaje(grito, (if gane then "¡Tú! " else nombres .. " · ") .. turbo, C.TiempoMensaje)
		else
			mostrarMensaje("", nombres .. " " .. grito, C.TiempoMensaje)
		end
	end
end

AvisoDuelo.OnClientEvent:Connect(function(que: any, a: any, b: any, c: any)
	if que == "Empieza" then
		alEmpezar(a)
	elseif que == "Flecha" then
		alFlecha(a, b, c)
	elseif que == "Respuesta" then
		-- a = número de flecha, b = "acierto" o "fallo".
		if a == indiceActual then
			flecha.BackgroundColor3 = if b == "acierto" then Estilo.ColorAcierto else Estilo.ColorError
		end
		if b == "acierto" then
			aciertos += 1
			pintarContador()
		end
	elseif que == "Marcador" then
		-- a = flecha que se cerró, b = participantes con sus aciertos.
		if typeof(b) == "table" then
			actualizarFranjas(b)
		end
	elseif que == "Resultado" then
		alResultado(a)
	elseif que == "Cancelado" then
		terminar()
	end
end)

-- ── Color de la cámara lenta (para todos) ────────────────────────────────────
local filtro = Instance.new("ColorCorrectionEffect")
filtro.Name = "DueloLento"
filtro.Parent = Lighting
local info = TweenInfo.new(C.TiempoTransicion)

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
local lentoAntes = false
RunService.RenderStepped:Connect(function()
	local ahora = Reloj.ahora()
	if os.clock() > mensajeHasta then
		resultado.Text = ""
		detalle.Text = ""
	end
	-- La barra: cuánto le queda a la flecha. Si se cerró sin respuesta, gris.
	if flecha.Visible and indiceActual > 0 then
		local duracion = tiempos[indiceActual] or C.TiempoUltima
		barra.Size = UDim2.fromScale(math.clamp((cierraActual - ahora) / duracion, 0, 1), 1)
		if ahora > cierraActual and not respondida[indiceActual] then
			flecha.BackgroundColor3 = Estilo.ColorSinRespuesta
		end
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
