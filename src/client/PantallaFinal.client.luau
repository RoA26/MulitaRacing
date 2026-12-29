--!strict
-- PantallaFinal
-- Al terminar la carrera, muestra el podio (1º, 2º y 3º) y la tabla con los
-- tiempos de todos. Al terminar una copa, lo mismo con los puntos de la copa
-- y los premios. Se esconde cuando la partida vuelve al lobby.
-- Los resultados los manda el servidor (ResultadosCarrera y ResultadosCopa);
-- aquí solo se dibujan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local Formato = require(ReplicatedStorage.Compartido.Formato)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local TiposCarrera = require(ReplicatedStorage.Compartido.TiposCarrera)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local MirarCarrera = require(script.Parent.MirarCarrera)

local Estilo = ConfiguracionInterfaz.PantallaFinal
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local ResultadosCarrera = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ResultadosCarrera") :: RemoteEvent
local ResultadosCopa = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ResultadosCopa") :: RemoteEvent
local AccionSala = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AccionSala") :: RemoteEvent
local ConfiguracionCopa = require(ReplicatedStorage.Compartido.ConfiguracionCopa)
local ConfiguracionTienda = require(ReplicatedStorage.Compartido.ConfiguracionTienda)

-- Una fila lista para dibujar: lo mismo para una carrera (Valor = tiempo) que
-- para la copa (Valor = puntos).
type Fila = {
	Nombre: string,
	Posicion: number,
	Valor: string,
	Premio: string,
}

local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "PantallaFinal"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.PantallaFinal
pantalla.Enabled = false -- Enabled = false esconde toda la capa de una vez
-- Que el fondo oscuro cubra también la franja de arriba donde están los botones
-- de Roblox (si no, quedaba una tira sin oscurecer).
pantalla.IgnoreGuiInset = true
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- ── Ayudas ──────────────────────────────────────────────────────────────────

-- Texto con el estilo común (ver ElementosInterfaz); aquí el nombre no importa.
local function crearTexto(texto: string, tamanoLetra: number, padre: Instance): TextLabel
	return ElementosInterfaz.crearTexto("Texto", texto, tamanoLetra, padre)
end

local function textoTiempo(tiempo: number?): string
	return if tiempo ~= nil then Formato.tiempo(tiempo) else "No terminó"
end

local function textoMonedas(monedas: number?): string
	return if monedas ~= nil then "+" .. monedas .. " mon." else ""
end

-- Lo que llega por un RemoteEvent no tiene tipo ("any"): Luau no puede saber qué
-- trae. Revisamos cada fila y la convertimos en un Resultado con tipo; así, si
-- algún día cambiamos el formato en el servidor y nos olvidamos de aquí, la
-- pantalla salta las filas raras en vez de romperse.
local function leerResultados(datos: any): { TiposCarrera.Resultado }
	local lista: { TiposCarrera.Resultado } = {}
	if typeof(datos) ~= "table" then
		return lista
	end
	for _, fila in datos do
		if typeof(fila) == "table" and typeof(fila.Nombre) == "string" and typeof(fila.Posicion) == "number" then
			local tiempo = if typeof(fila.Tiempo) == "number" then fila.Tiempo else nil
			local monedas = if typeof(fila.Monedas) == "number" then fila.Monedas else nil
			table.insert(lista, { Nombre = fila.Nombre, Posicion = fila.Posicion, Tiempo = tiempo, Monedas = monedas })
		end
	end
	return lista
end

-- ── Dibujar ─────────────────────────────────────────────────────────────────

-- Esquinas redondeadas.
local function redondear(objeto: GuiObject, radio: number)
	local esquinas = Instance.new("UICorner")
	esquinas.CornerRadius = UDim.new(0, radio)
	esquinas.Parent = objeto
end

-- Una celda de la tabla: texto alineado a un lado, en una columna de la fila.
local function celda(texto: string, x: number, ancho: number, alineacion: Enum.TextXAlignment, padre: Instance): TextLabel
	local etiqueta = crearTexto(texto, Estilo.TamanoTextoTabla, padre)
	etiqueta.Position = UDim2.new(0, x, 0, 0)
	etiqueta.Size = UDim2.new(0, ancho, 1, 0)
	etiqueta.TextXAlignment = alineacion
	-- Un nombre largo termina en "…" en vez de pisar la columna de al lado. (No
	-- se usa TextScaled: con la escala del celular quedaba de otro tamaño.)
	etiqueta.TextTruncate = Enum.TextTruncate.AtEnd
	return etiqueta
