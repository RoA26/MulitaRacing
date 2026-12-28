--!strict
-- LimiteMensajes
-- Conecta un RemoteEvent (cliente → servidor) con un límite de mensajes por
-- segundo por jugador. Los mensajes de más se ignoran en silencio.
-- ¿Por qué? Un cliente tramposo puede mandar miles de mensajes por segundo. Cada
-- uno cuesta trabajo al servidor (y algunos, como IniciarGalope rechazado,
-- provocan una respuesta). Con el límite, un jugador normal no nota nada y el
-- tramposo no puede saturar el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionRed = require(ReplicatedStorage.Compartido.ConfiguracionRed)
local ReglasLimite = require(script.Parent.ReglasLimite)

local LimiteMensajes = {}

-- Una cubeta por jugador y por conexión (cada remoto tiene su propio límite).
-- Es por conexión y no por remoto: si dos módulos escuchan el mismo remoto
-- (el botón del poder lo escuchan ControlPoderes y ServicioPractica), cada
-- mensaje gastaría dos veces de la misma cubeta y se perderían toques.
local cubetas: { [Player]: { [{}]: ReglasLimite.Cubeta } } = {}

Players.PlayerRemoving:Connect(function(jugador: Player)
	cubetas[jugador] = nil
end)

-- Igual que remoto.OnServerEvent:Connect(manejador), pero con límite.
-- El manejador solo recibe al jugador: los datos que manda el cliente pasan como
-- "..." y cada manejador debe revisarlos (nunca confiar en ellos).
function LimiteMensajes.conectar(remoto: RemoteEvent, manejador: (Player, ...any) -> ())
	local limite = ConfiguracionRed.LimitePorRemoto[remoto.Name] or ConfiguracionRed.LimitePorDefecto
	-- Una llave propia de esta conexión.
	local llave = {}
	remoto.OnServerEvent:Connect(function(jugador: Player, ...: any)
		local ahora = os.clock()
		-- "or" elige la de la derecha si la de la izquierda es nil: así se crea la
		-- cubeta la primera vez que el jugador usa este remoto.
		local delJugador = cubetas[jugador] or {}
		cubetas[jugador] = delJugador
		local cubeta = delJugador[llave] or ReglasLimite.nueva(limite, ahora)
		delJugador[llave] = cubeta
		if ReglasLimite.permitir(cubeta, limite, ahora) then
			manejador(jugador, ...)
		end
	end)
end

-- Para los remotos que van solo del servidor al cliente: si un cliente los
-- dispara hacia el servidor y nadie escucha, Roblox guarda los mensajes en cola.
-- Con un manejador vacío se descartan (B16 de la auditoría).
function LimiteMensajes.ignorar(remoto: RemoteEvent)
	remoto.OnServerEvent:Connect(function() end)
end

return LimiteMensajes
