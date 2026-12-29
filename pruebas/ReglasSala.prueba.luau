--!strict
-- Prueba de ReglasSala (la sala de espera) y de cómo se eligen los
-- participantes: votación de pista con empates, quién se apunta, cuenta del
-- lobby (nadie apuntado, uno solo, uno que se retira, todos responden, más de
-- 8), copa abandonada, entradas durante la cuenta y puestos llenos.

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

-- ── Quién está en el lobby y quién se apuntó ──
type Persona = ReglasSala.Persona
local function persona(lugar: string?, respuesta: string?, voto: string?, extra: { enPractica: boolean?, corriendo: boolean?, cargado: boolean? }?): Persona
	local e = extra or {}
	return {
		lugar = lugar,
		respuesta = respuesta,
		votoPista = voto,
		enPractica = e.enPractica == true,
		corriendo = e.corriendo == true,
		cargado = e.cargado ~= false,
	}
end
prueba.comprobar(ReglasSala.apuntado(persona("Lobby", "Va")), "en el lobby y dijo Va: apuntado")
prueba.comprobar(not ReglasSala.apuntado(persona("Lobby", "NoVa")), "dijo ESTA NO: no corre")
prueba.comprobar(not ReglasSala.apuntado(persona("Lobby", nil)), "no respondió: no corre")
prueba.comprobar(not ReglasSala.apuntado(persona("Menu", "Va")), "en el menú: nunca corre")
prueba.comprobar(not ReglasSala.apuntado(persona("Lobby", "Va", nil, { enPractica = true })), "en la práctica: nunca corre")
prueba.comprobar(not ReglasSala.apuntado(persona("Lobby", "Va", nil, { corriendo = true })), "ya corriendo: no cuenta para la próxima")
prueba.comprobar(not ReglasSala.apuntado(persona("Lobby", "Va", nil, { cargado = false })), "sin terminar de cargar: no cuenta")
prueba.comprobar(not ReglasSala.puedeResponder(persona("Lobby", "Va", nil, { corriendo = true })), "corriendo no puede cambiar su respuesta")
prueba.comprobar(ReglasSala.puedeResponder(persona("Lobby", nil)), "en el lobby (también mientras otros corren) puede responder")
prueba.comprobar(not ReglasSala.puedeResponder(persona("Menu", nil)), "desde el menú no se responde")

-- ── Cuenta del lobby ──
local cfg: ReglasSala.ConfigCuenta = ConfiguracionCarrera
local T = 100
local function cuenta(ahora: number, fin: number?, personas: { Persona }, hayVoto: boolean?): number?
	return ReglasSala.finCuenta(ahora, fin, cfg.TiempoLobby, ReglasSala.resumir(personas), hayVoto ~= false, cfg)
