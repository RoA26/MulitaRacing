--!strict
-- Prueba de ReglasVive200 con los números reales.

local Prueba = require("./Prueba")
local ReglasVive200 = require("../src/server/ReglasVive200")
local ConfiguracionPoderes = require("../.herramientas/pruebas/ConfiguracionPoderes")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasVive200")
local V = ConfiguracionPoderes.Vive200
local G = ConfiguracionMulita.Galope
local tope = #V.Niveles

-- Racha: cada perfecto sube un nivel, con su turbo.
local nivel = 0
for esperado = 1, tope do
	nivel = ReglasVive200.nivelSiguiente(nivel, "Perfecto", V)
	prueba.igual(nivel, esperado, "racha: perfecto " .. esperado)
end
prueba.igual(ReglasVive200.turboDe(1, V), 30, "el primero da +30")
prueba.igual(ReglasVive200.turboDe(tope, V), V.Niveles[tope], "el tope da el último nivel")
for i = 2, tope do
	prueba.comprobar(V.Niveles[i] > V.Niveles[i - 1], "cada nivel es más rápido que el anterior (" .. i .. ")")
end
prueba.igual(ReglasVive200.turboDe(0, V), 0, "el nivel 0 no tiene turbo propio")

-- Tope: más perfectos no pasan de ahí.
prueba.igual(ReglasVive200.nivelSiguiente(tope, "Perfecto", V), tope, "el tope no se pasa")
prueba.igual(ReglasVive200.turboDe(tope + 3, V), V.Niveles[tope], "por las dudas, nunca más que el tope")

-- Fallo: débil o perdido vuelven a 0, y se puede empezar otra racha.
prueba.igual(ReglasVive200.nivelSiguiente(4, "Debil", V), 0, "un débil vuelve a 0")
prueba.igual(ReglasVive200.nivelSiguiente(4, "Perdido", V), 0, "un perdido vuelve a 0")
prueba.igual(ReglasVive200.nivelSiguiente(0, "Perfecto", V), 1, "tras el fallo, otra racha")

-- Un débil nunca baja un turbo más fuerte que siga andando.
local ahora = 10
local e, f = ReglasVive200.combinar(60, ahora + 1, G.Debil.VelocidadExtra, ahora + G.Debil.Duracion, ahora)
prueba.igual(e, 60, "el débil no baja un +60 que sigue")
prueba.igual(f, ahora + 1, "y el +60 termina cuando le tocaba")
e = ReglasVive200.combinar(60, ahora - 0.1, G.Debil.VelocidadExtra, ahora + 1, ahora)
prueba.igual(e, G.Debil.VelocidadExtra, "si el fuerte ya terminó, queda el débil")
e, f = ReglasVive200.combinar(30, ahora + 0.5, 38, ahora + V.DuracionTurbo, ahora)
prueba.igual(e, 38, "el siguiente nivel reemplaza al anterior")
prueba.igual(f, ahora + V.DuracionTurbo, "y dura entero")

-- Final del tiempo y GO BEYOND en la mitad.
prueba.comprobar(ReglasVive200.activo(16, nil, 15.9), "activo hasta el final")
prueba.comprobar(not ReglasVive200.activo(16, nil, 16), "al terminar el tiempo, se acaba (aunque haya racha)")
prueba.comprobar(not ReglasVive200.activo(16, 3, 13), "en pausa (GO BEYOND) no cuenta como activo")
-- Al volver de la pausa se recupera lo que quedaba: 3 s desde que vuelve.
local vuelve = 25
prueba.comprobar(ReglasVive200.activo(vuelve + 3, nil, vuelve + 2.9), "tras GO BEYOND sigue los 3 s que quedaban")

-- La racha que termina con el tiempo: los anillos que se abren después
-- del final no cuentan.
local todos: { string } = {}
for _ = 1, 10 do
	table.insert(todos, "Perfecto")
end
local perfecto = ReglasVive200.studsGanados(todos, G.DuracionAnillo, V, G.Debil.VelocidadExtra, G.Debil.Duracion)
local seis = ReglasVive200.studsGanados({ "Perfecto", "Perfecto", "Perfecto", "Perfecto", "Perfecto", "Perfecto" }, G.DuracionAnillo, V, G.Debil.VelocidadExtra, G.Debil.Duracion)
prueba.igual(perfecto, seis, "solo cuentan los anillos abiertos mientras dura")

-- Equilibrio: cuánto se gana (segundos, a la velocidad máxima normal).
local base = ConfiguracionMulita.Manejo.VelocidadMaxima
local medias = ReglasVive200.studsGanados({ "Perfecto", "Perfecto", "Debil", "Perfecto", "Perdido", "Perfecto" }, G.DuracionAnillo, V, G.Debil.VelocidadExtra, G.Debil.Duracion)
local maxSpeed = ConfiguracionPoderes.MaxSpeed.Extra * ConfiguracionPoderes.MaxSpeed.Duracion
print(string.format("Vive200 perfecto: %.1f s; a medias: %.1f s; MaxSpeed: %.1f s", perfecto / base, medias / base, maxSpeed / base))
prueba.comprobar(perfecto / base <= 7, "un Vive200 perfecto no saca más de 7 segundos")
prueba.comprobar(perfecto > medias and medias > maxSpeed * 0.5, "perfecto > a medias, y a medias vale la pena")

prueba.terminar()