end

-- "conRevancha": muestra el botón "Revancha" (otra carrera en esta misma
-- pista; ver ServicioSala). Solo en una carrera suelta: en una copa, la
-- pista siguiente ya está decidida.
local function mostrar(tituloTexto: string, subtituloTexto: string, resultados: { Fila }, pie: string?, conRevancha: boolean?)
	-- Borramos lo de la carrera anterior, menos la escala del celular (UIScale),
	-- que se puso una sola vez al crear la capa.
	for _, hijo in pantalla:GetChildren() do
		if not hijo:IsA("UIScale") then
			hijo:Destroy()
		end
	end

	local fondo = Instance.new("Frame")
	fondo.Size = UDim2.fromScale(1, 1)
	fondo.BackgroundColor3 = Estilo.ColorFondo
	fondo.BackgroundTransparency = Estilo.TransparenciaFondo
	fondo.BorderSizePixel = 0
	fondo.Parent = pantalla

	-- La tarjeta con todo adentro.
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(Estilo.AnchoPanel, Estilo.AltoPanel)
	panel.BackgroundColor3 = Estilo.ColorPanel
	panel.BackgroundTransparency = Estilo.TransparenciaPanel
	panel.Parent = fondo
	redondear(panel, 16)
	local borde = Instance.new("UIStroke")
	borde.Color = Estilo.ColorBorde
	borde.Thickness = 2
	borde.Parent = panel

	local titulo = crearTexto(tituloTexto, Estilo.TamanoTitulo, panel)
	titulo.Position = UDim2.fromOffset(0, Estilo.Relleno)
	titulo.Size = UDim2.new(1, 0, 0, Estilo.AltoTitulo)
	titulo.Font = Enum.Font.GothamBlack
	local subtitulo = crearTexto(subtituloTexto, Estilo.TamanoSubtitulo, panel)
	subtitulo.Position = UDim2.fromOffset(0, Estilo.Relleno + Estilo.AltoTitulo)
	subtitulo.Size = UDim2.new(1, 0, 0, Estilo.AltoSubtitulo)
	subtitulo.TextColor3 = Estilo.ColorSubtitulo

	-- Podio. "base" es la línea de abajo de los tres bloques.
	local arriba = Estilo.Relleno + Estilo.AltoTitulo + Estilo.AltoSubtitulo
	local alturaMaxima = Estilo.AlturasPodio[1]
	local base = arriba + Estilo.AltoNombre + alturaMaxima
	-- Orden de izquierda a derecha: 2º, 1º, 3º (el ganador en el medio).
	local columnas = { { posicion = 2, lado = -1 }, { posicion = 1, lado = 0 }, { posicion = 3, lado = 1 } }
	for _, columna in columnas do
		local resultado = resultados[columna.posicion]
		if resultado == nil then
			continue -- menos de 3 corredores: esa columna queda vacía
		end
		local altura = Estilo.AlturasPodio[columna.posicion]
		local x = columna.lado * (Estilo.AnchoColumna + Estilo.SeparacionColumnas)

		local bloque = Instance.new("Frame")
		bloque.AnchorPoint = Vector2.new(0.5, 1) -- agarrado de abajo al centro
		bloque.Position = UDim2.new(0.5, x, 0, base)
		bloque.Size = UDim2.fromOffset(Estilo.AnchoColumna, altura)
		bloque.BackgroundColor3 = Estilo.ColoresPodio[columna.posicion]
		bloque.BorderSizePixel = 0
		bloque.Parent = panel
		redondear(bloque, 10)

		local textoBloque = crearTexto(
			Formato.ordinal(columna.posicion) .. "\n" .. resultado.Valor,
			Estilo.TamanoTextoPodio,
			bloque
		)
		textoBloque.Size = UDim2.fromScale(1, 1)

		local nombre = crearTexto(resultado.Nombre, Estilo.TamanoTextoNombre, panel)
		nombre.AnchorPoint = Vector2.new(0.5, 1)
		nombre.Position = UDim2.new(0.5, x, 0, base - altura)
		nombre.Size = UDim2.fromOffset(Estilo.AnchoColumna + Estilo.SeparacionColumnas, Estilo.AltoNombre)
		-- Si el nombre es muy largo, termina en "…" en vez de salirse.
		nombre.TextTruncate = Enum.TextTruncate.AtEnd
	end

	-- Tabla con todos, debajo del podio, en columnas: puesto, nombre, tiempo y
	-- monedas ganadas (solo los jugadores las tienen).
	local tabla = Instance.new("Frame")
	tabla.Position = UDim2.new(0, Estilo.Relleno, 0, base + Estilo.SeparacionTabla)
	tabla.Size = UDim2.new(1, -2 * Estilo.Relleno, 0, #resultados * (Estilo.AltoFila + 2))
	tabla.BackgroundTransparency = 1
	tabla.Parent = panel
	local listaFilas = Instance.new("UIListLayout")
	listaFilas.SortOrder = Enum.SortOrder.LayoutOrder
	listaFilas.Padding = UDim.new(0, 2)
	listaFilas.Parent = tabla

	local miNombre = Players.LocalPlayer.DisplayName
	local anchoTabla = Estilo.AnchoPanel - 2 * Estilo.Relleno
	local C = Estilo.Columnas
	-- Cinco márgenes: antes de cada una de las 4 columnas y uno al final.
	local anchoNombre = anchoTabla - C.Puesto - C.Tiempo - C.Monedas - 5 * C.Margen
	for _, resultado in resultados do
		local fila = Instance.new("Frame")
		fila.Size = UDim2.new(1, 0, 0, Estilo.AltoFila)
		fila.LayoutOrder = resultado.Posicion
		-- Tu fila se marca con el color del borde; las demás, apenas más claras.
		local esMia = resultado.Nombre == miNombre
		fila.BackgroundColor3 = if esMia then Estilo.ColorBorde else Estilo.ColorFila
		fila.BackgroundTransparency = if esMia then Estilo.TransparenciaFilaMia else Estilo.TransparenciaFila
		fila.Parent = tabla
		redondear(fila, 6)

		local x = C.Margen
		celda(Formato.ordinal(resultado.Posicion), x, C.Puesto, Enum.TextXAlignment.Center, fila)
		x += C.Puesto + C.Margen
		celda(resultado.Nombre, x, anchoNombre, Enum.TextXAlignment.Left, fila)
		x += anchoNombre + C.Margen
		celda(resultado.Valor, x, C.Tiempo, Enum.TextXAlignment.Right, fila)
		x += C.Tiempo + C.Margen
		local premio = celda(resultado.Premio, x, C.Monedas, Enum.TextXAlignment.Right, fila)
		premio.TextColor3 = Estilo.ColorMonedas
	end

	-- Una línea más debajo de la tabla (por ejemplo, quién se lleva la skin).
	local altoPie = 0
	if pie ~= nil then
		altoPie = Estilo.AltoFila
		local textoPie = crearTexto(pie, Estilo.TamanoTextoTabla, panel)
		textoPie.Position = UDim2.new(0, Estilo.Relleno, 0, base + Estilo.SeparacionTabla + #resultados * (Estilo.AltoFila + 2) + 4)
		textoPie.Size = UDim2.new(1, -2 * Estilo.Relleno, 0, Estilo.AltoFila)
		textoPie.TextColor3 = Estilo.ColorMonedas
		textoPie.TextWrapped = true
	end

	-- Revancha: pide otra carrera en esta pista. Es votar esa pista y
	-- apuntarse ("¡ME APUNTO!") para el lobby que viene (lo anota el
	-- servidor); si todos responden, la cuenta del lobby se acorta.
	local altoRevancha = 0
	if conRevancha == true then
		altoRevancha = Estilo.AltoBotonRevancha + Estilo.SeparacionTabla
		local boton = Instance.new("TextButton")
		boton.Name = "Revancha"
		boton.AnchorPoint = Vector2.new(0.5, 0)
		boton.Position = UDim2.new(0.5, 0, 0, base + Estilo.SeparacionTabla + #resultados * (Estilo.AltoFila + 2) + altoPie + Estilo.SeparacionTabla)
		boton.Size = UDim2.fromOffset(Estilo.AnchoBotonRevancha, Estilo.AltoBotonRevancha)
		boton.BackgroundColor3 = Estilo.ColorBotonRevancha
		boton.Font = Enum.Font.GothamBold
		boton.TextSize = Estilo.TamanoTextoTabla
		boton.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
		boton.TextStrokeTransparency = 0
		boton.Text = "Revancha en esta pista"
		boton.Parent = panel
		redondear(boton, 10)
		boton.Activated:Connect(function()
			AccionSala:FireServer("Revancha")
			boton.Text = "✓ Revancha pedida"
			boton.AutoButtonColor = false
			boton.Active = false
		end)
	end

	-- La tarjeta termina justo debajo de la última fila (con menos corredores,
	-- queda más baja).
	local alto = base + Estilo.SeparacionTabla + #resultados * (Estilo.AltoFila + 2) + altoPie + altoRevancha + Estilo.Relleno
	panel.Size = UDim2.fromOffset(Estilo.AnchoPanel, math.min(alto, Estilo.AltoPanel))

	pantalla.Enabled = true
end

-- Si la carrera es de una copa, el subtítulo lo dice (atributo "Copa", en
-- JSON; ver ServicioCopa).
local function textoCopa(): string
	local texto = EstadoPartida:GetAttribute("Copa")
	if typeof(texto) ~= "string" then
		return ""
	end
	local bien, copa = pcall(function()
		return game:GetService("HttpService"):JSONDecode(texto)
	end)
	if not bien or typeof(copa) ~= "table" or typeof(copa.Hechas) ~= "number" or typeof(copa.Total) ~= "number" then
		return ""
	end
	return string.format(" · Copa: carrera %d de %d", copa.Hechas, copa.Total)
end

-- Los resultados son para quien corrió o miró la carrera (VER LA CARRERA):
-- a quien estaba en el corral o en el menú haciendo otra cosa no se le
-- tapa la pantalla.
local function leToca(): boolean
	return Players.LocalPlayer:GetAttribute("Corriendo") == true or MirarCarrera.vioLaCarrera()
end

ResultadosCarrera.OnClientEvent:Connect(function(datos: any)
	if not leToca() then
		return
	end
	-- Se espera un momento: el servidor suma los puntos de la copa justo
	-- después de mandar los resultados.
	task.wait(0.2)
	local filas: { Fila } = {}
	for _, r in leerResultados(datos) do
		table.insert(filas, { Nombre = r.Nombre, Posicion = r.Posicion, Valor = textoTiempo(r.Tiempo), Premio = textoMonedas(r.Monedas) })
	end
	local pista = EstadoPartida:GetAttribute("Pista")
	local copa = textoCopa()
	-- La revancha es para quien corrió (quien solo miró se apunta en la sala).
	local corrio = Players.LocalPlayer:GetAttribute("Corriendo") == true
	mostrar("Resultados", (if typeof(pista) == "string" then "Pista: " .. pista else "") .. copa, filas, nil, copa == "" and corrio)
end)

-- El final de la copa: la tabla con los puntos y los premios. Igual que con
-- los resultados, cada fila se revisa antes de usarla.
ResultadosCopa.OnClientEvent:Connect(function(datos: any)
	if typeof(datos) ~= "table" or not leToca() then
		return
	end
	local filas: { Fila } = {}
	local pie: string? = nil
	for _, f in datos do
		if typeof(f) ~= "table" or typeof(f.Nombre) ~= "string" or typeof(f.Posicion) ~= "number" or typeof(f.Puntos) ~= "number" then
			continue
		end
		local nombre = if f.Presente == false then f.Nombre .. " (se fue)" else f.Nombre
		local monedas = if typeof(f.Monedas) == "number" then f.Monedas else nil
		table.insert(filas, { Nombre = nombre, Posicion = f.Posicion, Valor = f.Puntos .. " pts", Premio = textoMonedas(monedas) })
		if typeof(f.Skin) == "string" then
			local skin = ConfiguracionTienda.Skins[f.Skin]
			pie = string.format("%s gana la copa y se lleva la skin %s", f.Nombre, if skin ~= nil then skin.Nombre else f.Skin)
		end
	end
	table.sort(filas, function(a: Fila, b: Fila): boolean
		return a.Posicion < b.Posicion
	end)
	if pie == nil and filas[1] ~= nil then
		pie = filas[1].Nombre .. " gana la copa"
	end
	mostrar("¡Copa terminada!", string.format("%d carreras · puntos totales", ConfiguracionCopa.Carreras), filas, pie)
end)

-- GetAttributeChangedSignal avisa cada vez que cambia UN atributo concreto.
-- Al volver al lobby, escondemos los resultados.
EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(function()
	if EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Lobby then
		pantalla.Enabled = false
	end
end)
