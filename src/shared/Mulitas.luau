--!strict
-- Mulitas
-- Funciones chicas para encontrar la mulita de un jugador.
-- ¿Por qué un módulo? Porque varios scripts (servidor y clientes) necesitan
-- encontrar mulitas. Si cada uno armara el nombre a su manera y un día lo
-- cambiáramos en uno solo, los demás dejarían de encontrarla. Aquí la regla del
-- nombre vive en un único lugar.

local Workspace = game:GetService("Workspace")

local Mulitas = {}

-- Nombre de la carpeta del mundo donde viven todas las mulitas.
-- Tenerlas juntas facilita, por ejemplo, que el rayo que busca el suelo las ignore.
Mulitas.NombreCarpeta = "Mulitas"

-- Nombre de la mulita de un jugador.
-- Usamos su UserId (un número único que nunca cambia) y no su nombre visible,
-- porque dos jugadores podrían mostrar nombres parecidos.
function Mulitas.nombreDe(jugador: Player): string
	return "Mulita_" .. tostring(jugador.UserId)
end

-- Devuelve la mulita del jugador, o nil si ahora no tiene (por ejemplo, mientras
-- reaparece). El "?" en BasePart? significa "puede ser nil": así --!strict nos
-- obliga a comprobarlo antes de usarla.
function Mulitas.buscar(jugador: Player): BasePart?
	local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
	if carpeta == nil then
		return nil
	end

	local mulita = carpeta:FindFirstChild(Mulitas.nombreDe(jugador))
	-- IsA comprueba la clase del objeto. Así, si por error hubiera algo con ese
	-- nombre que no es una pieza, no lo confundimos con la mulita.
	if mulita ~= nil and mulita:IsA("BasePart") then
		return mulita
	end
	return nil
end

return Mulitas
