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
-- Mezclar los nombres: no se pierde ni se repite ninguno, la lista original
-- no cambia y cada nombre cae en cada lugar más o menos igual de seguido.
local nombres = ConfiguracionIA.Nombres
local vecesEnLugar: { [string]: { number } } = {}
for _, n in nombres do
	vecesEnLugar[n] = table.create(#nombres, 0)
end
local VECES = 8000
for _ = 1, VECES do
	local mezcla = ReglasIA.mezclar(nombres, aleatorio)
	local vistos: { [string]: boolean } = {}
	for lugar, n in mezcla do
		vistos[n] = true
		vecesEnLugar[n][lugar] += 1
	end
	local cuenta = 0
	for _ in vistos do
		cuenta += 1
	end
	prueba.igual(cuenta, #nombres, "mezclar no pierde ni repite nombres")
end
prueba.igual(nombres[3], "Chispa", "la lista original no cambia")
local esperado = VECES / #nombres
for n, veces in vecesEnLugar do
	for lugar, v in veces do
		prueba.comprobar(math.abs(v - esperado) < esperado * 0.15, string.format("%s en el lugar %d: %d veces (se esperan ~%d)", n, lugar, v, esperado))
	end
end
-- Con un azar que siempre da casi 1 no se sale de la lista.
prueba.igual(#ReglasIA.mezclar({ "a", "b", "c" }, function() return 0.9999999 end), 3, "azar casi 1")

-- Personalidades: cada nombre tiene una (o maneja tal cual), los cambios son
-- chicos y cada una tiene al menos una ventaja y una contra (salvo la
-- "pareja", que no cambia nada). "Mejor" depende del campo: más alto es mejor
-- para la anticipación, el giro, los galopes y soltar el acelerador más tarde;
-- más bajo, para el zigzag, los errores, los fallos y la espera de poderes.
local MAS_ES_MEJOR: { [string]: boolean } = {
	DistanciaCambioPunto = true,
	GananciaGiro = true,
	AnguloSoltarAcelerador = true,
	GalopesPorSegundo = true,
	DesvioLateral = false,
	ErrorGalope = false,
	ProbabilidadFallo = false,
	EsperaPoder = false,
}
for _, nombre in ConfiguracionIA.Nombres do
	local p = ConfiguracionIA.Personalidades[nombre]
	prueba.comprobar(p ~= nil, nombre .. " tiene personalidad")
	if p == nil then
		continue
	end
	local ventajas, contras = 0, 0
	for campo, valor in p :: any do
		if campo == "Estilo" then
			continue
		end
		prueba.comprobar(MAS_ES_MEJOR[campo] ~= nil, nombre .. ": campo conocido " .. tostring(campo))
		prueba.comprobar(valor >= 0.5 and valor <= 1.6, string.format("%s: %s = %.2f es un cambio chico", nombre, campo, valor))
		local mejora = if MAS_ES_MEJOR[campo] then valor > 1 else valor < 1
		if valor ~= 1 then
			if mejora then
				ventajas += 1
			else
				contras += 1
			end
		end
	end
	if p.Estilo ~= "pareja" then
		prueba.comprobar(ventajas >= 1 and contras >= 1, nombre .. " tiene una ventaja y una contra")
	end
	-- Aplicada a cada dificultad, todo sigue siendo válido.
	for nombreD, d in ConfiguracionIA.Dificultades do
		local c = ReglasIA.conPersonalidad(d, p)
		prueba.comprobar(c.ProbabilidadFallo >= 0 and c.ProbabilidadFallo <= 1, nombre .. "/" .. nombreD .. ": fallo entre 0 y 1")
		prueba.comprobar(c.EsperaPoderMinima <= c.EsperaPoderMaxima, nombre .. "/" .. nombreD .. ": esperas en orden")
		prueba.comprobar(c.GalopesPorSegundo > 0 and c.GananciaGiro > 0, nombre .. "/" .. nombreD .. ": números positivos")
	end
end
do
	local d = ConfiguracionIA.Dificultades.Normal
	local igual = ReglasIA.conPersonalidad(d, nil)
	prueba.igual(igual.GalopesPorSegundo, d.GalopesPorSegundo, "sin personalidad no cambia")
	prueba.comprobar(igual ~= (d :: any), "devuelve una tabla nueva")
	local c = ReglasIA.conPersonalidad(d, { Estilo = "x", GalopesPorSegundo = 2, EsperaPoder = 0.5, ProbabilidadFallo = 100 })
	prueba.igual(c.GalopesPorSegundo, d.GalopesPorSegundo * 2, "multiplica")
	prueba.igual(c.EsperaPoderMaxima, d.EsperaPoderMaxima * 0.5, "EsperaPoder multiplica las dos esperas")
	prueba.igual(c.ProbabilidadFallo, 1, "el fallo no pasa de 1")
	prueba.igual(c.ErrorGalope, d.ErrorGalope, "lo que no está queda igual")
end

local D = ConfiguracionIA.Dificultades
prueba.comprobar(D.Dificil.EsperaPoderMaxima <= D.Facil.EsperaPoderMaxima, "la difícil usa los poderes antes")

-- ── Varilla: las 3 cargas ──
do
	local V = ConfiguracionIA.Varilla
	prueba.comprobar(not ReglasIA.quiereSoltarCarga(0.1, 10, V), "nunca dos cargas juntas")
	prueba.comprobar(ReglasIA.quiereSoltarCarga(V.EsperaMinima, 10, V), "con un rival detrás, la suelta")
	prueba.comprobar(not ReglasIA.quiereSoltarCarga(V.EsperaMinima, V.DistanciaRival + 1, V), "con el rival lejos, espera")
	prueba.comprobar(not ReglasIA.quiereSoltarCarga(V.EsperaMinima, nil, V), "sin nadie detrás, espera")
	prueba.comprobar(ReglasIA.quiereSoltarCarga(V.EsperaMaxima, nil, V), "pero no la guarda para siempre")
	-- Simulación: con un rival siempre detrás, las 3 cargas salen en pocos
	-- segundos y separadas.
	local cargas, desde, tiempo, horas = 3, 0, 0, {}
	while cargas > 0 and tiempo < 30 do
		tiempo += 0.1
		desde += 0.1
		if ReglasIA.quiereSoltarCarga(desde, 20, V) then
			cargas -= 1
			desde = 0
			table.insert(horas, tiempo)
		end
	end
	prueba.igual(cargas, 0, "usa las 3 cargas")
	prueba.comprobar(horas[3] - horas[1] >= 2 * V.EsperaMinima - 1e-9, "separadas entre sí")
	prueba.comprobar(tiempo <= 3 * V.EsperaMaxima, "y sin tardar de más")
end

-- ── Esquivar el peñón: hacia el lado contrario ──
-- Camino hacia -Z (dx, dz = 0, -1): la derecha es (1, 0).
prueba.igual(ReglasIA.ladoEsquive(2, 0, 0, 10, 0, -1), 1, "el peñón viene por la izquierda: a la derecha")
prueba.igual(ReglasIA.ladoEsquive(-2, 0, 0, 10, 0, -1), -1, "viene por la derecha: a la izquierda")
prueba.igual(ReglasIA.ladoEsquive(0, 0, 0, 10, 0, -1), 1, "justo por el medio: a la derecha")

-- Líneas del Óvalo: con un rival adelante va por arriba (si sale el azar);
-- sin rival, cualquiera de las tres; sin líneas, al centro.
do
	local lineas = { -12, 0, 11 }
	prueba.igual(ReglasIA.elegirLinea(lineas, true, 0.75, function() return 0.1 end), 11, "con rival adelante pasa por arriba")
	prueba.igual(ReglasIA.elegirLinea(lineas, false, 0.75, function() return 0 end), -12, "sin rival, puede ir abajo")
	prueba.igual(ReglasIA.elegirLinea(lineas, false, 0.75, function() return 0.999 end), 11, "sin rival, puede ir arriba")
	prueba.igual(ReglasIA.elegirLinea({}, false, 0.75, function() return 0.5 end), 0, "sin líneas, al centro")
	local usadas: { [number]: boolean } = {}
	local semilla = 3
	for _ = 1, 300 do
		usadas[ReglasIA.elegirLinea(lineas, false, 0.75, function()
			semilla = (semilla * 1103515245 + 12345) % 2147483648
			return semilla / 2147483648
		end)] = true
	end
	prueba.comprobar(usadas[-12] and usadas[0] and usadas[11], "las IA usan las tres líneas")
end

prueba.terminar()
