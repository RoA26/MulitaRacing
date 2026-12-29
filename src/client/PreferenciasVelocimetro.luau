--!strict
-- PreferenciasVelocimetro
-- La opción "Velocímetro" de este jugador: "Herradura" (la que viene por
-- defecto) o "Tajada". La cambia la fila de Opciones y la lee Velocimetro,
-- que cambia de dibujo al momento.
-- Se guarda en tus datos como la opción "Manejo" (remoto
-- ElegirVelocimetro; el servidor solo acepta las dos que existen) y vuelve
-- como el atributo "Velocimetro" del jugador: se recuerda entre partidas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ElegirVelocimetro = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("ElegirVelocimetro") :: RemoteEvent

local jugador = Players.LocalPlayer
local PreferenciasVelocimetro = {}

export type Opcion = "Herradura" | "Tajada"

local function normalizar(valor: any): Opcion
	local limpia: Opcion = if valor == "Tajada" then "Tajada" else "Herradura"
	return limpia
end

local opcion: Opcion = normalizar(jugador:GetAttribute("Velocimetro"))
local avisos: { () -> () } = {}

local function avisar()
	for _, funcion in avisos do
		funcion()
	end
end

function PreferenciasVelocimetro.opcion(): Opcion
	return opcion
end

-- Pasa a la otra opción y la manda a guardar.
function PreferenciasVelocimetro.alternar()
	local nueva: Opcion = if opcion == "Herradura" then "Tajada" else "Herradura"
	opcion = nueva
	ElegirVelocimetro:FireServer(opcion)
	avisar()
end

-- Llama a "funcion" cada vez que cambia la opción.
function PreferenciasVelocimetro.alCambiar(funcion: () -> ())
	table.insert(avisos, funcion)
end

-- Lo guardado llega cuando cargan tus datos (o si otro servidor lo cambió).
jugador:GetAttributeChangedSignal("Velocimetro"):Connect(function()
	local guardada: Opcion = normalizar(jugador:GetAttribute("Velocimetro"))
	if guardada ~= opcion then
		opcion = guardada
		avisar()
	end
end)

return PreferenciasVelocimetro
