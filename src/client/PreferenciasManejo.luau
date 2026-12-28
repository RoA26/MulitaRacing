--!strict
-- PreferenciasManejo
-- La opción "Manejo" de este jugador ("WASD", la de siempre, o "Flechas") y
-- la lectura de las teclas de manejar y responder, que comparten el manejo
-- (ManejoMulita) y el duelo de flechas (DueloCliente). Las reglas están en
-- ReglasManejo; aquí solo se leen las teclas de verdad.
-- ¿Por qué un solo módulo para los dos scripts? Las teclas que quedaron
-- apretadas al empezar o terminar un duelo se anotan una sola vez, y valen
-- igual para manejar y para responder.
-- La opción se guarda en tus datos (remoto ElegirManejo; el servidor solo
-- acepta las dos que existen) y vuelve como el atributo "Manejo" del
-- jugador: se recuerda entre partidas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ConfiguracionAyudas = require(ReplicatedStorage.Compartido.ConfiguracionAyudas)
local ReglasManejo = require(ReplicatedStorage.Compartido.ReglasManejo)

local ElegirManejo = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ElegirManejo") :: RemoteEvent

local jugador = Players.LocalPlayer
local PreferenciasManejo = {}

local opcion: ReglasManejo.Opcion = ReglasManejo.normalizar(jugador:GetAttribute("Manejo"))
local estado = ReglasManejo.nuevoEstado()
-- Lo marca DueloCliente mientras respondes un duelo (también el de la
-- práctica, que no pone EnDuelo en ninguna mulita).
local respondiendo = false
local avisos: { () -> () } = {}

local function avisar()
	for _, funcion in avisos do
		funcion()
	end
end

function PreferenciasManejo.opcion(): ReglasManejo.Opcion
	return opcion
end

-- Pasa a la otra opción y la manda a guardar.
function PreferenciasManejo.alternar()
	opcion = ReglasManejo.siguiente(opcion)
	ElegirManejo:FireServer(opcion)
	avisar()
end

-- Llama a "funcion" cada vez que cambia la opción.
function PreferenciasManejo.alCambiar(funcion: () -> ())
	table.insert(avisos, funcion)
end

-- Lo guardado llega cuando cargan tus datos (o si otro servidor lo cambió).
jugador:GetAttributeChangedSignal("Manejo"):Connect(function()
	local guardada: ReglasManejo.Opcion = ReglasManejo.normalizar(jugador:GetAttribute("Manejo"))
	if guardada ~= opcion then
		opcion = guardada
		avisar()
	end
end)

function PreferenciasManejo.marcarRespondiendo(si: boolean)
	respondiendo = si
end

-- ¿Estás en un duelo? (lo dice DueloCliente o el servidor con EnDuelo).
function PreferenciasManejo.enDuelo(mulita: BasePart?): boolean
	return respondiendo or (mulita ~= nil and mulita:GetAttribute("EnDuelo") == true)
end

local MANDO = Enum.UserInputType.Gamepad1

-- Qué teclas de manejar y responder están apretadas ahora. Mientras escribes
-- en el chat, ninguna (si no, escribir "sow" movería la mulita).
local function leerApretadas(): ReglasManejo.Apretadas
	local apretadas: ReglasManejo.Apretadas = {}
	if UserInputService:GetFocusedTextBox() ~= nil then
		return apretadas
	end
	local hayMando = UserInputService:GetGamepadConnected(MANDO)
	for _, nombre in ReglasManejo.Teclas do
		local codigo = (Enum.KeyCode :: any)[nombre] :: Enum.KeyCode
		if string.sub(nombre, 1, 4) == "DPad" then
			apretadas[nombre] = hayMando and UserInputService:IsGamepadButtonDown(MANDO, codigo)
		else
			apretadas[nombre] = UserInputService:IsKeyDown(codigo)
		end
	end
	return apretadas
end

-- Giro (+ = izquierda), acelerar y frenar según las teclas y la cruz, para
-- este cuadro.
function PreferenciasManejo.teclas(enDuelo: boolean): (number, boolean, boolean)
	return ReglasManejo.manejo(estado, leerApretadas(), opcion, enDuelo)
end

-- Una tecla recién apretada en un duelo: hacia dónde responde, o nil.
function PreferenciasManejo.respuesta(codigo: Enum.KeyCode): string?
	-- Se actualiza antes: puede que el duelo haya empezado en este mismo
	-- cuadro y el manejo todavía no lo haya notado.
	ReglasManejo.actualizar(estado, leerApretadas(), opcion, true)
	return ReglasManejo.respuesta(estado, codigo.Name, opcion)
end

-- Con qué se responde un duelo, en palabras ("las flechas", "W A S D", "la
-- cruz del mando"...), según con qué se juega ("teclado", "mando", "tactil").
function PreferenciasManejo.textoRespuesta(tipo: string): string
	if tipo == "teclado" then
		return ConfiguracionAyudas.RespuestaTeclado[opcion]
	end
	return (ConfiguracionAyudas.Flechas :: any)[tipo] or ConfiguracionAyudas.Flechas.mando
end

return PreferenciasManejo
