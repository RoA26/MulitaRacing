--!strict
-- PreferenciasSonido
-- Qué tan fuerte quiere este jugador los efectos, la música y los sonidos
-- chistosos. Cada uno pasa por una lista de niveles (ConfiguracionSonido:
-- NivelesVolumen, NivelesMusica, NivelesChistosos) con el botón de Opciones.
-- Lo usan SonidosCarrera y QuejidosChistosos (para sonar) y Opciones (para el
-- botón).
-- Es solo de esta computadora: no cambia nada del juego ni se guarda en el
-- servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionSonido = require(ReplicatedStorage.Compartido.ConfiguracionSonido)

local PreferenciasSonido = {}

-- Posición actual en cada lista de niveles.
local nivelEfectos = ConfiguracionSonido.VolumenInicial
local nivelMusica = ConfiguracionSonido.MusicaInicial
local nivelChistosos = ConfiguracionSonido.ChistososInicial
local avisos: { () -> () } = {}

local function avisar()
	for _, funcion in avisos do
		funcion()
	end
end

function PreferenciasSonido.efectos(): number
	return ConfiguracionSonido.NivelesVolumen[nivelEfectos] or 1
end

function PreferenciasSonido.musica(): number
	return ConfiguracionSonido.NivelesMusica[nivelMusica] or 1
end

function PreferenciasSonido.chistosos(): number
	return ConfiguracionSonido.NivelesChistosos[nivelChistosos] or 1
end

-- Pasa al nivel siguiente (y del último vuelve al primero).
function PreferenciasSonido.siguienteEfectos()
	nivelEfectos = nivelEfectos % #ConfiguracionSonido.NivelesVolumen + 1
	avisar()
end

function PreferenciasSonido.siguienteMusica()
	nivelMusica = nivelMusica % #ConfiguracionSonido.NivelesMusica + 1
	avisar()
end

function PreferenciasSonido.siguienteChistosos()
	nivelChistosos = nivelChistosos % #ConfiguracionSonido.NivelesChistosos + 1
	avisar()
end

-- Llama a "funcion" cada vez que cambia algún volumen.
function PreferenciasSonido.alCambiar(funcion: () -> ())
	table.insert(avisos, funcion)
end

return PreferenciasSonido
