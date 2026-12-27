--!strict
-- CalidadGrafica
-- La calidad gráfica de ESTE jugador (Opciones): Automática, Alta, Media o
-- Baja. Empieza en Automática.
--   - Aplica lo que es de toda la pantalla: las sombras del sol, los efectos
--     decorativos de Lighting (brillo, rayos de sol, desenfoque) y las
--     sombras del paisaje.
--   - Los carromulas leen el nivel con CalidadGrafica.nivel() (ver
--     DetalleCarromulas, VaivenCarreta e ImpactoCarrera).
-- Todo queda en esta computadora: no cambia nada del juego ni de los demás.
-- También mide los cuadros por segundo (para la automática y el contador).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionGraficos = require(ReplicatedStorage.Compartido.ConfiguracionGraficos)
local ReglasCalidad = require(ReplicatedStorage.Compartido.ReglasCalidad)

type Nivel = ConfiguracionGraficos.Nivel

local G = ConfiguracionGraficos

local CalidadGrafica = {}

-- "Automatica" o el nombre de un nivel.
local elegida = "Automatica"
local estadoAuto = ReglasCalidad.nuevo(table.find(G.Orden, G.Automatica.Inicial) or 1)
local avisos: { () -> () } = {}

-- Cuadros por segundo de los últimos instantes (promedio suave).
local fps = 60

function CalidadGrafica.nombre(): string
	if elegida == "Automatica" then
		return G.Orden[estadoAuto.indice]
	end
	return elegida
end

function CalidadGrafica.nivel(): Nivel
	return G.Niveles[CalidadGrafica.nombre()]
end

-- Lo que eligió el jugador ("Automatica", "Alta"…).
function CalidadGrafica.elegida(): string
	return elegida
end

function CalidadGrafica.fps(): number
	return fps
end

function CalidadGrafica.alCambiar(funcion: () -> ())
	table.insert(avisos, funcion)
end

-- ── Aplicar lo de toda la pantalla ──────────────────────────────────────────

-- Lo que había al empezar (para volver a ponerlo en Alta).
local sombrasOriginales = Lighting.GlobalShadows
-- Sombras originales de cada pieza del paisaje que apagamos.
local sombraOriginal: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function piezasPaisaje(): { BasePart }
	local lista: { BasePart } = {}
	local pistas = Workspace:FindFirstChild("Pistas")
	if pistas == nil then
		return lista
	end
	for _, pista in pistas:GetChildren() do
		for _, cosa in pista:GetChildren() do
			if cosa.Name == "Paisaje" then
				for _, p in cosa:GetDescendants() do
					if p:IsA("BasePart") then
						table.insert(lista, p)
					end
				end
			elseif cosa.Name == "Arbusto" and cosa:IsA("BasePart") then
				table.insert(lista, cosa)
			end
		end
	end
	return lista
end

local function aplicar()
	local n = CalidadGrafica.nivel()
	Lighting.GlobalShadows = sombrasOriginales and n.Sombras
	-- Efectos decorativos. Los que avisan algo del juego (el color del súper
	-- turbo, la cámara lenta del duelo) no se tocan.
	for _, efecto in Lighting:GetChildren() do
		if efecto:IsA("BloomEffect") then
			efecto.Enabled = n.Bloom
		elseif efecto:IsA("SunRaysEffect") then
			efecto.Enabled = n.SunRays
		elseif efecto:IsA("DepthOfFieldEffect") then
			efecto.Enabled = n.DepthOfField
		end
	end
	for _, p in piezasPaisaje() do
		if sombraOriginal[p] == nil then
			sombraOriginal[p] = p.CastShadow
		end
		p.CastShadow = sombraOriginal[p] and n.SombrasPaisaje
	end
	for _, funcion in avisos do
		task.spawn(funcion)
	end
end

-- Pasa a la opción siguiente: Automática → Alta → Media → Baja → Automática.
function CalidadGrafica.siguiente()
	if elegida == "Automatica" then
		elegida = G.Orden[1]
	else
		local i = table.find(G.Orden, elegida) or #G.Orden
		elegida = if i >= #G.Orden then "Automatica" else G.Orden[i + 1]
	end
	if elegida == "Automatica" then
		-- La automática arranca desde lo que estaba puesto.
		estadoAuto = ReglasCalidad.nuevo(table.find(G.Orden, CalidadGrafica.nombre()) or 1)
	end
	aplicar()
end

-- ── Medir y ajustar ─────────────────────────────────────────────────────────

RunService.RenderStepped:Connect(function(dt: number)
	if dt <= 0 then
		return
	end
	-- Promedio suave: un cuadro lento suelto casi no lo mueve.
	fps += (1 / dt - fps) * math.min(dt * 2, 1)
	if elegida == "Automatica" and ReglasCalidad.paso(estadoAuto, fps, dt, #G.Orden, G.Automatica) then
		aplicar()
	end
end)

-- Las pistas se arman en el servidor y llegan un poco después: se vuelve a
-- aplicar cuando aparecen piezas nuevas de paisaje.
task.defer(aplicar)
task.spawn(function()
	local pistas = Workspace:WaitForChild("Pistas", 60)
	if pistas == nil then
		return
	end
	local pendiente = false
	pistas.DescendantAdded:Connect(function(cosa: Instance)
		if pendiente or not cosa:IsA("BasePart") then
			return
		end
		pendiente = true
		task.delay(1, function()
			pendiente = false
			aplicar()
		end)
	end)
end)

return CalidadGrafica
