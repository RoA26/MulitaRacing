--!strict
-- PrepararJugadores
-- Cada vez que aparece el personaje de un jugador, le aplica los valores de
-- ConfiguracionMulita. Lo hace el servidor (y no el cliente) porque el servidor
-- es quien manda: si cada jugador eligiera su propia velocidad, sería muy fácil
-- hacer trampa.

-- Los "servicios" son las partes principales del juego. Se piden con GetService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- require "abre" el módulo y nos da la tabla que devuelve con su return.
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)

-- Prepara un personaje recién aparecido.
-- Se separa en su propia función porque se llama desde dos lugares (ver abajo).
local function prepararPersonaje(personaje: Model)
	-- WaitForChild espera a que el Humanoid exista: cuando el personaje aparece,
	-- sus partes pueden tardar un instante en cargarse.
	-- "::" le asegura a Luau que lo encontrado es un Humanoid, no cualquier cosa.
	local humanoide = personaje:WaitForChild("Humanoid") :: Humanoid
	humanoide.WalkSpeed = ConfiguracionMulita.VelocidadCaminando
end

-- Se ejecuta una vez por cada jugador que entra.
local function alEntrarJugador(jugador: Player)
	-- CharacterAdded se dispara cada vez que el personaje aparece:
	-- al entrar y también cada vez que reaparece (por ejemplo, tras caerse del mapa).
	jugador.CharacterAdded:Connect(prepararPersonaje)

	-- Si el personaje ya existía antes de conectarnos, lo preparamos ahora.
	-- Sin esto, ese primer personaje se quedaría sin preparar.
	if jugador.Character then
		prepararPersonaje(jugador.Character)
	end
end

-- Escuchamos a los jugadores que entren de aquí en adelante...
Players.PlayerAdded:Connect(alEntrarJugador)

-- ...y también a los que ya estaban dentro antes de que este script empezara.
-- En Studio a veces el jugador entra antes de que el script esté listo, y sin
-- este bucle se nos escaparía.
for _, jugador in Players:GetPlayers() do
	alEntrarJugador(jugador)
end
