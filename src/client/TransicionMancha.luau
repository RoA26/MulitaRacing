--!strict
-- TransicionMancha
-- La transición entre pantallas: una mancha negra de borde quebrado cruza la
-- pantalla, la cubre, y sigue hasta descubrirla (unos 0,7 s en total). En
-- el medio, con todo tapado, se cambia lo que haya que cambiar.
--
-- La mancha son varios marcos negros girados que se salen de la pantalla:
-- uno grande y "dientes" en sus bordes, cada uno con otro giro, para que el
-- borde no sea una línea recta. Nada de imágenes ni CanvasGroup (que gasta
-- memoria de textura y puede salir en blanco).
--
-- Uso: TransicionMancha.cruzar(function() ... cambiar de pantalla ... end)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local EstiloRecortes = require(script.Parent.EstiloRecortes)

local T = ConfiguracionRecortes.Transicion
local Colores = EstiloRecortes.Colores

local TransicionMancha = {}

-- Se arma una sola vez, la primera vez que se usa.
local pantalla: ScreenGui? = nil
local mancha: Frame? = nil
local cruzando = false

local function armar(): Frame
	if mancha ~= nil then
		return mancha
	end
	local p = Instance.new("ScreenGui")
	-- Cada hijo encima de su padre: los recortes (sombra, cara, texto) cuentan con eso.
	p.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	p.Name = "TransicionMancha"
	p.ResetOnSpawn = false
	p.IgnoreGuiInset = true
	p.DisplayOrder = ConfiguracionInterfaz.Capas.Transicion
	p.Enabled = false
	p.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	pantalla = p
	-- El cuerpo: más ancho que la pantalla, así sus bordes girados nunca
	-- dejan ver una esquina.
	local cuerpo = Instance.new("Frame")
	cuerpo.Name = "Mancha"
	cuerpo.AnchorPoint = Vector2.new(0.5, 0.5)
	cuerpo.Size = UDim2.fromScale(1.5, 1.8)
	cuerpo.Rotation = 6
	cuerpo.BackgroundColor3 = Colores.Negro
	cuerpo.BorderSizePixel = 0
	cuerpo.Parent = p
	-- Dientes en los dos bordes: marcos girados que asoman.
	local azar = Random.new(7)
	for lado = -1, 1, 2 do
		for i = 1, 5 do
			local d = Instance.new("Frame")
			d.Name = "Diente"
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Position = UDim2.fromScale(0.5 + lado * (0.5 + azar:NextNumber() * 0.03), (i - 0.5) / 5)
			d.Size = UDim2.fromScale(0.08 + azar:NextNumber() * 0.06, 0.12 + azar:NextNumber() * 0.1)
			d.Rotation = azar:NextNumber() * 70 - 35
			d.BackgroundColor3 = Colores.Negro
			d.BorderSizePixel = 0
			d.Parent = cuerpo
		end
	end
	mancha = cuerpo
	return cuerpo
end

-- ¿Hay una transición en curso? (para no empezar otra encima).
function TransicionMancha.cruzando(): boolean
	return cruzando
end

-- Cruza la mancha: cubre, llama a "alCubrir" con todo tapado y descubre.
-- "haciaIzquierda" la hace cruzar al revés (por ejemplo, al volver).
-- Corre el cambio de pantalla sin que un error deje la mancha tapando todo:
-- si falla, se avisa en la consola y la mancha igual se va.
local function cambiarSeguro(alCubrir: () -> ())
	local bien, problema = pcall(function()
		alCubrir()
	end)
	if not bien then
		warn("TransicionMancha: falló el cambio de pantalla: " .. tostring(problema))
	end
end

function TransicionMancha.cruzar(alCubrir: () -> (), haciaIzquierda: boolean?)
	if cruzando then
		cambiarSeguro(alCubrir)
		return
	end
	cruzando = true
	local m = armar()
	local p = pantalla :: ScreenGui
	p.Enabled = true
	if EstiloRecortes.reducidos() then
		-- Sin movimiento: la pantalla se pone negra un instante y vuelve.
		m.Position = UDim2.fromScale(0.5, 0.5)
		cambiarSeguro(alCubrir)
		task.delay(T.Reducida, function()
			p.Enabled = false
			cruzando = false
		end)
		return
	end
	local signo = if haciaIzquierda then -1 else 1
	m.Position = UDim2.fromScale(0.5 - signo * 1.6, 0.5)
	local cubrir = TweenService:Create(m, TweenInfo.new(T.Cubrir, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) })
	cubrir.Completed:Once(function()
		cambiarSeguro(alCubrir)
		task.wait(T.Quieta)
		local descubrir = TweenService:Create(m, TweenInfo.new(T.Descubrir, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5 + signo * 1.6, 0.5) })
		descubrir.Completed:Once(function()
			p.Enabled = false
			cruzando = false
		end)
		descubrir:Play()
	end)
	cubrir:Play()
end

return TransicionMancha
