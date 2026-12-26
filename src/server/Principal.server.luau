--!strict
-- Principal
-- El único script del servidor que arranca solo. Todo lo demás son módulos que
-- este script pone en marcha, en orden.
-- ¿Por qué así? Con varios scripts sueltos, Roblox los arranca en cualquier
-- orden y no hay forma de decir "primero la pista, después las mulitas".
-- Aquí el orden se lee de arriba hacia abajo.

local Servidor = script.Parent

local ConstruirPista = require(Servidor.ConstruirPista)
local ServicioMulitas = require(Servidor.ServicioMulitas)
local Autorizaciones = require(Servidor.Autorizaciones)
local ControladorIA = require(Servidor.ControladorIA)
local ControlGalope = require(Servidor.ControlGalope)
local ControlPoderes = require(Servidor.ControlPoderes)
local ValidarVelocidad = require(Servidor.ValidarVelocidad)
local Partida = require(Servidor.Partida)
local Pilotos = require(Servidor.Pilotos)

-- 1. La pista primero: todo lo demás necesita saber dónde están las cosas.
local datosPista = ConstruirPista.construir()

-- 2. La partida, antes que las mulitas: ella decide dónde aparece cada una.
Partida.iniciar(datosPista)

-- 3. El resto de los sistemas.
ServicioMulitas.definirAlturaCaida(datosPista.alturaCaida)
ServicioMulitas.iniciar()
ControlGalope.iniciar()
Autorizaciones.iniciar()
ValidarVelocidad.iniciar()
ControladorIA.iniciar(datosPista)
ControlPoderes.iniciar(datosPista)

-- 4. Al final, los pilotos: recién ahora se avisa de los jugadores que ya
-- estaban, cuando todos los sistemas de arriba ya están escuchando.
Pilotos.iniciar()
