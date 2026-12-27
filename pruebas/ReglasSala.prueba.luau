--!strict
-- Prueba de ReglasSala (la sala de espera) y de cómo se eligen los
-- participantes: votación de pista con empates, "Listo", cuenta del lobby,
-- entradas y salidas, y puestos llenos.

local Prueba = require("./Prueba")
local ReglasSala = require("../src/server/ReglasSala")
local ReglasParticipantes = require("../src/server/ReglasParticipantes")
local ConfiguracionCarrera = require("../.herramientas/pruebas/ConfiguracionCarrera")
local ConfiguracionIA = require("../.herramientas/pruebas/ConfiguracionIA")

local prueba = Prueba.nueva("ReglasSala")
local PISTAS = { "Pradera", "Cañón", "Glaciar", "Volcán" }

-- ── Votación de pista ──
prueba.igual(ReglasSala.pistaGanadora({}, PISTAS, "Cañón"), "Cañón", "sin votos: la que toca")
prueba.igual(ReglasSala.pistaGanadora({ a = "Volcán" }, PISTAS, "Cañón"), "Volcán", "un voto decide")
prueba.igual(ReglasSala.pistaGanadora({ a = "Volcán", b = "Glaciar", c = "Volcán" }, PISTAS, "Cañón"), "Volcán", "gana la más votada")
prueba.igual(ReglasSala.pistaGanadora({ a = "Volcán", b = "Cañón" }, PISTAS, "Cañón"), "Cañón", "empate con la que toca: la que toca")
prueba.igual(ReglasSala.pistaGanadora({ a = "Volcán", b = "Glaciar" }, PISTAS, "Cañón"), "Glaciar", "empate sin la que toca: la primera en la rotación")
prueba.igual(ReglasSala.pistaGanadora({ a = "Marte", b = "Marte" }, PISTAS, "Pradera"), "Pradera", "votos a pistas que no existen no cuentan")
prueba.igual(ReglasSala.pistaGanadora({ a = "Marte", b = "Glaciar" }, PISTAS, "Pradera"), "Glaciar", "un voto válido gana a uno inválido")
-- 8 jugadores, 4 y 4: empate entre dos que no tocan.
local ochos = { "Volcán", "Pradera", "Volcán", "Pradera", "Volcán", "Pradera", "Volcán", "Pradera" }
prueba.igual(ReglasSala.pistaGanadora(ochos, PISTAS, "Glaciar"), "Pradera", "4 a 4: la primera en la rotación")

-- ── Listo ──
prueba.comprobar(not ReglasSala.todosListos(0, 0), "sala vacía: no")
prueba.comprobar(ReglasSala.todosListos(1, 1), "1 de 1: sí")
prueba.comprobar(not ReglasSala.todosListos(3, 4), "3 de 4: no")
prueba.comprobar(ReglasSala.todosListos(8, 8), "8 de 8: sí")

-- ── Cuenta del lobby ──
local cfg: ReglasSala.ConfigCuenta = ConfiguracionCarrera
local T = 100
prueba.igual(ReglasSala.finCuenta(T, nil, cfg.TiempoLobby, 0, 0, cfg), nil, "sin jugadores no corre")
prueba.igual(ReglasSala.finCuenta(T, nil, cfg.TiempoLobby, 1, 0, cfg), T + cfg.TiempoLobby, "empieza la cuenta entera")
prueba.igual(ReglasSala.finCuenta(T + 5, T + 15, cfg.TiempoLobby, 2, 0, cfg), T + 15, "alguien que entra no la reinicia")
prueba.igual(ReglasSala.finCuenta(T, T + 15, cfg.TiempoLobby, 2, 2, cfg), T + cfg.TiempoTodosListos, "todos listos: se acorta")
prueba.igual(ReglasSala.finCuenta(T, T + 2, cfg.TiempoLobby, 2, 2, cfg), T + 2, "todos listos nunca la alarga")
prueba.igual(ReglasSala.finCuenta(T, T + 15, cfg.TiempoLobby, 2, 1, cfg), T + 15, "falta uno: sigue igual")
prueba.igual(ReglasSala.finCuenta(T, T + 15, cfg.TiempoLobby, cfg.MaximoJugadores, 0, cfg), T + cfg.TiempoLobbyLleno, "sala llena: se acorta")
prueba.comprobar(cfg.TiempoTodosListos <= cfg.TiempoLobbyLleno, "con todos listos no se espera más que con la sala llena")
-- Alguien que no estaba listo entra cuando los demás sí: la cuenta corta ya
-- puesta queda (nunca se alarga), pero no se acorta más.
local fin = ReglasSala.finCuenta(T, T + 15, cfg.TiempoLobby, 1, 1, cfg) :: number
prueba.igual(ReglasSala.finCuenta(T + 1, fin, cfg.TiempoLobby, 2, 1, cfg), fin, "entra uno no listo: la cuenta no se alarga")
-- Si todos se van, se cancela.
prueba.igual(ReglasSala.finCuenta(T + 1, fin, cfg.TiempoLobby, 0, 0, cfg), nil, "se fueron todos: se cancela")

