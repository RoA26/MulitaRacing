--!strict
-- PracticaCliente
-- La práctica corta de la primera vez, en el corral del lobby. Enseña
-- haciéndolo, paso a paso:
--   1. Manejar: pasar por 3 arcos.
--   2. Un galope perfecto (y que cada galope carga el pique).
--   3. Una caja de poder, y usar el poder.
--   4. GO BEYOND: el duelo de flechas de mitad de carrera.
--   5. Una lata de MaxSpeed (tres pruebas de tiempo).
-- Empieza sola la primera vez (si tus datos dicen que nunca la viste), se
-- puede saltar con el botón del panel y repetir desde Opciones. El servidor
-- (ServicioPractica) da la caja, el duelo y el MaxSpeed, y anota que ya
-- la hiciste; no da ningún premio.
-- Los textos dicen el botón según con qué juegas (Dispositivo).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionAyudas = require(ReplicatedStorage.Compartido.ConfiguracionAyudas)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionPractica = require(ReplicatedStorage.Compartido.ConfiguracionPractica)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Dispositivo = require(script.Parent.Dispositivo)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local MiLugar = require(script.Parent.MiLugar)
local MiMulita = require(script.Parent.MiMulita)
local PedidoPractica = require(script.Parent.PedidoPractica)
local PreferenciasManejo = require(script.Parent.PreferenciasManejo)

local C = ConfiguracionPractica
local jugador = Players.LocalPlayer
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local Practica = Remotos:WaitForChild("Practica") :: RemoteEvent
local AccionSala = Remotos:WaitForChild("AccionSala") :: RemoteEvent
local ResultadoGalope = Remotos:WaitForChild("ResultadoGalope") :: RemoteEvent
local AvisoDuelo = Remotos:WaitForChild("AvisoDuelo") :: RemoteEvent
local AvisoTriple = Remotos:WaitForChild("AvisoTriple") :: RemoteEvent

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- ── Panel ────────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
pantalla.Name = "Practica"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Carrera
EscalaInterfaz.aplicar(pantalla)
pantalla.Parent = jugador:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, C.Arriba)
panel.Size = UDim2.fromOffset(C.Ancho, C.Alto)
panel.BackgroundColor3 = C.ColorFondo
panel.BackgroundTransparency = C.TransparenciaFondo
panel.Visible = false
panel.Parent = pantalla
Instance.new("UICorner").Parent = panel

local titulo = ElementosInterfaz.crearTexto("Titulo", "", C.TamanoTitulo, panel)
titulo.Position = UDim2.fromOffset(12, 4)
titulo.Size = UDim2.new(1, -130, 0, 20)
titulo.TextXAlignment = Enum.TextXAlignment.Left
titulo.TextColor3 = C.ColorTitulo

local texto = ElementosInterfaz.crearTexto("Texto", "", C.TamanoTexto, panel)
texto.Position = UDim2.fromOffset(12, 26)
texto.Size = UDim2.new(1, -24, 1, -30)
texto.TextXAlignment = Enum.TextXAlignment.Left
texto.TextWrapped = true
texto.TextColor3 = C.ColorTexto

local saltar = Instance.new("TextButton")
saltar.Name = "Saltar"
saltar.AnchorPoint = Vector2.new(1, 0)
saltar.Position = UDim2.new(1, -8, 0, 4)
saltar.Size = UDim2.fromOffset(110, 22)
saltar.Text = "Saltar práctica"
saltar.TextSize = 14
saltar.Font = Enum.Font.GothamBold
saltar.TextColor3 = Color3.new(1, 1, 1)
saltar.BackgroundColor3 = Color3.fromRGB(90, 90, 90)
saltar.Parent = panel
Instance.new("UICorner").Parent = saltar

-- ── Arcos del primer paso (solo en tu pantalla) ──────────────────────────────
local carpetaArcos: Folder? = nil
local arcos: { { centro: Vector3, piezas: { BasePart } } } = {}

local function borrarArcos()
	if carpetaArcos ~= nil then
		carpetaArcos:Destroy()
		carpetaArcos = nil
	end
	table.clear(arcos)
