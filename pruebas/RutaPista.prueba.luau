--!strict
-- Prueba de RutaPista: seguir la línea central de un circuito (el piloto
-- automático del duelo de flechas).

local Prueba = require("./Prueba")
local RutaPista = require("../src/shared/RutaPista")

local prueba = Prueba.nueva("RutaPista")

local function cerca(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- Un cuadrado de 100 × 100, recorrido (0,0) → (100,0) → (100,100) → (0,100).
local xs = { 0, 100, 100, 0 }
local zs = { 0, 0, 100, 100 }

do -- En la recta, 20 adelante.
	local x, z, lateral = RutaPista.objetivo(xs, zs, 30, 0, 20)
	prueba.comprobar(cerca(x, 50) and cerca(z, 0), "20 adelante en la recta")
	prueba.comprobar(cerca(lateral, 0), "sobre la línea")
end
do -- Corrido 5 del centro: apunta igual a la línea.
	local x, z, lateral = RutaPista.objetivo(xs, zs, 30, 5, 20)
	prueba.comprobar(cerca(x, 50) and cerca(z, 0), "corrido, apunta a la línea")
	prueba.comprobar(cerca(lateral, 5), "a 5 de la línea")
end
do -- Dobla la esquina.
	local x, z = RutaPista.objetivo(xs, zs, 90, 0, 20)
	prueba.comprobar(cerca(x, 100) and cerca(z, 10), "dobla la esquina")
end
do -- Da la vuelta (del último punto al primero).
	local x, z = RutaPista.objetivo(xs, zs, 0, 90, 20)
	prueba.comprobar(cerca(x, 0) and cerca(z, 70), "último tramo hacia el primero")
	local x2, z2 = RutaPista.objetivo(xs, zs, 0, 10, 30)
	prueba.comprobar(cerca(x2, 20) and cerca(z2, 0), "cierra el circuito")
end
do -- Lejos de la pista (un atajo): lo dice la distancia.
	local _, _, lateral = RutaPista.objetivo(xs, zs, 50, 50, 20)
	prueba.comprobar(lateral >= 49, "en el medio del cuadrado, lejos de la línea")
end
do -- Casos raros.
	local x, z = RutaPista.objetivo({ 5 }, { 5 }, 1, 2, 20)
	prueba.comprobar(cerca(x, 1) and cerca(z, 2), "un solo punto: se queda")
	local x2, z2 = RutaPista.objetivo(xs, zs, 30, 0, 10000)
	prueba.comprobar(x2 == x2 and z2 == z2, "adelante enorme: no se rompe")
end

-- Ángulos y giro, con la convención del manejo (0 = -Z, positivo = izquierda).
prueba.comprobar(cerca(RutaPista.angulo(0, -1), 0), "adelante = 0")
prueba.comprobar(RutaPista.angulo(-1, 0) > 0, "izquierda (-X) es positivo")
prueba.igual(RutaPista.giro(0, 0, 1.5), 0, "ya va bien: no gira")
prueba.comprobar(RutaPista.giro(0, 0.3, 1.5) > 0, "el objetivo a la izquierda: gira a la izquierda")
prueba.comprobar(RutaPista.giro(0, -0.3, 1.5) < 0, "a la derecha: a la derecha")
prueba.igual(RutaPista.giro(0, 3, 1.5), 1, "giro con tope")
-- Cruzar el ±180° no da una vuelta entera.
prueba.comprobar(RutaPista.giro(3.1, -3.1, 1.5) > 0, "por el lado corto")

prueba.terminar()
