--!strict
-- Prueba de ReglasTripleAcierto con la configuración real: cada prueba más
-- difícil, la zona siempre alcanzable, aciertos y fallos, fallar no corta,
-- lag y trampas con la hora, premios e IA.

local Prueba = require("./Prueba")
local Reglas = require("../src/server/ReglasTripleAcierto")
local ConfiguracionPoderes = require("../.herramientas/pruebas/ConfiguracionPoderes")
local ConfiguracionDuelo = require("../.herramientas/pruebas/ConfiguracionDuelo")

local prueba = Prueba.nueva("ReglasTripleAcierto")
local C = (ConfiguracionPoderes :: any).MaxSpeed
local T0 = 500

local function azarFijo(semilla: number): () -> number
	local x = semilla
	return function()
		x = (x * 1103515245 + 12345) % 2147483648
		return x / 2147483648
	end
end

-- ── La configuración ──
prueba.igual(#C.Pruebas, 3, "no son 3 pruebas")
for i = 2, #C.Pruebas do
	local antes, ahora = C.Pruebas[i - 1], C.Pruebas[i]
	prueba.comprobar(ahora.Ancho < antes.Ancho, "la zona de la prueba " .. i .. " no es más chica")
	prueba.comprobar(ahora.Velocidad > antes.Velocidad, "la aguja de la prueba " .. i .. " no es más rápida")
end
-- La zona entera cae dentro de la primera vuelta, y nunca encima del arranque.
prueba.comprobar(C.CentroDesde - C.Pruebas[1].Ancho / 2 > 10, "la zona puede tocar el arranque de la aguja")
prueba.comprobar(C.CentroHasta + C.Pruebas[1].Ancho / 2 < 350, "la zona puede cruzar el arranque de la aguja")
for i, p in C.Pruebas do
	prueba.comprobar(p.Vueltas >= 1, "la prueba " .. i .. " no da ni una vuelta")
end
-- La tercera exige reflejos: la aguja pasa por la zona en menos de 0,05 s.
local tercera = C.Pruebas[3]
prueba.comprobar(tercera.Ancho / tercera.Velocidad < 0.05, "la tercera prueba no exige reflejos extremos")
prueba.comprobar(C.Pruebas[1].Ancho / C.Pruebas[1].Velocidad > 0.25, "la primera prueba es demasiado difícil")
-- Más aciertos, más turbo; el mayor no supera al premio del evento de duelo.
for i = 2, #C.Premios do
	prueba.comprobar(C.Premios[i].Extra > C.Premios[i - 1].Extra, "el premio " .. i .. " no da más velocidad")
	prueba.comprobar(C.Premios[i].Duracion >= C.Premios[i - 1].Duracion, "el premio " .. i .. " dura menos")
end
prueba.comprobar(C.Premios[#C.Premios].Extra <= ConfiguracionDuelo.Evento.Premios[1].VelocidadExtra,
	"el triple acierto da más que el mejor premio del duelo")
-- La IA acierta menos en las pruebas más difíciles, y más con más dificultad.
for _, nombre in { "Facil", "Normal", "Dificil" } do
	local p = C.IA[nombre]
	prueba.comprobar(p ~= nil and #p == 3, "falta la IA " .. nombre)
	prueba.comprobar(p[1] > p[2] and p[2] > p[3], nombre .. ": no acierta menos en las difíciles")
end
for i = 1, 3 do
	prueba.comprobar(C.IA.Facil[i] < C.IA.Normal[i] and C.IA.Normal[i] < C.IA.Dificil[i], "IA prueba " .. i .. " no sube con la dificultad")
end

-- ── Armar ──
local e = Reglas.nuevo(T0, azarFijo(3), C)
prueba.igual(#e.pruebas, 3, "no armó 3 pruebas")
prueba.cerca(e.pruebas[1].abre, T0 + C.Aviso, 1e-9, "la primera no abre tras el aviso")
for i = 2, 3 do
	prueba.cerca(e.pruebas[i].abre, e.pruebas[i - 1].cierra + C.Pausa, 1e-9, "la prueba " .. i .. " no sigue a la anterior")
end
prueba.cerca(e.termina, e.pruebas[3].cierra, 1e-9, "no termina con la tercera")
-- Las tres pruebas juntas duran poco (se sigue manejando, pero no eterno).
prueba.comprobar(e.termina - T0 < 6, "las tres pruebas duran demasiado: " .. (e.termina - T0))
for i, p in e.pruebas do
	prueba.comprobar(p.centro >= C.CentroDesde and p.centro <= C.CentroHasta, "zona fuera de rango en la prueba " .. i)
	-- La aguja llega al centro antes de que cierre.
	prueba.comprobar(Reglas.momentoIA(p) < p.cierra, "la aguja no llega a la zona en la prueba " .. i)
end

-- ── Ángulo y zona ──
local p1 = e.pruebas[1]
prueba.cerca(Reglas.angulo(p1, p1.abre - 1), 0, 1e-9, "la aguja se mueve antes de abrir")
prueba.cerca(Reglas.angulo(p1, p1.abre + 0.5), (0.5 * p1.velocidad) % 360, 1e-9, "ángulo mal calculado")
prueba.comprobar(Reglas.enZona(p1, p1.centro), "el centro no está en la zona")
prueba.comprobar(Reglas.enZona(p1, p1.centro + p1.ancho / 2 - 0.01), "el borde no está en la zona")
prueba.comprobar(not Reglas.enZona(p1, p1.centro + p1.ancho / 2 + 0.5), "fuera del borde cuenta")
-- Una zona que cruza el 0.
local cruzada = { abre = 0, cierra = 2, centro = 355, ancho = 20, velocidad = 100, resultado = nil }
prueba.comprobar(Reglas.enZona(cruzada, 3) and Reglas.enZona(cruzada, 350), "una zona que cruza el 0 falla")

-- ── Responder: acierto, fallo y fallar no corta ──
local margen = C.MargenLagMinimo
local function tocarEnCentro(est, i: number, atraso: number): string?
	local p = est.pruebas[i]
	local hora = Reglas.momentoIA(p)
	local _, que = Reglas.responder(est, hora, hora + atraso, margen + atraso, C)
	return que
end
local r = Reglas.nuevo(T0, azarFijo(7), C)
prueba.igual(tocarEnCentro(r, 1, 0), "acierto", "tocar en el centro no acierta")
-- Fallo en la segunda: tocar media vuelta después del centro.
local p2 = r.pruebas[2]
local horaMala = math.min(Reglas.momentoIA(p2) + 180 / p2.velocidad, p2.cierra)
if Reglas.enZona(p2, Reglas.angulo(p2, horaMala)) then
	horaMala = p2.abre + 0.001
end
local i2, que2 = Reglas.responder(r, horaMala, horaMala, margen, C)
prueba.igual(i2, 2, "no juzgó la prueba 2")
prueba.igual(que2, "fallo", "tocar lejos de la zona no falla")
-- Un segundo toque en la misma prueba no cambia nada.
local i2b = Reglas.responder(r, Reglas.momentoIA(p2), Reglas.momentoIA(p2), margen, C)
prueba.igual(i2b, nil, "un segundo toque en la misma prueba cuenta")
prueba.igual(tocarEnCentro(r, 3, 0), "acierto", "después de un fallo la tercera no se juega")
prueba.igual(Reglas.aciertos(r), 2, "no cuenta 2 aciertos")
-- Tocar entre pruebas (en la pausa) no hace nada. MaxSpeed no tiene pausa:
-- una prueba empieza justo cuando cierra la anterior, y un toque en ese
-- borde cuenta para una de las dos (nunca se pierde).
if C.Pausa > 0 then
	local enPausa = r.pruebas[1].cierra + C.Pausa / 2
	prueba.igual((Reglas.responder(Reglas.nuevo(T0, azarFijo(7), C), enPausa, enPausa, margen, C)), nil, "tocar en la pausa cuenta")
else
	local borde = r.pruebas[1].cierra
	prueba.comprobar((Reglas.responder(Reglas.nuevo(T0, azarFijo(7), C), borde, borde, margen, C)) ~= nil, "sin pausa, un toque en el borde se pierde")
end

-- ── Lag ──
-- Con 0,12 s de lag (dentro del margen), el toque se juzga donde estaba la
-- aguja cuando apretó: acierta.
local l = Reglas.nuevo(T0, azarFijo(11), C)
for i = 1, 3 do
	prueba.igual(tocarEnCentro(l, i, 0.12), "acierto", "con lag de 0,12 s no acierta la prueba " .. i)
end
-- Trampa: decir que apretó mucho antes no sirve (se recorta al margen).
local t = Reglas.nuevo(T0, azarFijo(11), C)
local pt = t.pruebas[3]
local llega = Reglas.momentoIA(pt) + 0.5
local _, queTrampa = Reglas.responder(t, Reglas.momentoIA(pt), llega, 5, C)
local anguloRecortado = Reglas.angulo(pt, llega - C.MargenLagMaximo)
prueba.igual(queTrampa == "acierto", Reglas.enZona(pt, anguloRecortado), "la hora vieja no se recortó al margen máximo")
-- Trampa: una hora del futuro se toma como "ahora".
local f = Reglas.nuevo(T0, azarFijo(11), C)
local pf = f.pruebas[1]
local antes = pf.abre + 0.01
local _, queFuturo = Reglas.responder(f, Reglas.momentoIA(pf), antes, margen, C)
prueba.igual(queFuturo, if Reglas.enZona(pf, Reglas.angulo(pf, antes)) then "acierto" else "fallo", "una hora del futuro se aceptó")
-- Una hora que no es número se toma como "ahora".
local n = Reglas.nuevo(T0, azarFijo(11), C)
local i3 = Reglas.responder(n, "hola", n.pruebas[1].abre + 0.1, margen, C)
prueba.igual(i3, 1, "una hora rara rompió el toque")
prueba.cerca(Reglas.margen(nil, C), C.MargenLagMinimo, 1e-9, "margen sin ping")
prueba.cerca(Reglas.margen(3, C), C.MargenLagMaximo, 1e-9, "el margen no tiene tope")

-- ── Sin tocar: todas fallan al cerrar ──
local s = Reglas.nuevo(T0, azarFijo(5), C)
prueba.igual(#Reglas.cerrarVencidas(s, s.pruebas[1].cierra, C), 0, "cerró antes del margen")
prueba.igual(#Reglas.cerrarVencidas(s, s.termina + 1, C), 3, "no cerró las 3 sin tocar")
prueba.comprobar(Reglas.terminado(s, s.termina + 1, C), "no terminó")
prueba.comprobar(not Reglas.terminado(s, s.termina, C), "terminó sin esperar el margen")
prueba.igual(Reglas.aciertos(s), 0, "sin tocar tiene aciertos")

-- ── Premios ──
prueba.igual(Reglas.premio(0, C), nil, "con 0 aciertos hay premio")
for a = 1, 3 do
	prueba.igual(Reglas.premio(a, C), C.Premios[a], "premio mal elegido con " .. a)
end

-- ── IA ──
local function promedio(dificultad: string): { number }
	local azar = azarFijo(42)
	local cuenta = { 0, 0, 0 }
	for _ = 1, 4000 do
		for i, acierta in Reglas.planIA(dificultad, azar, C) do
			if acierta then
				cuenta[i] += 1
			end
		end
	end
	return { cuenta[1] / 4000, cuenta[2] / 4000, cuenta[3] / 4000 }
end
for _, nombre in { "Facil", "Normal", "Dificil" } do
	local medio = promedio(nombre)
	for i = 1, 3 do
		prueba.cerca(medio[i], C.IA[nombre][i], 0.04, nombre .. ": la IA no acierta lo que dice la configuración en la prueba " .. i)
	end
end
-- Una IA que acierta, acierta de verdad al tocar en su momento.
local ia = Reglas.nuevo(T0, azarFijo(9), C)
for i = 1, 3 do
	local hora = Reglas.momentoIA(ia.pruebas[i])
	local _, que = Reglas.responder(ia, hora, hora, 0, C)
	prueba.igual(que, "acierto", "el momento de la IA no acierta en la prueba " .. i)
end

prueba.terminar()
