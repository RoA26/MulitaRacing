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
local ServicioRompibles = require(Servidor.ServicioRompibles)
local ControlAtajoFinal = require(Servidor.ControlAtajoFinal)
local ControlDuelo = require(Servidor.ControlDuelo)
local ControlMeteorito = require(Servidor.ControlMeteorito)
local ControlRebufo = require(Servidor.ControlRebufo)
local ControlTripleAcierto = require(Servidor.ControlTripleAcierto)
local ServicioTiempos = require(Servidor.ServicioTiempos)
local EleccionMulitas = require(Servidor.EleccionMulitas)
local ConductorMulita = require(Servidor.ConductorMulita)
local ServicioDatos = require(Servidor.ServicioDatos)
local ValidarVelocidad = require(Servidor.ValidarVelocidad)
local RegistroVelocidad = require(Servidor.RegistroVelocidad)
local Partida = require(Servidor.Partida)
local ServicioCopa = require(Servidor.ServicioCopa)
local ServicioPractica = require(Servidor.ServicioPractica)
local Pilotos = require(Servidor.Pilotos)

-- 1. Las pistas y el lobby primero: todo lo demás necesita saber dónde están
-- las cosas.
local mundo = ConstruirPista.construir()

-- 2. La partida, antes que las mulitas: ella decide dónde aparece cada una.
Partida.iniciar(mundo)

-- 3. El resto de los sistemas.
ServicioMulitas.definirAlturaCaida(mundo.alturaCaida)
ServicioMulitas.iniciar()
EleccionMulitas.iniciar()
-- Después de EleccionMulitas: así la mulita ya tiene carreta cuando se sienta el conductor.
ConductorMulita.iniciar()
ServicioDatos.iniciar()
ControlGalope.iniciar()
Autorizaciones.iniciar()
ValidarVelocidad.iniciar()
RegistroVelocidad.iniciar()
ControladorIA.iniciar()
ControlPoderes.iniciar(mundo)
ServicioRompibles.iniciar(mundo)
ControlAtajoFinal.iniciar(mundo)
ControlDuelo.iniciar()
ControlMeteorito.iniciar()
ControlRebufo.iniciar()
ControlTripleAcierto.iniciar()
ServicioTiempos.iniciar()
ServicioCopa.iniciar()
ServicioPractica.iniciar(mundo)

-- Los remotos que van solo del servidor al cliente: lo que manden los clientes
-- por ahí se descarta.
local LimiteMensajes = require(Servidor.LimiteMensajes)
local Remotos = game:GetService("ReplicatedStorage"):WaitForChild("Remotos")
for _, nombre in { "ResultadoGalope", "ResultadosCarrera", "ResultadosCopa", "ResultadoTienda", "AvisoEfecto", "AvisoDuelo", "AvisoProgreso", "AvisoTriple" } do
	LimiteMensajes.ignorar(Remotos:WaitForChild(nombre) :: RemoteEvent)
end

-- 4. Al final, los pilotos: recién ahora se avisa de los jugadores que ya
-- estaban, cuando todos los sistemas de arriba ya están escuchando.
Pilotos.iniciar()
