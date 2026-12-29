--!strict
-- Tutorial
-- Ayudas cortas, de una línea, arriba al centro (en el cielo: no tapan la
-- pista), una a la vez:
--   - En la PRIMERA carrera de cada visita: cómo manejar (en la cuenta
--     regresiva), cómo se hace el galope, qué es un perfecto y cómo
--     reaparecer. Las tres primeras se saltan si ya hiciste la práctica.
--   - La PRIMERA vez que te toca cada poder o entras a cada tipo de duelo:
--     qué hace y con qué botón (ConfiguracionAyudas). Esas se guardan en tus
--     datos (remoto MarcarAyuda): no se repiten en la próxima visita.
-- Los textos dependen de con qué se está jugando (teclado, mando o celular;
-- ver Dispositivo). Solo muestra texto: no cambia nada del juego.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionAyudas = require(ReplicatedStorage.Compartido.ConfiguracionAyudas)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Dispositivo = require(script.Parent.Dispositivo)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local MiMulita = require(script.Parent.MiMulita)
local PreferenciasManejo = require(script.Parent.PreferenciasManejo)
local NombresPoderes = require(game:GetService("ReplicatedStorage").Compartido.NombresPoderes)

local Estilo = ConfiguracionInterfaz.Tutorial
local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local ResultadoGalope = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ResultadoGalope") :: RemoteEvent
local AvisoDuelo = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoDuelo") :: RemoteEvent
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent
local MarcarAyuda = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("MarcarAyuda") :: RemoteEvent

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- ── Pantalla ─────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
pantalla.Name = "Tutorial"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Carrera
EscalaInterfaz.aplicar(pantalla)
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local cartel = ElementosInterfaz.crearTexto("Consejo", "", Estilo.TamanoTexto, pantalla)
cartel.AnchorPoint = Vector2.new(0.5, 0)
cartel.Position = UDim2.new(0.5, 0, 0, Estilo.Arriba) -- en un duelo baja: ver posicionEnDuelo
cartel.Size = UDim2.fromOffset(Estilo.Ancho, Estilo.Alto)
cartel.TextColor3 = Estilo.ColorTexto
cartel.BackgroundColor3 = Estilo.ColorFondo
cartel.BackgroundTransparency = Estilo.TransparenciaFondo
-- TextWrapped: si el texto no entra en una línea, sigue en la siguiente.
cartel.TextWrapped = true
cartel.Visible = false
local esquinas = Instance.new("UICorner")
esquinas.Parent = cartel

-- ── Con qué se juega ─────────────────────────────────────────────────────────
type Dispositivo = Dispositivo.Tipo

-- Los textos de cada consejo, para cada dispositivo.
local TEXTOS: { [string]: { [Dispositivo]: string } } = {
	Manejar = {
		teclado = "W acelera · S frena · A y D giran",
		mando = "Gatillo derecho acelera · izquierdo frena · palanca gira",
		tactil = "Acelera sola · ◀ ▶ para girar · FRENAR para frenar",
	},
	Galope = {
		teclado = "GALOPE: Espacio, y otra vez cuando el anillo llegue al círculo",
		mando = "GALOPE: botón A, y otra vez cuando el anillo llegue al círculo",
		tactil = "Toca GALOPE, y otra vez cuando el anillo llegue al círculo",
	},
	Estamina = {
		teclado = "Cada galope gasta estamina. A tiempo justo = turbo perfecto",
		mando = "Cada galope gasta estamina. A tiempo justo = turbo perfecto",
		tactil = "Cada galope gasta estamina. A tiempo justo = turbo perfecto",
	},
	Reaparecer = {
		teclado = "¿Atascado? Retroceso te devuelve al último punto de control",
		mando = "¿Atascado? Y te devuelve al último punto de control",
		tactil = "¿Atascado? VOLVER te devuelve al último punto de control",
	},
}

-- ── Estado ───────────────────────────────────────────────────────────────────
local mostrados: { [string]: boolean } = {}
local cola: { string } = {}
local actual: string? = nil
local actualHasta = 0
-- Ya corrió su primera carrera entera: no hay más consejos.
local terminado = false
local corrioAlgunaVez = false

-- Las ayudas guardadas que ya viste (atributo "Ayudas", lo publica el
-- servidor) más las que se vieron en esta visita.
local vistasAhora: { [string]: boolean } = {}
local function yaVista(clave: string): boolean
	if vistasAhora[clave] then
		return true
	end
	local guardadas = jugador:GetAttribute("Ayudas")
	return typeof(guardadas) == "string" and table.find(string.split(guardadas, ","), clave) ~= nil
end

-- Los consejos de la primera carrera que enseña la práctica.
local DE_LA_PRACTICA: { [string]: boolean } = { Manejar = true, Galope = true, Estamina = true }

-- Pone un consejo en la fila (si nunca se mostró).
local function pedir(nombre: string)
	if terminado or mostrados[nombre] then
		return
	end
	mostrados[nombre] = true
	if DE_LA_PRACTICA[nombre] and yaVista(ConfiguracionAyudas.Practica) then
		return
	end
	table.insert(cola, nombre)
end

-- La ayuda de un poder o duelo, si es la primera vez: pasa adelante de la
-- fila (sirve justo ahora) y se anota como vista.
local function pedirAyuda(clave: string)
	-- En la práctica manda su propio panel: la ayuda se guarda para la
	-- primera vez en una carrera de verdad.
	if ConfiguracionAyudas.Textos[clave] == nil or yaVista(clave) or jugador:GetAttribute("EnPractica") == true then
		return
	end
	vistasAhora[clave] = true
	MarcarAyuda:FireServer(clave)
	table.insert(cola, 1, "Ayuda:" .. clave)
	-- Si había otro consejo en pantalla, deja lugar a este.
	actual = nil