end

local function crearArcos(altura: number)
	borrarArcos()
	local carpetaServidor = Workspace:FindFirstChild("Practica")
	local centro = if carpetaServidor ~= nil then carpetaServidor:GetAttribute("CentroCorral") else nil
	if typeof(centro) ~= "Vector3" then
		return
	end
	local carpeta = Instance.new("Folder")
	carpeta.Name = "ArcosPractica"
	carpeta.Parent = Workspace
	carpetaArcos = carpeta
	for _, desplazamiento in C.Arcos do
		local base = Vector3.new(centro.X + desplazamiento.X, altura, centro.Z + desplazamiento.Z)
		local piezas: { BasePart } = {}
		-- Dos postes y un travesaño, mirando hacia el centro del corral.
		local mira = CFrame.lookAt(base, Vector3.new(centro.X, altura, centro.Z))
		local partes: { { donde: CFrame, tamano: Vector3 } } = {
			{ donde = CFrame.new(-C.AnchoArco / 2, C.AltoArco / 2, 0), tamano = Vector3.new(1, C.AltoArco, 1) },
			{ donde = CFrame.new(C.AnchoArco / 2, C.AltoArco / 2, 0), tamano = Vector3.new(1, C.AltoArco, 1) },
			{ donde = CFrame.new(0, C.AltoArco, 0), tamano = Vector3.new(C.AnchoArco + 1, 1, 1) },
		}
		for _, datos in partes do
			local pieza = Instance.new("Part")
			pieza.Anchored = true
			pieza.CanCollide = false
			pieza.CanQuery = false
			pieza.CanTouch = false
			pieza.Material = Enum.Material.Neon
			pieza.Color = C.ColorArco
			pieza.Size = datos.tamano
			pieza.CFrame = mira * datos.donde
			pieza.Parent = carpeta
			table.insert(piezas, pieza)
		end
		table.insert(arcos, { centro = base, piezas = piezas })
	end
end

local function pintarArcos(siguiente: number)
	for i, arco in arcos do
		for _, pieza in arco.piezas do
			pieza.Transparency = if i == siguiente then 0 elseif i > siguiente then C.TransparenciaArcoSiguiente else 1
		end
	end
end

-- ── Pasos ────────────────────────────────────────────────────────────────────
type Paso = "Manejar" | "Galope" | "Caja" | "UsarPoder" | "Duelo" | "Triple" | "Final"

local ORDEN: { Paso } = { "Manejar", "Galope", "Caja", "Duelo", "Triple", "Final" }

-- Los textos de cada paso según con qué se juega. {b}: botón del poder;
-- {f}: cómo se responden las flechas.
local TEXTOS: { [Paso]: { teclado: string, mando: string, tactil: string } } = {
	Manejar = {
		teclado = "W acelera, S frena, A y D giran. Pasa por los 3 arcos",
		mando = "Gatillo derecho acelera, palanca gira. Pasa por los 3 arcos",
		tactil = "Acelera sola: gira con ◀ ▶ y pasa por los 3 arcos",
	},
	Galope = {
		teclado = "Espacio, y otra vez justo cuando el anillo toque el círculo. Cada galope carga el pique",
		mando = "Botón A, y otra vez justo cuando el anillo toque el círculo. Cada galope carga el pique",
		tactil = "Toca GALOPE, y otra vez cuando el anillo toque el círculo. Cada galope carga el pique",
	},
	Caja = {
		teclado = "Pasa por la caja amarilla: te da un poder",
		mando = "Pasa por la caja amarilla: te da un poder",
		tactil = "Pasa por la caja amarilla: te da un poder",
	},
	UsarPoder = {
		teclado = "¡Un poder! Úsalo con {b}",
		mando = "¡Un poder! Úsalo con {b}",
		tactil = "¡Un poder! Úsalo con {b}",
	},
	Duelo = {
		teclado = "GO BEYOND, a mitad de carrera: {f} hacia donde apunta cada flecha",
		mando = "GO BEYOND, a mitad de carrera: {f} hacia donde apunta cada flecha",
		tactil = "GO BEYOND, a mitad de carrera: {f} hacia donde apunta cada flecha",
	},
	Triple = {
		teclado = "MaxSpeed: {b} cuando la aguja pase por lo dorado, 3 veces",
		mando = "MaxSpeed: {b} cuando la aguja pase por lo dorado, 3 veces",
		tactil = "MaxSpeed: {b} cuando la aguja pase por lo dorado, 3 veces",
	},
	Final = {
		teclado = "¡Listo! Ya sabes jugar. La próxima carrera es de verdad",
		mando = "¡Listo! Ya sabes jugar. La próxima carrera es de verdad",
		tactil = "¡Listo! Ya sabes jugar. La próxima carrera es de verdad",
	},
}
local NUMERO: { [Paso]: number } = { Manejar = 1, Galope = 2, Caja = 3, UsarPoder = 3, Duelo = 4, Triple = 5, Final = 5 }

