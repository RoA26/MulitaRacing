--!strict
-- MirarCarrera
-- "VER LA CARRERA": quien está en el corral mientras otros corren puede
-- mirar la carrera (la cámara sigue a la que va primera) y volver cuando
-- quiera. Antes la cámara se iba sola a la carrera apenas empezaba; ahora
-- solo si lo pides (botón de la sala, SalaEspera).
-- Lo leen CamaraMulita y TransparenciaCamara (a quién sigue la cámara),
-- InterfazCarrera (el aviso de arriba) y PantallaFinal (los resultados se
-- muestran a quien corrió o miró la carrera).
-- Se apaga solo cuando la carrera termina y vuelve el lobby, cuando te toca
-- correr o cuando vas al menú.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nombres = require(ReplicatedStorage.Compartido.Nombres)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local jugador = Players.LocalPlayer

local MirarCarrera = {}

local mirando = false
-- Si miró esta carrera en algún momento (para mostrarle los resultados).
local vio = false
local oyentes: { () -> () } = {}

local function avisar()
	for _, oyente in oyentes do
		task.spawn(oyente)
	end
end

-- ¿Hay una carrera en curso (o terminando) en la que no corro?
function MirarCarrera.hayCarreraAjena(): boolean
	local fase = EstadoPartida:GetAttribute("Fase")
	local enCurso = fase == Nombres.Fases.CuentaRegresiva or fase == Nombres.Fases.Carrera or fase == Nombres.Fases.Fin
	return enCurso and jugador:GetAttribute("Corriendo") ~= true
end

function MirarCarrera.activo(): boolean
	return mirando
end

function MirarCarrera.vioLaCarrera(): boolean
	return vio
end

-- Prende o apaga. Solo se prende si hay una carrera ajena y estás en el corral.
function MirarCarrera.poner(valor: boolean)
	if valor and (not MirarCarrera.hayCarreraAjena() or jugador:GetAttribute("Lugar") ~= "Lobby") then
		return
	end
	if mirando == valor then
		return
	end
	mirando = valor
	if valor then
		vio = true
	end
	avisar()
end

function MirarCarrera.alternar()
	MirarCarrera.poner(not mirando)
end

function MirarCarrera.alCambiar(oyente: () -> ())
	table.insert(oyentes, oyente)
end

-- Se apaga solo.
local function revisar()
	if mirando and (not MirarCarrera.hayCarreraAjena() or jugador:GetAttribute("Lugar") ~= "Lobby") then
		mirando = false
		avisar()
	end
	-- Vuelve el lobby: lo visto queda atrás.
	if EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Lobby then
		vio = false
	end
end
EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(revisar)
jugador:GetAttributeChangedSignal("Corriendo"):Connect(revisar)
jugador:GetAttributeChangedSignal("Lugar"):Connect(revisar)

return MirarCarrera
