--!strict
-- Prueba de ReglasIA con la configuración real de la IA y del galope.

local Prueba = require("./Prueba")
local ReglasIA = require("../src/server/ReglasIA")
local ReglasGalope = require("../src/server/ReglasGalope")
local ConfiguracionIA = require("../.herramientas/pruebas/ConfiguracionIA")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasIA")
local Galope = ConfiguracionMulita.Galope

-- Azar con semilla fija: la prueba da siempre lo mismo.
math.randomseed(1234)
local function aleatorio(): number
	return math.random()
end

-- Ángulos y volante.
prueba.comprobar(math.abs(ReglasIA.normalizarAngulo(math.rad(350)) - math.rad(-10)) < 1e-9, "350° = -10°")
prueba.comprobar(math.abs(ReglasIA.anguloDe(0, -1)) < 1e-9, "adelante (-Z) es 0")
prueba.comprobar(ReglasIA.anguloDe(-1, 0) > 0, "izquierda (-X) es positivo")
prueba.comprobar(ReglasIA.giroHacia(0, math.rad(30), 2) > 0, "objetivo a la izquierda: gira a la izquierda")
prueba.comprobar(ReglasIA.giroHacia(0, math.rad(-30), 2) < 0, "objetivo a la derecha: gira a la derecha")
prueba.igual(ReglasIA.giroHacia(0, math.rad(170), 5), 1, "el giro no pasa de 1")
-- Cruzando el ±180°: de 179° a -179° hay que girar 2° a la izquierda, no 358°.
-- Acelerador: lo suelta para girar en una curva cerrada si ya va rápido, pero
-- casi quieta acelera igual (si no, no puede girar y queda trabada).
do
	local normal = ConfiguracionIA.Dificultades.Normal
	local paraGirar = ConfiguracionMulita.Manejo.VelocidadParaGiroCompleto
	prueba.comprobar(ReglasIA.acelera(0, math.rad(10), normal, 40, paraGirar), "curva suave rápida: acelera")
	prueba.comprobar(not ReglasIA.acelera(0, math.rad(120), normal, 40, paraGirar), "curva cerrada rápida: suelta")
	prueba.comprobar(ReglasIA.acelera(0, math.rad(120), normal, 0, paraGirar), "quieta y de costado: acelera para poder girar")
	prueba.comprobar(ReglasIA.acelera(0, math.rad(180), normal, paraGirar / 2, paraGirar), "lenta y al revés: acelera para poder girar")
end

local g = ReglasIA.giroHacia(math.rad(179), math.rad(-179), 1)
prueba.comprobar(g > 0 and g < 0.1, "giro corto al cruzar ±180°: " .. g)

-- Galope: cada dificultad acierta y falla, y la más difícil acierta más.
local tasaPerfecto: { [string]: number } = {}
for nombre, dificultad in ConfiguracionIA.Dificultades do
	local cuenta = { Perfecto = 0, Debil = 0, Perdido = 0 }
	local intentos = 4000
	for _ = 1, intentos do
		local espera = ReglasIA.esperaConfirmacion(dificultad, Galope.DuracionAnillo, Galope.TiempoMinimoConfirmacion, aleatorio)
		local resultado = if espera == math.huge then "Perdido" else ReglasGalope.clasificar(espera, Galope)
		cuenta[resultado] += 1
	end
	tasaPerfecto[nombre] = cuenta.Perfecto / intentos
	prueba.comprobar(cuenta.Perfecto > 0, nombre .. ": nunca acierta")
	prueba.comprobar(cuenta.Perdido > 0, nombre .. ": nunca falla")
	print(string.format("  %s: perfecto %.0f%%, débil %.0f%%, perdido %.0f%%", nombre,
		100 * cuenta.Perfecto / intentos, 100 * cuenta.Debil / intentos, 100 * cuenta.Perdido / intentos))
end
prueba.comprobar(tasaPerfecto.Dificil > tasaPerfecto.Normal, "difícil acierta más que normal")
prueba.comprobar(tasaPerfecto.Normal > tasaPerfecto.Facil, "normal acierta más que fácil")
prueba.comprobar(tasaPerfecto.Facil < 0.6, "fácil acierta demasiado")
prueba.comprobar(tasaPerfecto.Dificil > 0.75, "difícil acierta muy poco")

-- quiereGalopar: nunca en curva ni sin estamina; en recta, la frecuencia se
-- parece a GalopesPorSegundo.
local normal = ConfiguracionIA.Dificultades.Normal
local veces = 0
for _ = 1, 60 * 1000 do -- 1000 segundos a 60 cuadros por segundo
	if ReglasIA.quiereGalopar(true, true, 1 / 60, normal, aleatorio) then
		veces += 1
	end
	prueba.comprobar(not ReglasIA.quiereGalopar(false, true, 1 / 60, normal, aleatorio), "galopa en curva")
	prueba.comprobar(not ReglasIA.quiereGalopar(true, false, 1 / 60, normal, aleatorio), "galopa sin estamina")
end
prueba.comprobar(math.abs(veces / 1000 - normal.GalopesPorSegundo) < 0.05, "frecuencia de galope " .. veces / 1000)

-- El desvío lateral nunca saca a la IA de la pista (ancho 40: ±20 del centro,
-- y la mulita mide 3 de ancho).
for _, dificultad in ConfiguracionIA.Dificultades do
	for _ = 1, 1000 do
		prueba.comprobar(math.abs(ReglasIA.desvioLateral(dificultad, aleatorio)) <= 15, "desvío lateral fuera de la pista")
	end
end

-- Espera antes de usar un poder: dentro del rango, y la difícil lo usa antes.
for nombre, dificultad in ConfiguracionIA.Dificultades do
	for _ = 1, 500 do
		local espera = ReglasIA.esperaPoder(dificultad, aleatorio)
		prueba.comprobar(espera >= dificultad.EsperaPoderMinima and espera <= dificultad.EsperaPoderMaxima, nombre .. ": espera de poder fuera de rango")
	end
end
local D = ConfiguracionIA.Dificultades
prueba.comprobar(D.Dificil.EsperaPoderMaxima <= D.Facil.EsperaPoderMaxima, "la difícil usa los poderes antes")

prueba.terminar()
