--!strict
-- Tutorial
-- Consejos cortos durante la PRIMERA carrera de cada visita, uno a la vez:
--   1. En la cuenta regresiva: cómo manejar.
--   2. Unos segundos después del "¡YA!": cómo se hace el galope.
--   3. Después del primer galope: la estamina y qué es un perfecto.
--   4. La primera vez que agarras un poder: cómo usarlo (el pique tiene su
--      propio consejo: hay que usarlo cerca de rivales).
--   5. Más adelante: cómo reaparecer si te atascas.
--   6. Después de tu primer duelo de flechas: cómo se gana.
-- Cada consejo se muestra una sola vez, y al terminar esa carrera no aparecen
-- más. Los textos dependen de con qué se está jugando (teclado, mando o
-- pantalla táctil), mirando lo último que se usó.
-- Solo muestra texto: no cambia nada del juego.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ControlesTactiles = require(script.Parent.ControlesTactiles)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local MiMulita = require(script.Parent.MiMulita)

local Estilo = ConfiguracionInterfaz.Tutorial
local jugador = Players.LocalPlayer
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local ResultadoGalope = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ResultadoGalope") :: RemoteEvent
local AvisoDuelo = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoDuelo") :: RemoteEvent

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
cartel.Position = UDim2.new(0.5, 0, 0, Estilo.Arriba)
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
type Dispositivo = "teclado" | "mando" | "tactil"

local function dispositivo(): Dispositivo
	local ultimo = UserInputService:GetLastInputType()
	if ultimo == Enum.UserInputType.Touch or ControlesTactiles.activos() then
		return "tactil"
	end
	-- Gamepad1, Gamepad2…: cualquier mando.
	if string.find(ultimo.Name, "Gamepad") ~= nil then
		return "mando"
	end
	return "teclado"
end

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
	Poder = {
		teclado = "¡Agarraste un poder! Aprieta E para usarlo",
		mando = "¡Agarraste un poder! Aprieta X para usarlo",
		tactil = "¡Agarraste un poder! Toca PODER para usarlo",
	},
	Pique = {
		teclado = "¡Pique! Aprieta E cerca de rivales: los retas a un duelo de flechas",
		mando = "¡Pique! Aprieta X cerca de rivales: los retas a un duelo de flechas",
		tactil = "¡Pique! Toca PODER cerca de rivales: los retas a un duelo de flechas",
	},
	Duelo = {
		teclado = "Duelo: fallar no corta, sigue la próxima flecha. Gana quien acierta más",
		mando = "Duelo: fallar no corta, sigue la próxima flecha. Gana quien acierta más",
		tactil = "Duelo: fallar no corta, sigue la próxima flecha. Gana quien acierta más",
	},
	Reaparecer = {
		teclado = "¿Atascado? R te devuelve al último checkpoint",
		mando = "¿Atascado? Y te devuelve al último checkpoint",
		tactil = "¿Atascado? VOLVER te devuelve al último checkpoint",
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

-- Pone un consejo en la fila (si nunca se mostró).
local function pedir(nombre: string)
	if terminado or mostrados[nombre] then
		return
	end
	mostrados[nombre] = true
	table.insert(cola, nombre)
end

ResultadoGalope.OnClientEvent:Connect(function(resultado: string)
	-- Después del primer galope de verdad (no uno rechazado por falta de
	-- estamina), el consejo de la estamina.
	if resultado ~= Nombres.Galope.Rechazado and jugador:GetAttribute("Corriendo") == true then
		pedir("Estamina")
	end
end)

-- Después del primer duelo en que estuviste, cómo se gana.
AvisoDuelo.OnClientEvent:Connect(function(que: any, datos: any)
	if que ~= "Resultado" or typeof(datos) ~= "table" or typeof(datos.Tabla) ~= "table" then
		return
	end
	for _, fila in datos.Tabla do
		if typeof(fila) == "table" and fila.Nombre == jugador.DisplayName then
			pedir("Duelo")
		end
	end
end)

RunService.RenderStepped:Connect(function()
	if terminado then
		return
	end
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
			local m = mulita
			local poder = if m ~= nil then m:GetAttribute("Poder") else nil
			if poder == "Pique" then
				pedir("Pique")
			elseif typeof(poder) == "string" then
				pedir("Poder")
			end
		end
	elseif corrioAlgunaVez then
		-- Terminó (o dejó) su primera carrera: fin del tutorial.
		terminado = true
		cartel.Visible = false
		return
	end

	-- Mostrar el consejo actual o pasar al siguiente de la fila.
	local ahora = os.clock()
	if actual ~= nil and ahora >= actualHasta then
		actual = nil
	end
	if actual == nil and #cola > 0 then
		actual = table.remove(cola, 1)
		actualHasta = ahora + Estilo.Duracion
	end
	local nombre = actual
	cartel.Visible = nombre ~= nil
	if nombre ~= nil then
		-- Se vuelve a elegir el texto en cada cuadro: si el jugador agarra el
		-- mando a mitad del consejo, el texto cambia solo.
		cartel.Text = TEXTOS[nombre][dispositivo()]
	end
end)
