--!strict
-- PreferenciasEfectos
-- ¿Este jugador quiere efectos reducidos? La usan los efectos del súper turbo y
-- la cámara.
-- Empieza siguiendo la opción "movimiento reducido" de Roblox
-- (GuiService.ReducedMotionEnabled), y el jugador la puede cambiar con un botón
-- (ver EfectosSuperTurbo). Si cambia la opción de Roblox, se vuelve a seguir.

local GuiService = game:GetService("GuiService")

local PreferenciasEfectos = {}

local reducir = GuiService.ReducedMotionEnabled
local avisos: { (boolean) -> () } = {}

local function avisar()
	for _, funcion in avisos do
		funcion(reducir)
	end
end

function PreferenciasEfectos.reducidos(): boolean
	return reducir
end

function PreferenciasEfectos.alternar()
	reducir = not reducir
	avisar()
end

-- Llama a "funcion" cada vez que cambia la preferencia.
function PreferenciasEfectos.alCambiar(funcion: (boolean) -> ())
	table.insert(avisos, funcion)
end

GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	reducir = GuiService.ReducedMotionEnabled
	avisar()
end)

return PreferenciasEfectos