local activa = false
local paso: Paso = "Manejar"
local arcoSiguiente = 1
-- Un aviso corto encima del texto del paso ("¡Bien!", "Casi…").
local aviso: string? = nil
local avisoHasta = 0
local avisoBien = false
-- Hasta cuándo se espera antes de pasar al paso siguiente.
local siguienteEn: number? = nil

local function avisar(que: string, bien: boolean, segundos: number)
	aviso = que
	avisoBien = bien
	avisoHasta = os.clock() + segundos
end

local function terminar()
	if not activa then
		return
	end
	activa = false
	panel.Visible = false
	borrarArcos()
	Practica:FireServer("Terminar")
end

local function irA(nuevo: Paso)
	paso = nuevo
	siguienteEn = nil
	if nuevo == "Manejar" then
		arcoSiguiente = 1
		local m = mulita
		crearArcos(if m ~= nil then m.Position.Y - 1.5 else 0)
		pintarArcos(arcoSiguiente)
	else
		borrarArcos()
	end
	if nuevo == "Galope" then
		Practica:FireServer("Galope")
	elseif nuevo == "Caja" then
		Practica:FireServer("Caja")
	elseif nuevo == "Duelo" then
		Practica:FireServer("Duelo")
	elseif nuevo == "Triple" then
		Practica:FireServer("Triple")
	elseif nuevo == "Final" then
		siguienteEn = os.clock() + C.DuracionFinal
	end
end

-- Paso cumplido: "¡Bien!" y, tras una pausa, el siguiente.
local function cumplido()
	avisar("¡Bien!", true, C.PausaEntrePasos)
	siguienteEn = os.clock() + C.PausaEntrePasos
end

local function avanzar()
	local actual = if paso == "UsarPoder" then "Caja" else paso
	local indice = table.find(ORDEN, actual) or #ORDEN
	if indice >= #ORDEN then
		terminar()
	else
		irA(ORDEN[indice + 1])
	end
end

local function empezar()
	if activa or not MiLugar.enLobby() then
		return
	end
	activa = true
	panel.Visible = true
	aviso = nil
	Practica:FireServer("Empezar")
	irA("Manejar")
end

saltar.Activated:Connect(terminar)

PedidoPractica.alPedir(function()
	if MiLugar.corriendo() then
		return
	end
	-- Pedida desde el menú (OPCIONES): primero se va al corral (el menú se
	-- cierra solo al llegar) y ahí empieza.
	if not MiLugar.enLobby() then
		AccionSala:FireServer("Lugar", "Lobby")
		local hasta = os.clock() + C.EsperaLugar
		while not MiLugar.enLobby() and os.clock() < hasta do
			task.wait()
		end
		if not MiLugar.enLobby() then
			return
		end
	end
	if activa then
		-- Ya estaba: vuelve a empezar desde el primer paso.
		irA("Manejar")
	else
		empezar()
	end
end)

