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

-- Proyectar y volver: carril (lateral) en recta, en curva y al borde.
do
	prueba.comprobar(cerca(RutaPista.largo(xs, zs), 400), "el cuadrado mide 400")
	-- (0,0) → (100,0): la izquierda de quien va hacia +X es -Z.
	local s, lateral = RutaPista.proyectar(xs, zs, 30, -5)
	prueba.comprobar(cerca(s, 30) and cerca(lateral, 5), "recta: 30 recorridos, 5 a la izquierda")
	local _, derecha = RutaPista.proyectar(xs, zs, 30, 5)
	prueba.comprobar(cerca(derecha, -5), "recta: a la derecha es negativo")
	-- Ida y vuelta: el punto de (s, lateral) se proyecta en lo mismo.
	for _, caso in { { 30, 5 }, { 150, -8 }, { 250, 12 }, { 370, -8 } } do
		local px, pz = RutaPista.punto(xs, zs, caso[1], caso[2])
		local s2, l2 = RutaPista.proyectar(xs, zs, px, pz)
		prueba.comprobar(math.abs(s2 - caso[1]) < 1e-6 and math.abs(l2 - caso[2]) < 1e-6, "ida y vuelta en s=" .. caso[1])
	end
	-- En la curva (segundo tramo, hacia +Z), el mismo carril sigue siendo
	-- el mismo lateral: la izquierda ahora es +X.
	local _, enCurva = RutaPista.proyectar(xs, zs, 105, 50)
	prueba.comprobar(cerca(enCurva, 5), "tras doblar, el mismo carril da el mismo lateral")
	-- Da la vuelta.
	local x1, z1 = RutaPista.punto(xs, zs, 430, 0)
	prueba.comprobar(cerca(x1, 30) and cerca(z1, 0), "s más largo que la vuelta: da la vuelta")
end

prueba.terminar()
