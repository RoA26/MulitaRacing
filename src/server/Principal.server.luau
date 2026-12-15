--!strict
-- Principal
-- El único script del servidor que arranca solo. Todo lo demás son módulos que
-- este script pone en marcha, en orden.
-- ¿Por qué así? Con varios scripts sueltos, Roblox los arranca en cualquier
-- orden y no hay forma de decir "primero las mulitas, después la carrera".
-- Aquí el orden se lee de arriba hacia abajo.

local Servidor = script.Parent

local ServicioMulitas = require(Servidor.ServicioMulitas)
local ControlGalope = require(Servidor.ControlGalope)
local ValidarVelocidad = require(Servidor.ValidarVelocidad)

ServicioMulitas.iniciar()
ControlGalope.iniciar()
ValidarVelocidad.iniciar()
