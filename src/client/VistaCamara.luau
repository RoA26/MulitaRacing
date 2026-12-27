--!strict
-- VistaCamara
-- ¿Vale la pena animar algo que está en tal lugar? Solo si está cerca de la
-- cámara y dentro de lo que se ve (con un margen por los costados). Lo usan
-- la animación de las mulitas y el vaivén de las carretas: animar lo que no
-- se ve es trabajo perdido.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionGraficos = require(ReplicatedStorage.Compartido.ConfiguracionGraficos)

local VistaCamara = {}

function VistaCamara.seVe(posicion: Vector3, distancia: number): boolean
	local camara = Workspace.CurrentCamera
	if camara == nil then
		return true
	end
	local hacia = posicion - camara.CFrame.Position
	local largo = hacia.Magnitude
	if largo > distancia then
		return false
	end
	-- Muy cerca siempre (podría estar al lado, fuera del cuadro, y entrar ya).
	if largo < 15 then
		return true
	end
	-- Ángulo entre lo que mira la cámara y el objeto. La pantalla es más ancha
	-- que alta: se usa el campo de visión horizontal, más el margen.
	local vertical = math.rad(camara.FieldOfView)
	local proporcion = camara.ViewportSize.X / math.max(camara.ViewportSize.Y, 1)
	local horizontal = 2 * math.atan(math.tan(vertical / 2) * proporcion)
	local limite = horizontal / 2 + math.rad(ConfiguracionGraficos.MargenPantalla)
	return camara.CFrame.LookVector:Dot(hacia / largo) >= math.cos(math.min(limite, math.pi))
end

return VistaCamara
