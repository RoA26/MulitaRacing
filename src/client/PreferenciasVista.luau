--!strict
-- PreferenciasVista
-- Lo que eligió este jugador para la cámara:
--   - vista: "Tercera" (desde atrás, la de siempre) o "Primera" (desde los
--     ojos del conductor);
--   - movimiento: "Normal", "Suave" o "Quieta" (cuánto se mueve la cámara por
--     cosas que no hacen falta: rebote, vaivén, temblores);
--   - mirando atrás: mientras se mantiene Q, L1 o el botón ATRÁS.
-- Lo usan la cámara (CamaraMulita), lo que se esconde en primera persona
-- (TransparenciaCamara), los controles (ControlesVista) y Opciones.
-- ¿Por qué un módulo aparte? Así la tecla, el botón del celular y la fila de
-- Opciones cambian lo mismo, y todos se enteran (alCambiar).
-- Se recuerda mientras dura la sesión: los scripts del jugador no se reinician
-- entre carreras.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local Camara = ConfiguracionMulita.Camara

local PreferenciasVista = {}

export type Vista = "Tercera" | "Primera"

local vista: Vista = "Tercera"
local movimiento = Camara.Movimientos[1]
local mirandoAtras = false
local avisos: { () -> () } = {}

local function avisar()
	for _, funcion in avisos do
		funcion()
	end
end

function PreferenciasVista.vista(): Vista
	return vista
end

function PreferenciasVista.primeraPersona(): boolean
	return vista == "Primera"
end

function PreferenciasVista.alternarVista()
	vista = if vista == "Tercera" then "Primera" else "Tercera"
	avisar()
end

function PreferenciasVista.movimiento(): string
	return movimiento
end

-- Pasa al siguiente movimiento de cámara (Normal → Suave → Quieta → Normal).
function PreferenciasVista.siguienteMovimiento()
	local lista = Camara.Movimientos
	local actual = table.find(lista, movimiento) or 1
	movimiento = lista[(actual % #lista) + 1]
	avisar()
end

-- Cuánto movimiento "de adorno" usar: de 0 (nada) a 1 (todo). Con efectos
-- reducidos, siempre el de "Quieta".
function PreferenciasVista.factorMovimiento(): number
	local factores = Camara.FactorMovimiento :: { [string]: number }
	if PreferenciasEfectos.reducidos() then
		return factores.Quieta
	end
	return factores[movimiento] or 1
end

function PreferenciasVista.mirandoAtras(): boolean
	return mirandoAtras
end

function PreferenciasVista.mirarAtras(si: boolean)
	if mirandoAtras ~= si then
		mirandoAtras = si
		avisar()
	end
end

-- Llama a "funcion" cada vez que cambia algo.
function PreferenciasVista.alCambiar(funcion: () -> ())
	table.insert(avisos, funcion)
end

PreferenciasEfectos.alCambiar(function()
	avisar()
end)

return PreferenciasVista
