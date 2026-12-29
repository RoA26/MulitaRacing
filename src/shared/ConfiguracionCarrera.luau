--!strict
-- ConfiguracionCarrera
-- Los números de las reglas de la carrera: vueltas, tiempos, cuentas regresivas.
-- Está en "shared" porque el servidor los usa para las reglas y el cliente para
-- mostrarlos (por ejemplo, "Vuelta 2/3").

-- Vueltas para terminar la carrera.
local VUELTAS = 3
-- Pistas con otra cantidad de vueltas, por su nombre. El Óvalo tiene vueltas
-- cortas (≈30 s): con 3 la carrera se acababa enseguida.
local VUELTAS_POR_PISTA: { [string]: number } = table.freeze({ ["Óvalo del Pelero"] = 4 })

local ConfiguracionCarrera = {
	Vueltas = VUELTAS,
	VueltasPorPista = VUELTAS_POR_PISTA,
	-- Cuántas vueltas tiene la pista de este nombre (la general si no tiene
	-- otra). Acepta cualquier valor, como el atributo "Pista" (podría faltar).
	vueltasDe = function(pista: any): number
		if typeof(pista) == "string" then
			return VUELTAS_POR_PISTA[pista] or VUELTAS
		end
		return VUELTAS
	end,

	-- ── Lobby ──
	-- Apuntados ("¡ME APUNTO!") necesarios para que empiece la cuenta del
	-- lobby. Con 1 se puede probar (y jugar) solo. Sin apuntados no hay
	-- cuenta ni carrera: estar en el servidor ya no basta para correr.
	MinimoJugadores = 1,
	-- Cupo de la carrera. No puede ser más que los lugares de la parrilla.
	MaximoJugadores = 8,
	-- Segundos de cuenta en el lobby desde que se apunta el primero, para dar
	-- tiempo a que otros se apunten y voten.
	TiempoLobby = 20,
	-- Si los apuntados llenan la carrera, no tiene sentido esperar más: la
	-- cuenta baja a esto.
	TiempoLobbyLleno = 5,
	-- Si todos los del lobby ya respondieron ("¡ME APUNTO!" o "ESTA NO") y los
	-- que van ya votaron pista, la cuenta baja a esto (no hay a quién esperar).
	TiempoTodosListos = 3,
	-- Dónde aparece quien entra al juego: "Menu" (el menú de entrada; se
	-- queda ahí el tiempo que quiera) o "Lobby" (el corral).
	LugarAlEntrar = "Lobby",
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
	-- Pistas con más tiempo que el de arriba, por su nombre. (El Glaciar tuvo
	-- 45 s por un error de la prueba, no de la pista: decisión 106.)
	-- El Cielo es mucho más larga (≈145 s contra ≈85 s): con 30 s, en las
	-- pruebas quedaban afuera 3 de 8 corredores que sí iban a terminar.
	-- 50 s es la misma proporción (un tercio de la carrera) que 30 s en las
	-- otras pistas.
	-- El Óvalo (≈125 s con sus 4 vueltas) también un poco más.
	TiempoLimitePorPista = table.freeze({ Cielo = 50, ["Óvalo del Pelero"] = 40 } :: { [string]: number }),
	-- Por las dudas, ninguna carrera dura más que esto (por ejemplo, si nadie
	-- llega nunca).
	TiempoMaximoCarrera = 300,
	-- Segundos que se muestra la pantalla de resultados antes de volver al lobby.
	TiempoPantallaFinal = 10,
	-- Si algo falla dentro del ciclo de la partida, segundos de pausa antes de
	-- volver a empezar desde el lobby.
	EsperaTrasError = 5,

	-- ── Cruces de checkpoint ──
	-- Un movimiento solo puede contar como cruce si es creíble. El avance
	-- permitido entre dos posiciones es:
	--   velocidad tope × MargenAvance × (segundos entre las dos) + AvanceFijo
	-- (velocidad tope = máxima + turbo activo + empujones autorizados, ver
	-- ReglasVelocidad).
	-- ¿Por qué depende del tiempo? Con lag, las posiciones le llegan al servidor
	-- a saltos: pasa más tiempo entre una y otra, y el salto es más largo. Un
	-- límite fijo descartaba esos saltos y el cruce se perdía. Un teletransporte
	-- (trampa) avanza mucho en muy poco tiempo y sigue sin contar.
	MargenAvance = 1.5,
	AvanceFijo = 5,
	-- Tope de los segundos que se cuentan: así quien se queda quieto un rato no
	-- puede después saltar lejos de golpe y que cuente.
	TiempoMaximoAvance = 1,

	-- ── Atascados ──
	-- Si un corredor va más lento que esto (studs/s) durante TiempoAtascado
	-- segundos seguidos, se considera atascado y reaparece en su último checkpoint.
	-- El tiempo es largo a propósito: frenar un momento en una curva no es estar
	-- atascado.
	UmbralAtascado = 2,
	TiempoAtascado = 5,
}

return table.freeze(ConfiguracionCarrera)
