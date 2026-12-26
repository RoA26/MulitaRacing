--!strict
-- ReglasLimite
-- "Cubeta de fichas": la regla para limitar cuántos mensajes por segundo acepta
-- el servidor de cada jugador.
-- Cómo funciona: cada jugador tiene una cubeta con fichas. Cada mensaje gasta
-- una ficha; sin fichas, el mensaje se ignora. Las fichas se recargan solas
-- (PorSegundo) hasta llenar la cubeta (Rafaga). Así se permite apretar varias
-- veces seguidas (una ráfaga corta) pero no mandar miles de mensajes.
-- Lógica pura (sin Roblox): se prueba con luau en pruebas/ReglasLimite.prueba.luau.

local ReglasLimite = {}

export type Limite = {
	-- Fichas con la cubeta llena: cuántos mensajes seguidos se aceptan.
	Rafaga: number,
	-- Fichas que se recargan por segundo: el ritmo sostenido permitido.
	PorSegundo: number,
}

export type Cubeta = {
	fichas: number,
	-- Hora de la última recarga.
	ultima: number,
}

function ReglasLimite.nueva(limite: Limite, ahora: number): Cubeta
	return { fichas = limite.Rafaga, ultima = ahora }
end

-- ¿Se acepta un mensaje que llega "ahora"? Si se acepta, gasta una ficha.
function ReglasLimite.permitir(cubeta: Cubeta, limite: Limite, ahora: number): boolean
	-- math.max por si el reloj fuera hacia atrás: nunca restamos fichas al recargar.
	local transcurrido = math.max(ahora - cubeta.ultima, 0)
	cubeta.fichas = math.min(cubeta.fichas + transcurrido * limite.PorSegundo, limite.Rafaga)
	cubeta.ultima = ahora
	if cubeta.fichas >= 1 then
		cubeta.fichas -= 1
		return true
	end
	return false
end

return ReglasLimite
