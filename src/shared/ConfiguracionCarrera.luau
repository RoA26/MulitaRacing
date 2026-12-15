--!strict
-- ConfiguracionCarrera
-- Los números de las reglas de la carrera: vueltas, tiempos, cuentas regresivas.
-- Está en "shared" porque el servidor los usa para las reglas y el cliente para
-- mostrarlos (por ejemplo, "Vuelta 2/3").

local ConfiguracionCarrera = {
	-- Vueltas para terminar la carrera.
	Vueltas = 3,

	-- ── Lobby ──
	-- Jugadores necesarios para que empiece la cuenta regresiva del lobby.
	-- Con 1 se puede probar (y jugar) solo.
	MinimoJugadores = 1,
	-- Cupo de la carrera. No puede ser más que los lugares de la parrilla.
	MaximoJugadores = 8,
	-- Segundos de cuenta regresiva en el lobby, para dar tiempo a que entren más.
	TiempoLobby = 15,
	-- Si el lobby se llena, no tiene sentido esperar más: la cuenta baja a esto.
	TiempoLobbyLleno = 5,
	-- Cada cuántos segundos el lobby revisa cuántos jugadores hay.
	IntervaloRevisionLobby = 0.25,

	-- ── Largada ──
	-- Segundos de "3, 2, 1" con las mulitas congeladas en la parrilla.
	CuentaRegresiva = 3,
	-- Segundos que se muestra "¡YA!" al largar.
	TiempoMensajeYa = 1,

	-- ── Final ──
	-- Cuando llega el primero, los demás tienen estos segundos para terminar.
	-- Sin esto, un jugador que se va a comer dejaría a todos esperando.
	TiempoLimiteTrasGanador = 30,
	-- Por las dudas, ninguna carrera dura más que esto (por ejemplo, si nadie
	-- llega nunca).
	TiempoMaximoCarrera = 300,
	-- Segundos que se muestra la pantalla de resultados antes de volver al lobby.
	TiempoPantallaFinal = 10,

	-- Si una mulita avanza más que esto (en studs) entre dos revisiones, no
	-- cuenta como cruce de checkpoint: fue un teletransporte (al reaparecer) o
	-- una trampa. A toda velocidad una mulita avanza unos 2 studs por cuadro;
	-- dejamos mucho margen porque al servidor las posiciones le llegan "a saltos".
	MaximoAvancePorCuadro = 25,

	-- ── Atascados ──
	-- Si un corredor va más lento que esto (studs/s) durante TiempoAtascado
	-- segundos seguidos, se considera atascado y reaparece en su último checkpoint.
	-- El tiempo es largo a propósito: frenar un momento en una curva no es estar
	-- atascado.
	UmbralAtascado = 2,
	TiempoAtascado = 5,
}

return table.freeze(ConfiguracionCarrera)
