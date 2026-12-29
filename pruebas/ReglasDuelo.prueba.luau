--!strict
-- Prueba de ReglasDuelo con la configuración real: tiempos de las flechas,
-- fallar y seguir, empates, desconexión, lag, trampas, premios e IA.

local Prueba = require("./Prueba")
local ReglasDuelo = require("../src/server/ReglasDuelo")
local ConfiguracionDuelo = require("../.herramientas/pruebas/ConfiguracionDuelo")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")
local ConfiguracionPista = require("../.herramientas/pruebas/ConfiguracionPista")

local prueba = Prueba.nueva("ReglasDuelo")
local C = ConfiguracionDuelo
local T0 = 1000
local AVISO = 1.5

-- Un azar que se puede repetir (siempre la misma serie).
local function azarFijo(semilla: number): () -> number
	local x = semilla
	return function()
		x = (x * 1103515245 + 12345) % 2147483648
		return x / 2147483648
	end
end

-- Flechas fijas: ▲ ▶ ▼ ◀ ▲ ▶ ▼ ◀ …
local function flechasFijas(): { string }
	local lista = {}
	for i = 1, C.Flechas do
		lista[i] = C.Simbolos[(i - 1) % #C.Simbolos + 1]
	end
	return lista
end

local function duelo(quienes: { string }): ReglasDuelo.Duelo<string>
	return ReglasDuelo.nuevo(quienes, T0, AVISO, flechasFijas(), C)
end

-- Otra flecha que no es la correcta.
local function equivocada(simbolo: string): string
	for _, otro in C.Simbolos do
		if otro ~= simbolo then
			return otro
		end
	end
	return simbolo
end

-- Responde la flecha i a "espera" segundos de que salió.
local function responder(d: ReglasDuelo.Duelo<string>, quien: string, i: number, bien: boolean, espera: number?, margen: number?): string
	local flecha = d.flechas[i]
	local simbolo = if bien then flecha.simbolo else equivocada(flecha.simbolo)
	return ReglasDuelo.responder(d, quien, i, simbolo, flecha.abre + (espera or 0.25), margen or 0, C)
end

-- ── Tiempos: dificultad alta pero posible ──
local tiempos = ReglasDuelo.tiempos(C)
prueba.igual(#tiempos, C.Flechas, "una duración por flecha")
prueba.comprobar(C.Flechas >= 7 and C.Flechas <= 9, "unas 8 flechas")
prueba.comprobar(math.abs(tiempos[1] - C.TiempoPrimera) < 1e-9, "la primera dura TiempoPrimera")
prueba.comprobar(math.abs(tiempos[#tiempos] - C.TiempoUltima) < 1e-9, "la última dura TiempoUltima")
for i = 2, #tiempos do
	prueba.comprobar(tiempos[i] < tiempos[i - 1], "cada flecha más rápida que la anterior (" .. i .. ")")
end
prueba.comprobar(C.TiempoPrimera >= 0.6 and C.TiempoPrimera <= 0.8, "la primera, accesible (unos 0,7 s)")
-- La última exige reacción extrema pero humana: una persona muy rápida
-- reacciona en unos 0,2-0,25 s a algo que ve; con 0,35 s le queda poco.
prueba.comprobar(C.TiempoUltima >= 0.3 and C.TiempoUltima <= 0.4, "la última, extrema pero posible (unos 0,35 s)")
prueba.comprobar(C.ReaccionMinima < 0.18, "una persona muy rápida no queda como 'temprana'")
prueba.comprobar(C.ReaccionMinima + 0.1 < C.TiempoUltima, "la última deja tiempo después de la reacción mínima")
prueba.comprobar(C.MargenLagMaximo <= 0.2, "el margen del lag es limitado")
prueba.comprobar(C.MargenLagMinimo <= C.MargenLagMaximo, "márgenes en orden")

-- Duración total: aviso + flechas + pausas; con cámara lenta para todos, no
-- debería pasar de unos 9 s.
local d0 = duelo({ "ana" })
prueba.comprobar(d0.termina - d0.inicio < 9, "el duelo no se hace eterno")
prueba.igual(d0.revela, T0 + AVISO, "las flechas salen al terminar el aviso")
for i = 2, #d0.flechas do
	prueba.comprobar(d0.flechas[i].abre > d0.flechas[i - 1].cierra, "las flechas salen de a una (" .. i .. ")")
end

-- ── Fallar y seguir ──
do
	local d = duelo({ "ana" })
	prueba.igual(responder(d, "ana", 1, false), "fallo", "falla la primera")
	prueba.igual(responder(d, "ana", 2, true), "acierto", "sigue con la segunda")
	-- La tercera no la responde (no pasa nada); acierta las demás.
	for i = 4, C.Flechas do
		responder(d, "ana", i, true)
	end
	prueba.igual(d.participantes["ana"].aciertos, C.Flechas - 2, "fallar y no responder no cortan")
	prueba.igual(d.participantes["ana"].respuestas[3], nil, "la que no respondió queda vacía")
end

-- Solo vale la primera respuesta de cada flecha.
do
	local d = duelo({ "ana" })
	prueba.igual(responder(d, "ana", 1, false), "fallo", "primera respuesta: mal")
	prueba.igual(responder(d, "ana", 1, true), "ya respondio", "corregirse no vale")
	prueba.igual(d.participantes["ana"].aciertos, 0, "sigue con 0")
	prueba.igual(responder(d, "ana", 2, true), "acierto", "primera respuesta: bien")
	prueba.igual(responder(d, "ana", 2, true), "ya respondio", "repetir no suma")
	prueba.igual(d.participantes["ana"].aciertos, 1, "un solo acierto")
end

-- La flecha abierta.
do
	local d = duelo({ "ana" })
	prueba.igual(ReglasDuelo.flechaAbierta(d, T0 + 0.5), nil, "en el aviso no hay flecha")
	prueba.igual(ReglasDuelo.flechaAbierta(d, d.flechas[1].abre + 0.01), 1, "sale la 1")
	prueba.igual(ReglasDuelo.flechaAbierta(d, d.flechas[1].cierra + C.PausaEntreFlechas / 2), nil, "pausa entre flechas")
	prueba.igual(ReglasDuelo.flechaAbierta(d, d.flechas[C.Flechas].abre + 0.01), C.Flechas, "sale la última")
	prueba.igual(ReglasDuelo.flechaAbierta(d, d.termina + 1), nil, "ya terminó")
	prueba.comprobar(not ReglasDuelo.terminado(d, d.termina, C), "justo al cierre todavía no terminó (margen)")
	prueba.comprobar(ReglasDuelo.terminado(d, d.termina + C.MargenLagMaximo + 0.01, C), "terminado tras el margen")
	prueba.comprobar(not ReglasDuelo.flechaCerrada(d, 1, d.flechas[1].cierra, C), "la 1 no está cerrada justo al cierre")
	prueba.comprobar(ReglasDuelo.flechaCerrada(d, 1, d.flechas[1].cierra + C.MargenLagMaximo + 0.01, C), "la 1 cerrada tras el margen")
end

-- ── Empates: la velocidad no desempata ──
do
	local d = duelo({ "ana", "beto", "caro", "dani", "eli" })
	-- ana y beto aciertan 6 (ana responde rapidísimo, beto al límite): empate.
	for i = 1, 6 do
		responder(d, "ana", i, true, C.ReaccionMinima + 0.01)
		local flecha = d.flechas[i]
		ReglasDuelo.responder(d, "beto", i, flecha.simbolo, flecha.cierra, 0, C)
	end
	-- caro 4, dani 4, eli 0.
	for i = 1, 4 do
		responder(d, "caro", i, true)
		responder(d, "dani", i, true)
	end
	for i = 1, C.Flechas do
		responder(d, "eli", i, false)
	end
	local puestoDe: { [string]: number } = {}
	for _, fila in ReglasDuelo.puestos(d) do
		puestoDe[fila.quien] = fila.puesto
	end
	prueba.igual(puestoDe["ana"], 1, "ana 1ª")
	prueba.igual(puestoDe["beto"], 1, "beto también 1º: la velocidad no desempata")
	prueba.igual(puestoDe["caro"], 3, "después de dos primeros viene el 3º")
	prueba.igual(puestoDe["dani"], 3, "dani empata el 3º")
	local premios = ReglasDuelo.premiosEvento(d, 3)
	prueba.igual(premios["ana"], 1, "ana: premio 1")
	prueba.igual(premios["beto"], 1, "beto: el mismo premio que ana")
	prueba.igual(premios["caro"], 3, "caro: premio 3")
	prueba.igual(premios["dani"], 3, "dani: el mismo premio que caro")
	prueba.igual(premios["eli"], nil, "cero aciertos: sin premio")
end

do -- Evento: 1º, 2º y 3º distintos; el 4º no gana nada.
	local d = duelo({ "ana", "beto", "caro", "dani" })
	for i = 1, 7 do
		responder(d, "ana", i, true)
	end
	for i = 1, 5 do
		responder(d, "beto", i, true)
	end
	for i = 1, 3 do
		responder(d, "caro", i, true)
	end
	for i = 1, 2 do
		responder(d, "dani", i, true)
	end
	local premios = ReglasDuelo.premiosEvento(d, 3)
	prueba.igual(premios["ana"], 1, "1º: demencial")
	prueba.igual(premios["beto"], 2, "2º: fuerte")
	prueba.igual(premios["caro"], 3, "3º: medio")
	prueba.igual(premios["dani"], nil, "4º: nada")
end

do -- Evento: nadie acierta → nadie gana.
	local d = duelo({ "ana", "beto" })
	prueba.igual(next(ReglasDuelo.premiosEvento(d, 3)), nil, "con cero aciertos no hay premio")
end

do -- Pique: ganador, empate y perfecto.
	local d = duelo({ "ana", "beto" })
	for i = 1, C.Flechas do
		responder(d, "ana", i, true)
	end
	for i = 1, 3 do
		responder(d, "beto", i, true)
	end
	local ganadores, aciertos, perfecto = ReglasDuelo.ganadoresPique(d)
	prueba.igual(#ganadores, 1, "pique: un ganador")
	prueba.igual(ganadores[1], "ana", "pique: gana ana")
	prueba.igual(aciertos, C.Flechas, "con todas")
	prueba.igual(perfecto, true, "todas: ¡dejó el pelero!")

	local e = duelo({ "ana", "beto", "caro" })
	for i = 1, 5 do
		responder(e, "ana", i, true)
		responder(e, "beto", i, true)
	end
	responder(e, "caro", 1, true)
	local g2, a2, p2 = ReglasDuelo.ganadoresPique(e)
	prueba.igual(#g2, 2, "pique empatado: ganan los dos")
	prueba.igual(a2, 5, "con 5")
	prueba.igual(p2, false, "no perfecto")

	local g3 = ReglasDuelo.ganadoresPique(duelo({ "ana", "beto" }))
	prueba.igual(#g3, 0, "pique sin aciertos: nadie gana")
end

-- ── Desconexión ──
do
	local d = duelo({ "ana", "beto" })
	for i = 1, 6 do
		responder(d, "beto", i, true)
	end
	for i = 1, 3 do
		responder(d, "ana", i, true)
	end
	ReglasDuelo.quitar(d, "beto")
	prueba.igual(d.cantidad, 1, "queda una")
	prueba.igual(responder(d, "beto", 7, true), "no participa", "el que se fue no responde más")
	local ganadores = ReglasDuelo.ganadoresPique(d)
	prueba.igual(ganadores[1], "ana", "el que se fue no gana: gana la que quedó")
	prueba.igual(ReglasDuelo.premiosEvento(d, 3)["beto"], nil, "ni premio del evento")
	ReglasDuelo.quitar(d, "beto")
	prueba.igual(d.cantidad, 1, "quitar dos veces no descuenta de más")
	ReglasDuelo.quitar(d, "ana")
	prueba.igual(#ReglasDuelo.ganadoresPique(d), 0, "si se van todos, nadie gana")
end

-- ── Lag ──
do
	local d = duelo({ "ana" })
	local f = d.flechas[1]
	local margen = ReglasDuelo.margen(0.1, C)
	prueba.igual(margen, 0.1, "margen = el ping del jugador")
	prueba.igual(ReglasDuelo.margen(2, C), C.MargenLagMaximo, "con un ping enorme, el tope")
	prueba.igual(ReglasDuelo.margen(nil, C), C.MargenLagMinimo, "sin ping (IA): el mínimo")
	prueba.igual(ReglasDuelo.margen(0 / 0, C), C.MargenLagMinimo, "ping raro: el mínimo")
	-- Apretó justo a tiempo, pero el mensaje llegó 0,08 s tarde.
	prueba.igual(ReglasDuelo.responder(d, "ana", 1, f.simbolo, f.cierra + 0.08, margen, C), "acierto", "llegó tarde por el lag: vale")
	local f2 = d.flechas[2]
	prueba.igual(ReglasDuelo.responder(d, "ana", 2, f2.simbolo, f2.cierra + 0.12, margen, C), "tarde", "pasado su margen: no vale")
	-- Pedir más margen que el tope no sirve.
	local f3 = d.flechas[3]
	prueba.igual(
		ReglasDuelo.responder(d, "ana", 3, f3.simbolo, f3.cierra + C.MargenLagMaximo + 0.01, 5, C),
		"tarde",
		"el margen nunca pasa del tope"
	)
	-- Respuestas amontonadas por el lag (llegan juntas): cada una va a su
	-- flecha por el número, así que no se mezclan.
	local d2 = duelo({ "beto" })
	local t = d2.flechas[2].abre + 0.2
	prueba.igual(ReglasDuelo.responder(d2, "beto", 1, d2.flechas[1].simbolo, t, 0, C), "tarde", "la vieja ya no vale")
	prueba.igual(ReglasDuelo.responder(d2, "beto", 2, d2.flechas[2].simbolo, t, 0, C), "acierto", "pero no arruina la siguiente")
	prueba.igual(d2.participantes["beto"].respuestas[1], nil, "la tarde no cuenta como fallo")
end

-- ── Trampas ──
do
	local d = duelo({ "ana" })
	local f = d.flechas[1]
	prueba.igual(ReglasDuelo.responder(d, "ana", 1, f.simbolo, f.abre - 0.05, 0, C), "temprano", "antes de que salga: no vale")
	prueba.igual(ReglasDuelo.responder(d, "ana", 1, f.simbolo, f.abre + C.ReaccionMinima / 2, 0, C), "temprano", "reacción imposible: no vale")
	prueba.igual(d.participantes["ana"].respuestas[1], nil, "la temprana no se guarda (no es fallo)")
	prueba.igual(ReglasDuelo.responder(d, "ana", 5, d.flechas[5].simbolo, f.abre + 0.3, 0, C), "temprano", "responder una flecha futura: no vale")
	prueba.igual(ReglasDuelo.responder(d, "ana", 1, nil, f.abre + 0.3, 0, C), "invalida", "sin flecha")
	prueba.igual(ReglasDuelo.responder(d, "ana", 1, 5, f.abre + 0.3, 0, C), "invalida", "un número en vez de flecha")
	prueba.igual(ReglasDuelo.responder(d, "ana", 1, "Saltar", f.abre + 0.3, 0, C), "invalida", "flecha inventada")
	prueba.igual(ReglasDuelo.responder(d, "ana", 0, f.simbolo, f.abre + 0.3, 0, C), "invalida", "flecha 0")
	prueba.igual(ReglasDuelo.responder(d, "ana", 99, f.simbolo, f.abre + 0.3, 0, C), "invalida", "flecha 99")
	prueba.igual(ReglasDuelo.responder(d, "ana", 1.5, f.simbolo, f.abre + 0.3, 0, C), "invalida", "flecha 1,5")
	prueba.igual(ReglasDuelo.responder(d, "ana", "1", f.simbolo, f.abre + 0.3, 0, C), "invalida", "flecha en texto")
	prueba.igual(ReglasDuelo.responder(d, "nadie", 1, f.simbolo, f.abre + 0.3, 0, C), "no participa", "alguien de afuera")
	-- Mandar las 4 flechas a la vez para la misma flecha: vale la primera.
	for _, simbolo in C.Simbolos do
		ReglasDuelo.responder(d, "ana", 1, simbolo, f.abre + 0.3, 0, C)
	end
	prueba.comprobar(d.participantes["ana"].aciertos <= 1, "probar las 4: a lo sumo un acierto")
	-- Adivinar al azar todo el duelo: en promedio, un cuarto.
	local total, veces = 0, 400
	local azar = azarFijo(7)
	for _ = 1, veces do
		local e = duelo({ "x" })
		for i = 1, C.Flechas do
			local simbolo = C.Simbolos[math.floor(azar() * #C.Simbolos) + 1]
			ReglasDuelo.responder(e, "x", i, simbolo, e.flechas[i].abre + 0.2, 0, C)
		end
		total += e.participantes["x"].aciertos
	end
	local media = total / veces
	prueba.comprobar(media > C.Flechas * 0.15 and media < C.Flechas * 0.35, string.format("adivinar da un cuarto (%.2f)", media))
end

-- ── Secuencias ──
do
	local azar = azarFijo(3)
	local cuenta: { [string]: number } = {}
	for _ = 1, 500 do
		local s = ReglasDuelo.secuencia(azar, C)
		prueba.igual(#s, C.Flechas, "largo de la secuencia")
		for _, simbolo in s do
			cuenta[simbolo] = (cuenta[simbolo] or 0) + 1
		end
	end
	for _, simbolo in C.Simbolos do
		local parte = (cuenta[simbolo] or 0) / (500 * C.Flechas)
		prueba.comprobar(parte > 0.2 and parte < 0.3, simbolo .. " sale un cuarto de las veces")
	end
	prueba.igual(ReglasDuelo.secuencia(function()
		return 0.9999999
	end, C)[1], C.Simbolos[#C.Simbolos], "azar casi 1")
end

-- ── IA ──
local mediaDe: { [string]: number } = {}
for _, nombre in { "Facil", "Normal", "Dificil" } do
	local ia = C.IA[nombre]
	prueba.comprobar(ia ~= nil, "hay duelo para la IA " .. nombre)
	prueba.comprobar(ia.AciertoPrimera >= ia.AciertoUltima, nombre .. ": acierta menos las rápidas")
	prueba.comprobar(ia.ReaccionMinima >= C.ReaccionMinima, nombre .. ": no reacciona más rápido de lo permitido")
	prueba.comprobar(ia.ReaccionMinima <= ia.ReaccionMaxima, nombre .. ": reacción en orden")
	local azar = azarFijo(11)
	local total, perfectos, veces = 0, 0, 2000
	for _ = 1, veces do
		local d = duelo({ "ia" })
		for _, paso in ReglasDuelo.planIA(tiempos, ia, azar) do
			local f = d.flechas[paso.indice]
			local simbolo = if paso.acierta then f.simbolo else equivocada(f.simbolo)
			local que = ReglasDuelo.responder(d, "ia", paso.indice, simbolo, f.abre + paso.espera, ReglasDuelo.margen(nil, C), C)
			prueba.comprobar(que == "acierto" or que == "fallo", nombre .. ": la IA responde dentro de las reglas")
		end
		local a = d.participantes["ia"].aciertos
		total += a
		if a == C.Flechas then
			perfectos += 1
		end
	end
	mediaDe[nombre] = total / veces
	print(string.format("  %s: %.1f aciertos de %d, perfectos %d%%", nombre, total / veces, C.Flechas, math.floor(perfectos / veces * 100 + 0.5)))
end
prueba.comprobar(mediaDe.Facil < mediaDe.Normal and mediaDe.Normal < mediaDe.Dificil, "más difícil, más aciertos")
-- La IA difícil es difícil, pero no perfecta: una persona muy buena le puede ganar.
prueba.comprobar(mediaDe.Dificil > C.Flechas * 0.6 and mediaDe.Dificil < C.Flechas * 0.95, "difícil: fuerte pero no imbatible")
prueba.comprobar(mediaDe.Facil > C.Flechas * 0.25, "fácil: también acierta algunas")

-- ── Evento: momento y premios ──
do
	local E = C.Evento
	prueba.comprobar(E.DesdeFraccion >= 0.2 and E.HastaFraccion <= 0.8 and E.DesdeFraccion < E.HastaFraccion, "evento en la mitad de la carrera")
	local azar = azarFijo(5)
	for _ = 1, 200 do
		local m = ReglasDuelo.momentoEvento(E.DesdeFraccion, E.HastaFraccion, azar)
		prueba.comprobar(m >= E.DesdeFraccion and m <= E.HastaFraccion, "momento dentro del rango")
	end
	prueba.igual(#E.Premios, 3, "tres premios")
	for i = 2, #E.Premios do
		prueba.comprobar(E.Premios[i].VelocidadExtra < E.Premios[i - 1].VelocidadExtra, "cada premio menor que el anterior")
	end
	prueba.comprobar(math.abs(E.Aviso - 1.5) < 1e-9, "aviso de 1,5 s")
end

-- ── Premios dentro de lo que acepta el control de velocidad ──
do
	local V = ConfiguracionMulita.ValidacionVelocidad
	for _, premio in C.Evento.Premios do
		prueba.comprobar(premio.VelocidadExtra <= V.ExtraMaximoAutorizado, premio.Nombre .. ": dentro del máximo autorizado")
		prueba.comprobar(premio.Duracion > 0 and premio.Duracion <= 6, premio.Nombre .. ": dura un rato")
	end
	local P = C.Pique
	prueba.comprobar(P.Premio.VelocidadExtra > ConfiguracionMulita.Galope.Debil.VelocidadExtra, "pique: más que un galope débil")
	prueba.comprobar(P.Premio.VelocidadExtra < C.Evento.Premios[3].VelocidadExtra, "pique: menos que el súper turbo medio")
	prueba.comprobar(P.MaximoRivales >= 1 and P.MaximoRivales <= 3, "pique: hasta 3 rivales")
	prueba.comprobar(C.FactorLento > 0 and C.FactorLento < 1, "la cámara lenta frena")
end

-- ── Tramo despejado: el pique no empieza antes de un salto, una curva
-- cerrada o la meta ──
do
	local TD = C.Pique.TramoDespejado
	-- Una pista de prueba: recta de 300, curva cerrada (radio ~20), recta
	-- de 200 con un salto en el medio y vuelta al inicio.
	local puntos = {
		{ x = 0, y = 0, z = 0 },
		{ x = 300, y = 0, z = 0 },
		{ x = 320, y = 0, z = 20 },
		{ x = 320, y = 0, z = 220 },
		{ x = 320, y = 0, z = 320 },
		{ x = 0, y = 0, z = 320 },
	}
	local ruta = ReglasDuelo.armarRuta(puntos, { 4 }, TD.PendienteRampa)
	prueba.comprobar(ruta.radios[3] < TD.RadioMinimo, "la curva cerrada tiene radio chico")
	prueba.comprobar(ruta.peligro[4], "el tramo del salto es peligroso")
	prueba.comprobar(ReglasDuelo.despejado(ruta, 0, 130, TD.RadioMinimo), "al empezar la recta está despejado")
	prueba.comprobar(not ReglasDuelo.despejado(ruta, 200, 130, TD.RadioMinimo), "a 100 de la curva cerrada no")
	prueba.comprobar(not ReglasDuelo.despejado(ruta, 420, 130, TD.RadioMinimo), "antes del salto no")
	-- Dónde está: un punto al costado de la primera recta.
	prueba.cerca(ReglasDuelo.lugarEnRuta(ruta, 150, 0, 8), 150, 0.01, "lugar sobre la primera recta")
	-- Buscar el próximo: desde 200, lo próximo despejado está pasando la
	-- curva cerrada (y la ventana termina antes del salto).
	local adelante = ReglasDuelo.buscarDespejado(ruta, 200, ruta.total, 130, TD.RadioMinimo, TD.Paso)
	prueba.comprobar(adelante ~= nil, "hay un tramo despejado más adelante")
	if adelante ~= nil then
		local lugar = 200 + adelante
		prueba.comprobar(lugar > ruta.inicios[3], "el despejado está pasando la curva")
		prueba.comprobar(lugar + 130 <= ruta.inicios[4], "y termina antes del salto")
		prueba.comprobar(ReglasDuelo.despejado(ruta, lugar, 130, TD.RadioMinimo), "y de verdad está despejado")
	end
	-- La meta: en la última vuelta, si la ventana no cabe antes de la meta,
	-- no hay tramo (y el poder se devuelve).
	local meta = ReglasDuelo.lugarDeTramo(ruta, 1, 0)
	prueba.igual(meta, 0, "la meta está al principio del tramo 1")
	local hastaMeta = ReglasDuelo.distanciaAdelante(ruta, ruta.inicios[6] + 250, meta)
	prueba.comprobar(hastaMeta < 130, "en la última recta falta poco para la meta")
	prueba.igual(ReglasDuelo.buscarDespejado(ruta, ruta.inicios[6] + 250, hastaMeta, 130, TD.RadioMinimo, TD.Paso), nil, "sin tramo antes de la meta")
	-- Una rampa empinada también es peligrosa.
	local conRampa = ReglasDuelo.armarRuta({
		{ x = 0, y = 0, z = 0 },
		{ x = 100, y = 30, z = 0 },
		{ x = 400, y = 30, z = 0 },
		{ x = 400, y = 0, z = 300 },
	}, {}, TD.PendienteRampa)
	prueba.comprobar(conRampa.peligro[1], "una rampa empinada es peligrosa")
	prueba.comprobar(not conRampa.peligro[3], "una bajada suave no")
	-- Los números tienen sentido con el duelo entero en cámara lenta.
	local duracion = C.Pique.Aviso
	for _, t in ReglasDuelo.tiempos(C) do
		duracion += t + C.PausaEntreFlechas
	end
	local recorre = duracion * C.FactorLento * ConfiguracionMulita.Manejo.VelocidadMaxima
	prueba.comprobar(TD.Distancia >= recorre, "la distancia despejada alcanza para todo el pique")
end

-- ── Tramo despejado en las pistas de verdad: el pique se puede usar en
-- todas, y nunca justo antes de un salto ──
do
	local TD = C.Pique.TramoDespejado
	for _, tema in ConfiguracionPista.Pistas do
		local puntos = {}
		for _, v in tema.Puntos do
			table.insert(puntos, { x = v.X, y = v.Y, z = v.Z })
		end
		local saltos = {}
		for _, s in tema.Saltos or {} do
			table.insert(saltos, s.Tramo)
		end
		local ruta = ReglasDuelo.armarRuta(puntos, saltos, TD.PendienteRampa)
		local libres, total = 0, 0
		for lugar = 0, ruta.total, TD.Paso do
			total += 1
			if ReglasDuelo.despejado(ruta, lugar, TD.Distancia, TD.RadioMinimo) then
				libres += 1
			end
		end
		prueba.comprobar(libres / total >= 0.3, tema.Nombre .. ": al menos un 30 % de la pista sirve para un pique")
		for _, s in tema.Saltos or {} do
			local justoAntes = ruta.inicios[s.Tramo] - 20
			prueba.comprobar(not ReglasDuelo.despejado(ruta, justoAntes, TD.Distancia, TD.RadioMinimo), tema.Nombre .. ": no justo antes de un salto")
		end
	end
end

-- ── Pantalla tapada: solo al principio ──
do
	local P = C.Pique
	prueba.comprobar(P.SegundosTapado > 0 and P.SegundosTapado < P.Aviso, "se destapa antes de la primera flecha")
	prueba.comprobar(P.SegundosTapado <= 0.8, "tapa como mucho 0,6 s entera más 0,2 encogiéndose")
	local d = ReglasDuelo.nuevo({ "a", "b" }, T0, P.Aviso, flechasFijas(), C)
	prueba.comprobar(ReglasDuelo.tapado(d, T0 + 0.1, P.SegundosTapado), "recién empieza: tapado")
	prueba.comprobar(not ReglasDuelo.tapado(d, T0 + P.SegundosTapado + 0.01, P.SegundosTapado), "después: destapado")
	prueba.comprobar(not ReglasDuelo.tapado(d, d.revela, P.SegundosTapado), "al salir la primera flecha: destapado")
	prueba.comprobar(not ReglasDuelo.tapado(d, T0 - 1, P.SegundosTapado), "antes de empezar: no")
end

prueba.terminar()
