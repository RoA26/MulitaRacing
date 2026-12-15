--!strict
-- MiMulita
-- Avisa a los scripts del cliente cuándo aparece la mulita de ESTE jugador.
-- ¿Por qué un módulo? La mulita se crea en el servidor y tarda un poco en llegar;
-- además, se vuelve a crear cada vez que se cae del mapa. El manejo, la cámara y
-- la pantalla necesitan enterarse en todos esos casos, y así no repetimos la
-- misma lógica en tres scripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)

local MiMulita = {}

-- Llama a "funcion" con la mulita ahora (si ya existe) y cada vez que aparezca
-- una nueva. "(BasePart) -> ()" es el tipo de una función que recibe una pieza
-- y no devuelve nada.
function MiMulita.alAparecer(funcion: (BasePart) -> ())
	local nombre = Mulitas.nombreDe(Players.LocalPlayer)
	local carpeta = Workspace:WaitForChild(Mulitas.NombreCarpeta)

	-- Recordamos la última mulita avisada para no avisar dos veces la misma
	-- (puede pasar si llega justo entre que conectamos el evento y la buscamos).
	local ultimaAvisada: BasePart? = nil
	local function avisar(objeto: Instance)
		if objeto.Name == nombre and objeto:IsA("BasePart") and objeto ~= ultimaAvisada then
			ultimaAvisada = objeto
			funcion(objeto)
		end
	end

	-- ChildAdded avisa cuando algo nuevo entra en la carpeta: así nos enteramos de
	-- las mulitas que aparezcan más adelante.
	carpeta.ChildAdded:Connect(avisar)

	-- Y la que ya estaba antes de conectarnos.
	local existente = carpeta:FindFirstChild(nombre)
	if existente ~= nil then
		avisar(existente)
	end
end

return MiMulita