-- ── Cuántas IA ──
local lugares = 8
prueba.igual(ReglasSala.cantidadIA(0, ConfiguracionIA.LlenarHasta, lugares), 0, "sin jugadores no hay IA")
prueba.igual(ReglasSala.cantidadIA(1, ConfiguracionIA.LlenarHasta, lugares), ConfiguracionIA.LlenarHasta - 1, "1 jugador: el resto IA")
prueba.igual(ReglasSala.cantidadIA(5, 8, lugares), 3, "5 personas: 3 IA")
prueba.igual(ReglasSala.cantidadIA(8, 8, lugares), 0, "puestos llenos de personas: ninguna IA")
prueba.igual(ReglasSala.cantidadIA(12, 8, lugares), 0, "más personas que lugares: ninguna IA")
prueba.igual(ReglasSala.cantidadIA(2, 20, lugares), 6, "nunca más que la parrilla")

-- ── Entrar durante la cuenta regresiva ──
-- Lugares 1-2 personas, 3-8 IA: toma el 8.
prueba.igual(ReglasSala.lugarParaRecienLlegado({ false, false, true, true, true, true, true, true }), 8, "reemplaza a la IA de más atrás")
-- Una IA ya fue reemplazada (el 8 es de una persona): toma el 7.
prueba.igual(ReglasSala.lugarParaRecienLlegado({ false, true, true, true, true, true, true, false }), 7, "la siguiente IA de atrás")
-- Todos personas: no hay lugar (mira y corre la siguiente).
prueba.igual(ReglasSala.lugarParaRecienLlegado({ false, false, false, false, false, false, false, false }), nil, "puestos llenos: no entra")
-- Alguien se fue y dejó un hueco (el 3 no está): sigue tomando una IA.
local conHueco: { [number]: boolean } = { [1] = false, [2] = true, [4] = true }
prueba.igual(ReglasSala.lugarParaRecienLlegado(conHueco), 4, "con un hueco, igual reemplaza a una IA")
prueba.igual(ReglasSala.lugarParaRecienLlegado({}), nil, "sin nadie: no hay a quién reemplazar")

-- ── Más personas que lugares (puestos llenos) ──
-- 10 jugadores para 8 lugares: corren 8; en la siguiente, los 2 que miraron
-- corren seguro.
local jugadores = { "a", "b", "c", "d", "e", "f", "g", "h", "i", "j" }
local corridas: { [string]: number } = {}
local primera = ReglasParticipantes.elegir(jugadores, corridas, 8)
prueba.igual(#primera, 8, "corren 8")
corridas = ReglasParticipantes.actualizarCorridas(jugadores, primera, corridas)
local segunda = ReglasParticipantes.elegir(jugadores, corridas, 8)
local miraron = {}
for _, j in jugadores do
	if table.find(primera, j) == nil then
		table.insert(miraron, j)
	end
end
for _, j in miraron do
	prueba.comprobar(table.find(segunda, j) ~= nil, j .. " miró la primera y corre la segunda")
end
-- Uno se va entre carreras: los que quedan siguen eligiéndose bien.
local sinUno = { "a", "b", "c" }
prueba.igual(#ReglasParticipantes.elegir(sinUno, corridas, 8), 3, "con 3 jugadores corren los 3")

prueba.terminar()
