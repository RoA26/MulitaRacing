--!strict
-- EfectosSuperTurbo
-- Lo que se ve en TU pantalla durante el súper turbo:
--   - la pantalla se tiñe de un color que va cambiando de tono DESPACIO
--     (sin destellos: nunca cambia el brillo, y una vuelta de colores tarda
--     varios segundos);
--   - el aviso "¡SÚPER TURBO!".
-- (El campo de visión más abierto lo pone CamaraMulita; la estela arcoíris, el
-- servidor.)
-- Con efectos reducidos no hay tinte ni campo de visión extra: queda el aviso.
-- Un botón arriba a la derecha cambia entre efectos completos y reducidos.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local ElementosInterfaz = require(script.Parent.ElementosInterfaz)
local MiMulita = require(script.Parent.MiMulita)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionInterfaz.SuperTurbo

local mulita: BasePart? = nil
MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
end)

-- ColorCorrectionEffect: un filtro sobre toda la imagen. Creado por este
-- script, solo existe en esta computadora (los demás no lo ven).
local filtro = Instance.new("ColorCorrectionEffect")
filtro.Name = "SuperTurbo"
filtro.TintColor = Color3.new(1, 1, 1) -- blanco = sin tinte
filtro.Parent = Lighting

-- ── Pantalla ─────────────────────────────────────────────────────────────────
local pantalla = Instance.new("ScreenGui")
-- En pantallas bajas (celular) se achica entera: ver EscalaInterfaz.
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "EfectosSuperTurbo"
pantalla.ResetOnSpawn = false
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.Poder
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local aviso = ElementosInterfaz.crearTexto("Aviso", "", Estilo.TamanoTextoAviso, pantalla)
aviso.AnchorPoint = Vector2.new(0.5, 0.5)
aviso.Position = UDim2.fromScale(0.5, Estilo.AlturaAviso)
aviso.Size = UDim2.fromOffset(Estilo.AnchoAviso, Estilo.TamanoTextoAviso + 10)
aviso.TextColor3 = Estilo.ColorAviso

local boton = Instance.new("TextButton")
boton.Name = "ReducirEfectos"
boton.AnchorPoint = Vector2.new(1, 0)
boton.Position = UDim2.new(1, -Estilo.MargenBoton, 0, Estilo.MargenBoton)
boton.Size = UDim2.fromOffset(Estilo.AnchoBoton, Estilo.AltoBoton)
boton.BackgroundColor3 = Estilo.ColorBoton
boton.BackgroundTransparency = Estilo.TransparenciaBoton
boton.Font = Enum.Font.GothamBold
boton.TextSize = Estilo.TamanoTextoBoton
boton.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
boton.Parent = pantalla
local esquinas = Instance.new("UICorner")
esquinas.Parent = boton

local function actualizarBoton(reducidos: boolean)
	boton.Text = if reducidos then "Efectos: reducidos" else "Efectos: completos"
end
actualizarBoton(PreferenciasEfectos.reducidos())
PreferenciasEfectos.alCambiar(actualizarBoton)
-- Activated sirve con mouse, toque y mando.
boton.Activated:Connect(PreferenciasEfectos.alternar)

-- ── Cada cuadro ──────────────────────────────────────────────────────────────
-- intensidad: 0 = sin tinte, 1 = tinte completo. Sube y baja de a poco
-- (TiempoTransicion), nunca de golpe.
local intensidad = 0

local function actualizar(dt: number)
	local m = mulita
	local hasta = if m ~= nil then m:GetAttribute("SuperTurboHasta") else nil
	local ahora = Reloj.ahora()
	local activo = typeof(hasta) == "number" and ahora < hasta

	aviso.Text = if activo then "¡SÚPER TURBO!" else ""

	local objetivo = if activo and not PreferenciasEfectos.reducidos() then 1 else 0
	local paso = dt / Estilo.TiempoTransicion
	if intensidad < objetivo then
		intensidad = math.min(intensidad + paso, objetivo)
	else
		intensidad = math.max(intensidad - paso, objetivo)
	end

	if intensidad <= 0 then
		filtro.TintColor = Color3.new(1, 1, 1)
		return
	end
	-- Tono que da una vuelta cada PeriodoColor segundos; el brillo queda en 1.
	-- (Es la misma cuenta que ReglasSuperTurbo.tono, que está probada; aquí se
	-- repite porque el cliente no puede usar módulos del servidor.)
	local tono = (ahora / Estilo.PeriodoColor) % 1
	local color = Color3.fromHSV(tono, 1, 1)
	filtro.TintColor = Color3.new(1, 1, 1):Lerp(color, Estilo.Saturacion * intensidad)
end
RunService.RenderStepped:Connect(actualizar)