-- ── Lo que avisa el servidor ─────────────────────────────────────────────────
ResultadoGalope.OnClientEvent:Connect(function(resultado: string)
	if not activa or paso ~= "Galope" or siguienteEn ~= nil then
		return
	end
	if resultado == Nombres.Galope.Perfecto then
		cumplido()
	elseif resultado == Nombres.Galope.Rechazado then
		-- Sin estamina: se vuelve a llenar para probar otra vez.
		Practica:FireServer("Galope")
	else
		avisar("Casi: la segunda vez, justo cuando el anillo toca el círculo", false, 3)
		Practica:FireServer("Galope")
	end
end)

Practica.OnClientEvent:Connect(function(que: any)
	if activa and que == "PoderUsado" and paso == "UsarPoder" then
		cumplido()
	end
end)

AvisoDuelo.OnClientEvent:Connect(function(que: any)
	if activa and paso == "Duelo" and que == "Resultado" and siguienteEn == nil then
		cumplido()
	end
end)

AvisoTriple.OnClientEvent:Connect(function(que: any)
	if activa and paso == "Triple" and que == "Fin" and siguienteEn == nil then
		cumplido()
	end
end)

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
local esperaDesde: number? = nil

RunService.Heartbeat:Connect(function()
	-- La primera vez: empieza sola cuando eliges IR A LA PISTA (llegas al
	-- corral), si nunca la viste y no estás corriendo. En el menú, nunca.
	if not activa then
		local ayudas = jugador:GetAttribute("Ayudas")
		local nunca = typeof(ayudas) == "string" and table.find(string.split(ayudas, ","), ConfiguracionAyudas.Practica) == nil
		if not MiLugar.enLobby() then
			esperaDesde = nil
		elseif nunca and mulita ~= nil and not (jugador:GetAttribute("Practicada") == true) then
			esperaDesde = esperaDesde or os.clock()
			if os.clock() - (esperaDesde :: number) >= C.EsperaInicial then
				-- Una sola vez por visita, aunque el servidor tarde en guardar.
				jugador:SetAttribute("Practicada", true)
				empezar()
			end
		end
		return
	end
	-- Si te toca correr, la práctica se corta (no debería: no cuentas para la
	-- sala mientras practicas). Si vuelves al menú, también: termina en el
	-- corral o no termina (se puede repetir desde OPCIONES).
	if jugador:GetAttribute("Corriendo") == true or not MiLugar.enLobby() then
		terminar()
		return
	end

	local m = mulita
	if paso == "Manejar" and siguienteEn == nil and m ~= nil then
		local arco = arcos[arcoSiguiente]
		if arco ~= nil then
			local d = m.Position - arco.centro
			if Vector2.new(d.X, d.Z).Magnitude <= C.RadioArco then
				arcoSiguiente += 1
				pintarArcos(arcoSiguiente)
				if arcoSiguiente > #arcos then
					cumplido()
				end
			end
		elseif #arcos == 0 then
			-- Sin el centro del corral no hay arcos: se salta el paso.
			cumplido()
		end
	elseif paso == "Caja" and siguienteEn == nil and m ~= nil and typeof(m:GetAttribute("Poder")) == "string" then
		paso = "UsarPoder"
	end

	if siguienteEn ~= nil and os.clock() >= (siguienteEn :: number) then
		avanzar()
		if not activa then
			return
		end
	end

	-- El panel.
	local tipo = Dispositivo.actual()
	local base = TEXTOS[paso][tipo]
	base = string.gsub(base, "{b}", ConfiguracionAyudas.BotonPoder[tipo])
	base = string.gsub(base, "{f}", PreferenciasManejo.textoRespuesta(tipo))
	if paso == "Manejar" and #arcos > 0 then
		base ..= string.format(" (%d/%d)", math.min(arcoSiguiente - 1, #arcos), #arcos)
	end
	titulo.Text = string.format("PRÁCTICA · %d de 5", NUMERO[paso])
	if aviso ~= nil and os.clock() < avisoHasta then
		texto.Text = aviso :: string
		texto.TextColor3 = if avisoBien then C.ColorBien else C.ColorTexto
	else
		aviso = nil
		texto.Text = base
		texto.TextColor3 = C.ColorTexto
	end
end)