end
prueba.igual(cfg.TiempoLobby, 20, "la cuenta dura 20 s")
prueba.igual(cfg.TiempoTodosListos, 3, "con todos respondidos baja a 3 s")
-- Nadie apuntado: no hay cuenta (ni en el lobby sin responder, ni con todos en el menú).
prueba.igual(cuenta(T, nil, {}), nil, "servidor vacío: no corre")
prueba.igual(cuenta(T, nil, { persona("Menu", nil) }), nil, "uno en el menú: no corre")
prueba.igual(cuenta(T, nil, { persona("Lobby", nil), persona("Lobby", nil) }), nil, "en el lobby sin responder: no corre")
prueba.igual(cuenta(T, nil, { persona("Lobby", "NoVa") }), nil, "todos dijeron ESTA NO: no corre")
-- Uno solo: se apunta y vota → todos respondieron → 3 s.
-- Uno solo: se apunta → empieza la cuenta entera; al votar pista ya no
-- falta nadie → 3 s.
prueba.igual(cuenta(T, nil, { persona("Lobby", "Va") }), T + cfg.TiempoLobby, "uno solo apuntado, sin votar: la cuenta entera")
prueba.igual(cuenta(T + 2, T + 20, { persona("Lobby", "Va", "Glaciar") }), T + 2 + cfg.TiempoTodosListos, "uno solo que votó: baja a 3 s")
-- Quien está en el menú no es pendiente.
prueba.igual(cuenta(T, nil, { persona("Lobby", "Va", "Glaciar"), persona("Menu", nil) }), T + cfg.TiempoTodosListos, "el del menú no se espera")
-- Uno en el lobby sin responder sí se espera.
prueba.igual(cuenta(T, nil, { persona("Lobby", "Va", "Glaciar"), persona("Lobby", nil) }), T + cfg.TiempoLobby, "uno PENSANDO: la cuenta entera")
-- Ese responde ESTA NO: ya respondieron todos → 3 s.
prueba.igual(cuenta(T + 5, T + 20, { persona("Lobby", "Va", "Glaciar"), persona("Lobby", "NoVa") }), T + 5 + cfg.TiempoTodosListos, "todos responden: baja a 3 s")
-- Un apuntado que no votó todavía frena el atajo.
prueba.igual(cuenta(T, T + 20, { persona("Lobby", "Va", "Glaciar"), persona("Lobby", "Va") }), T + 20, "un apuntado sin voto: sigue la cuenta")
-- Entre carreras de una copa no se vota pista: con responder alcanza.
prueba.igual(cuenta(T, T + 10, { persona("Lobby", "Va") }, false), T + cfg.TiempoTodosListos, "copa: sin voto de pista, igual baja")
-- La cuenta nunca se alarga.
prueba.igual(cuenta(T, T + 2, { persona("Lobby", "Va", "Glaciar") }), T + 2, "nunca se alarga")
prueba.igual(cuenta(T + 1, T + 4, { persona("Lobby", "Va", "Glaciar"), persona("Lobby", nil) }), T + 4, "llega uno nuevo PENSANDO: no la alarga")
-- Uno que se retira: si era el único, se cancela.
prueba.igual(cuenta(T + 8, T + 20, { persona("Lobby", "NoVa", "Glaciar") }), nil, "el único se retira: se cancela")
prueba.igual(cuenta(T + 8, T + 20, { persona("Menu", nil) }), nil, "el único se va al menú: se cancela")
-- Se retira uno de dos: sigue la cuenta del otro.
prueba.igual(cuenta(T + 8, T + 20, { persona("Lobby", "Va"), persona("Lobby", "NoVa") }), T + 20, "se retira uno de dos: sigue")
-- Sala llena (como hoy): con 8 apuntados baja a TiempoLobbyLleno.
local ocho: { Persona } = {}
for _ = 1, cfg.MaximoJugadores do
	table.insert(ocho, persona("Lobby", "Va"))
end
table.insert(ocho, persona("Lobby", nil))
prueba.igual(cuenta(T, T + 20, ocho), T + cfg.TiempoLobbyLleno, "8 apuntados: sala llena, se acorta")
prueba.comprobar(cfg.TiempoTodosListos <= cfg.TiempoLobbyLleno, "con todos respondidos no se espera más que con la sala llena")

-- ── Más de 8 apuntados ──
-- 10 apuntados: corren 8 (los que menos corrieron) y los 2 que no cupieron
-- siguen apuntados para la siguiente.
local diez = { "a", "b", "c", "d", "e", "f", "g", "h", "i", "j" }
local elegidosDiez = ReglasParticipantes.elegir(diez, {}, cfg.MaximoJugadores)
local quedan = ReglasSala.siguenApuntados(diez, elegidosDiez)
prueba.igual(#elegidosDiez, 8, "10 apuntados: corren 8")
prueba.igual(#quedan, 2, "10 apuntados: 2 siguen apuntados")
prueba.comprobar(table.find(quedan, "i") ~= nil and table.find(quedan, "j") ~= nil, "siguen los que no cupieron")
prueba.igual(#ReglasSala.siguenApuntados({ "a" }, { "a" }), 0, "cupieron todos: no queda nadie apuntado")

-- ── Copa abandonada ──
prueba.comprobar(ReglasSala.copaAbandonada(true, ReglasSala.resumir({ persona("Menu", nil), persona("Lobby", "NoVa") })), "copa sin apuntados: se cancela")
prueba.comprobar(not ReglasSala.copaAbandonada(true, ReglasSala.resumir({ persona("Lobby", "Va") })), "queda uno apuntado: la copa sigue")
prueba.comprobar(not ReglasSala.copaAbandonada(false, ReglasSala.resumir({})), "sin copa no hay nada que cancelar")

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
