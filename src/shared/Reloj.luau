--!strict
-- Reloj
-- La hora del reloj compartido entre servidor y clientes.
-- Usamos GetServerTimeNow (y no os.clock, que es propio de cada computadora)
-- porque así, cuando el servidor dice "el turbo dura hasta las 1234,5", todos
-- los clientes lo entienden igual.

local Workspace = game:GetService("Workspace")

local Reloj = {}

function Reloj.ahora(): number
	return Workspace:GetServerTimeNow()
end

return Reloj
