--!strict
-- ConfiguracionCopa
-- La copa: varias carreras seguidas (cada una en otra pista), con puntos por
-- puesto, una tabla entre carreras y un podio al final. La carrera suelta
-- sigue estando: en el lobby cada jugador vota "Carrera" o "Copa", y gana lo
-- que tenga más votos (empate = carrera suelta).
-- El servidor lleva los puntos (ReglasCopa, con pruebas); los clientes solo
-- dibujan lo que les manda.

local ConfiguracionCopa = {
	-- Interruptor: false = no se puede votar la copa (solo carreras sueltas).
	Activada = true,

	-- Carreras de una copa. La primera, en la pista del lobby; las demás, al
	-- azar entre las otras, sin repetir (ReglasCopa.sortearPistas). Con 6
	-- pistas, cada copa deja afuera dos distintas.
	Carreras = 4,

	-- Puntos por puesto en cada carrera (1º, 2º, …). Del último valor para
	-- abajo, ese mismo. Quien no termina (se acabó el tiempo) recibe
	-- PuntosNoTermino. Ganar vale bastante más que llegar 2º, para que una
	-- victoria pese, pero 4 carreras dejan remontar.
	PuntosPorPuesto = table.freeze({ 10, 8, 6, 5, 4, 3, 2, 1 }),
	PuntosNoTermino = 0,

	-- Monedas extra al terminar la copa, según el puesto final en la tabla
	-- (además de las monedas de cada carrera). Solo para los jugadores que
	-- siguen en el juego al final. Ganar una copa (4 carreras, unos 8 minutos)
	-- paga más o menos lo que 4 victorias sueltas.
	PremioMonedas = table.freeze({ 200, 140, 100, 80, 60, 50, 40, 30 }),

	-- La skin que se lleva quien gana la copa (es exclusiva: no se vende en la
	-- tienda; ver ConfiguracionTienda). Si gana una IA, nadie se la lleva.
	SkinGanador = "Copa",

	-- Segundos del lobby entre dos carreras de la copa (con la tabla en
	-- pantalla). Más corto que el lobby normal: los jugadores ya están.
	TiempoLobbyEntreCarreras = 10,

	-- Segundos que se ve el podio final de la copa.
	TiempoPodio = 12,

	-- Votos: lo que puede mandar un cliente (cualquier otra cosa se ignora).
	Votos = table.freeze({ "Carrera", "Copa" }),
}

return table.freeze(ConfiguracionCopa)