end

-- El texto de un consejo o una ayuda, según con qué se juega.
local function textoDe(nombre: string, tipo: Dispositivo): string
	local clave = string.match(nombre, "^Ayuda:(.+)$")
	if clave == nil then
		return TEXTOS[nombre][tipo]
	end
	local texto = ConfiguracionAyudas.Textos[clave] or ""
	texto = string.gsub(texto, "{b}", ConfiguracionAyudas.BotonPoder[tipo])
	texto = string.gsub(texto, "{q}", ConfiguracionAyudas.BotonCambiar[tipo])
	texto = string.gsub(texto, "{f}", PreferenciasManejo.textoRespuesta(tipo))
	texto = NombresPoderes.rellenar(texto, clave)
	return texto
end

ResultadoGalope.OnClientEvent:Connect(function(resultado: string)
	-- Después del primer galope de verdad (no uno rechazado por falta de
	-- estamina), el consejo de la estamina.
	if resultado ~= Nombres.Galope.Rechazado and jugador:GetAttribute("Corriendo") == true then
		pedir("Estamina")
	end
end)

-- ¿Estás en un duelo ahora? Mientras dura, la banda de las franjas ocupa el
-- lugar del consejo (arriba) y el consejo baja, justo debajo de ella (ver
-- DueloCliente).
local enMiDuelo = false
local Duelo = ConfiguracionInterfaz.Duelo
local posicionNormal = UDim2.new(0.5, 0, 0, Estilo.Arriba)
local posicionEnDuelo = UDim2.new(0.5, 0, Duelo.AlturaAyudaTutorial, Estilo.MargenBajoFlecha)

-- Al empezar el primer duelo de cada tipo en que estás: cómo se responde.
AvisoDuelo.OnClientEvent:Connect(function(que: any, datos: any)
	if que == "Resultado" or que == "Cancelado" then
		enMiDuelo = false
		return
	end
	if que ~= "Empieza" or typeof(datos) ~= "table" or typeof(datos.Participantes) ~= "table" then
		return
	end
	for _, p in datos.Participantes do
		if typeof(p) == "table" and p.UserId == jugador.UserId then
			enMiDuelo = true
			pedirAyuda("DueloEvento")
		end
	end
end)

-- El primer meteorito que ves venir (mientras corres): cómo se esquiva.
AvisoEfecto.OnClientEvent:Connect(function(tipo: any)
	if tipo == "MeteoritoAviso" and jugador:GetAttribute("Corriendo") == true then
		pedirAyuda("Meteorito")
	end
end)

-- La primera vez que te toca cada poder (en carrera o en la práctica), y
-- la primera vez que vas en el rebufo de alguien.
RunService.Heartbeat:Connect(function()
	local m = mulita
	local poder = if m ~= nil then m:GetAttribute("Poder") else nil
	if typeof(poder) == "string" then
		pedirAyuda(poder)
	end
	if m ~= nil and typeof(m:GetAttribute("PoderReserva")) == "string" then
		pedirAyuda("DosPoderes")
	end
	local rebufo = if m ~= nil then m:GetAttribute("RebufoHasta") else nil
	if typeof(rebufo) == "number" and Reloj.ahora() < rebufo then
		pedirAyuda("Rebufo")
	end
end)

RunService.RenderStepped:Connect(function()
	local corriendo = jugador:GetAttribute("Corriendo") == true
	local fase = EstadoPartida:GetAttribute("Fase")
	local inicio = EstadoPartida:GetAttribute("InicioCarrera")
	local desdeLargada = if typeof(inicio) == "number" then Reloj.ahora() - inicio else 0

	if corriendo then
		corrioAlgunaVez = true
		if fase == Nombres.Fases.CuentaRegresiva then
			pedir("Manejar")
		elseif fase == Nombres.Fases.Carrera then
			if desdeLargada >= Estilo.EsperaGalope then
				pedir("Galope")
			end
			if desdeLargada >= Estilo.EsperaReaparecer then
				pedir("Reaparecer")
			end
		end
	elseif corrioAlgunaVez and not terminado then
		-- Terminó (o dejó) su primera carrera: no más consejos de la primera
		-- carrera (las ayudas de cada poder siguen).
		terminado = true
		for i = #cola, 1, -1 do
			if string.match(cola[i], "^Ayuda:") == nil then
				table.remove(cola, i)
			end
		end
		if actual ~= nil and string.match(actual, "^Ayuda:") == nil then
			actual = nil
		end
	end

	-- Mostrar el consejo actual o pasar al siguiente de la fila.
	local ahora = os.clock()
	if actual ~= nil and ahora >= actualHasta then
		actual = nil
	end
	if actual == nil and #cola > 0 then
		local siguiente = table.remove(cola, 1) :: string
		actual = siguiente
		actualHasta = ahora + (if string.match(siguiente, "^Ayuda:") then ConfiguracionAyudas.Duracion else Estilo.Duracion)
	end
	local nombre = actual
	cartel.Visible = nombre ~= nil
	cartel.Position = if enMiDuelo then posicionEnDuelo else posicionNormal
	if nombre ~= nil then
		-- Se vuelve a elegir el texto en cada cuadro: si el jugador agarra el
		-- mando a mitad del consejo, el texto cambia solo.
		cartel.Text = textoDe(nombre, Dispositivo.actual())
	end
end)
