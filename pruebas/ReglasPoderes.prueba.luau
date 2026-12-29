--!strict
-- Prueba de ReglasPoderes con la configuración real de los poderes.

local Prueba = require("./Prueba")
local ReglasPoderes = require("../src/server/ReglasPoderes")
local ConfiguracionPoderes = require("../.herramientas/pruebas/ConfiguracionPoderes")
local ConfiguracionPista = require("../.herramientas/pruebas/ConfiguracionPista")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasPoderes")
local Lista = ConfiguracionPoderes.Lista
local Pesos = ConfiguracionPoderes.Pesos
local GRAVEDAD = 196.2 -- Workspace.Gravity por defecto

math.randomseed(99)
local function aleatorio(): number
	return math.random()
end

-- Grupos.
prueba.igual(ReglasPoderes.grupo(1, 8), "Adelante", "1º de 8")
prueba.igual(ReglasPoderes.grupo(8, 8), "Atras", "8º de 8")
prueba.igual(ReglasPoderes.grupo(4, 8), "Medio", "4º de 8")
prueba.igual(ReglasPoderes.grupo(1, 1), "Medio", "solo")
prueba.igual(ReglasPoderes.grupo(1, 2), "Adelante", "1º de 2")
prueba.igual(ReglasPoderes.grupo(2, 2), "Atras", "2º de 2")

-- Cada grupo tiene peso para todos los poderes, y ninguno negativo.
for nombreGrupo, grupo in Pesos :: any do
	for _, nombre in Lista do
		local peso = grupo[nombre]
		prueba.comprobar(peso ~= nil and peso >= 0, nombreGrupo .. ": peso de " .. nombre)
	end
end

-- Elegir: siempre devuelve un poder de la lista, para cualquier posición y total.
local validos: { [string]: boolean } = {}
for _, nombre in Lista do
	validos[nombre] = true
end
for total = 1, 8 do
	for posicion = 1, total do
		for _ = 1, 50 do
			local poder = ReglasPoderes.elegir(posicion, total, Lista, Pesos, aleatorio)
			prueba.comprobar(validos[poder] == true, "poder inválido " .. poder)
		end
	end
end
-- Con el azar en los bordes (0 y casi 1) también.
prueba.comprobar(validos[ReglasPoderes.elegir(1, 8, Lista, Pesos, function() return 0 end)] == true, "azar 0")
prueba.comprobar(validos[ReglasPoderes.elegir(1, 8, Lista, Pesos, function() return 0.9999999 end)] == true, "azar casi 1")

-- Equilibrio: quien va atrás recibe los poderes fuertes más seguido que el
-- del medio, y este más que el primero.
local fuertes: { [string]: boolean } = {}
for _, nombre in ConfiguracionPoderes.Fuertes do
	fuertes[nombre] = true
	prueba.comprobar(validos[nombre] == true, "poder fuerte que no está en la lista: " .. nombre)
end
local function chanceFuertes(posicion: number): number
	local buenos = 0
	local veces = 20000
	for _ = 1, veces do
		if fuertes[ReglasPoderes.elegir(posicion, 8, Lista, Pesos, aleatorio)] then
			buenos += 1
		end
	end
	return buenos / veces
end
local primero, medio, ultimo = chanceFuertes(1), chanceFuertes(4), chanceFuertes(8)
print(string.format("  poderes fuertes: 1º %.0f%%, 4º %.0f%%, 8º %.0f%%", primero * 100, medio * 100, ultimo * 100))
prueba.comprobar(ultimo > medio and medio > primero, "los de atrás reciben más poderes fuertes")
prueba.comprobar(ultimo >= 2 * primero, "el último recibe al menos el doble de fuertes que el primero")

-- Objetivos.
prueba.igual(ReglasPoderes.objetivoPulgas(5, 8), 1, "pulgas del 5º van al 1º")
prueba.igual(ReglasPoderes.objetivoPulgas(1, 8), 2, "pulgas del 1º van al 2º")
prueba.igual(ReglasPoderes.objetivoPulgas(1, 1), nil, "pulgas solo")
prueba.igual(ReglasPoderes.objetivoBatazo(1), nil, "batazo del 1º: no hay nadie adelante")
prueba.igual(ReglasPoderes.objetivoBatazo(2), 1, "batazo del 2º va al 1º")
prueba.igual(ReglasPoderes.objetivoBatazo(8), 7, "batazo del 8º va al 7º")
-- Nadie se golpea a sí mismo.
for total = 1, 8 do
	for posicion = 1, total do
		prueba.comprobar(ReglasPoderes.objetivoPulgas(posicion, total) ~= posicion, "pulgas a sí mismo")
		prueba.comprobar(ReglasPoderes.objetivoBatazo(posicion) ~= posicion, "batazo a sí mismo")
	end
end

-- Rebuzno: dentro del radio empuja hacia afuera; fuera, nada.
local R = ConfiguracionPoderes.Rebuzno
local vx, vy, vz = ReglasPoderes.empujeRebuzno(10, 0, R.Radio, R.Fuerza, R.Arriba)
prueba.comprobar(vx ~= nil and vx > 0 and vz == 0 and vy == R.Arriba, "rebuzno empuja hacia afuera")
prueba.igual((ReglasPoderes.empujeRebuzno(R.Radio + 1, 0, R.Radio, R.Fuerza, R.Arriba)), nil, "fuera del radio")
local x0 = ReglasPoderes.empujeRebuzno(0, 0, R.Radio, R.Fuerza, R.Arriba)
prueba.comprobar(x0 ~= nil, "justo encima también empuja")

-- Los golpes que mandan a volar: frenan (la velocidad horizontal queda
-- menor, sin darla vuelta) y lanzan hacia arriba.
local GOLPES = {
	Penon = ConfiguracionPoderes.Penon,
	Batazo = ConfiguracionPoderes.Batazo,
	Varilla = ConfiguracionPoderes.Varilla,
	Johnatan = ConfiguracionPoderes.Johnatan,
	Tapa = ConfiguracionPoderes.Tapa,
}
for nombre, C in GOLPES do
	local gx, gy, gz = ReglasPoderes.golpe(0, -45, C.Frenado, C.Arriba)
	prueba.comprobar(gx == 0 and gy == C.Arriba, nombre .. ": la manda hacia arriba")
	prueba.comprobar(-45 + gz < 0 and -45 + gz > -45, nombre .. ": sigue para adelante, más lenta")
	-- Vuelo exagerado, pero el control vuelve rápido (tanda 20: golpes con peso).
	prueba.comprobar(C.SinControl <= 0.8, nombre .. ": devuelve el control pronto")
end
-- Aunque la configuración se pase, el frenado queda entre 0 y 1.
local _, _, raro = ReglasPoderes.golpe(0, -60, 3, 50)
prueba.comprobar(-60 + raro <= 0, "un frenado raro no la da vuelta")

-- Saltos (globo y herradura) por debajo de la altura de los checkpoints: si no,
-- se podría saltar un checkpoint sin que cuente. Se suma el alto de la mulita.
local altoMulita = ConfiguracionMulita.Apariencia.Tamano.Y
local saltos: { [string]: number } = { Globo = ConfiguracionPoderes.Globo.Arriba, Rebuzno = R.Arriba }
for nombre, C in GOLPES do
	saltos[nombre] = C.Arriba
end
for nombre, arriba in saltos do
	local altura = ReglasPoderes.alturaSalto(arriba, GRAVEDAD) + altoMulita
	prueba.comprobar(altura < ConfiguracionPista.AlturaCheckpoint, string.format("%s salta %.1f studs", nombre, altura))
	-- Y por debajo de la barrera invisible de los muros: si no, sale de la pista.
	prueba.comprobar(altura < ConfiguracionPista.AlturaBarrera, string.format("%s no pasa la barrera de los muros", nombre))
end

-- Ningún golpe pasa el tope de una autorización (si no, la validación podría
-- castigar al golpeado). Peor caso: la víctima va con turbo perfecto.
local tope = ConfiguracionMulita.ValidacionVelocidad.ExtraMaximoAutorizado
local velocidadConTurbo = ConfiguracionMulita.Manejo.VelocidadMaxima + ConfiguracionMulita.Galope.Perfecto.VelocidadExtra
local function largo(a: number, b: number, c: number): number
	return math.sqrt(a * a + b * b + c * c)
end
local rx, ry, rz = ReglasPoderes.empujeRebuzno(1, 0, R.Radio, R.Fuerza, R.Arriba)
prueba.comprobar(largo(rx or 0, ry, rz) <= tope, "rebuzno dentro del tope")
for nombre, C in GOLPES do
	prueba.comprobar(largo(ReglasPoderes.golpe(0, -velocidadConTurbo, C.Frenado, C.Arriba)) <= tope, nombre .. " dentro del tope")
end
local G = ConfiguracionPoderes.Globo
prueba.comprobar(largo(ReglasPoderes.saltoGlobo(0, -1, G.Adelante, G.Arriba)) <= tope, "globo dentro del tope")

-- ── Varilla de aluminio ──
do
	local V = ConfiguracionPoderes.Varilla
	-- Varilla de (-6, 0) a (6, 0).
	prueba.cerca(ReglasPoderes.distanciaASegmento(0, 2, -6, 0, 6, 0), 2, 1e-9, "varilla: distancia al medio")
	prueba.cerca(ReglasPoderes.distanciaASegmento(5.5, 1, -6, 0, 6, 0), 1, 1e-9, "varilla: cerca de una punta también")
	prueba.cerca(ReglasPoderes.distanciaASegmento(9, 4, -6, 0, 6, 0), 5, 1e-9, "varilla: pasada la punta, a la punta")
	prueba.cerca(ReglasPoderes.distanciaASegmento(1, 1, 3, 3, 3, 3), math.sqrt(8), 1e-9, "varilla de largo 0")
	prueba.comprobar(ReglasPoderes.chocaVarilla(1, 0, V.RadioChoque, V.AlturaSalto), "varilla: pasar por encima en el piso choca")
	prueba.comprobar(not ReglasPoderes.chocaVarilla(V.RadioChoque + 0.5, 0, V.RadioChoque, V.AlturaSalto), "varilla: por el costado se esquiva")
	prueba.comprobar(not ReglasPoderes.chocaVarilla(0, V.AlturaSalto + 1, V.RadioChoque, V.AlturaSalto), "varilla: saltando por encima se esquiva")
	-- Saltarla de verdad se puede: el globo sube mucho más que la altura
	-- de salto (y el camino mide 40: la varilla tapa solo una parte).
	prueba.comprobar(ReglasPoderes.alturaSalto(ConfiguracionPoderes.Globo.Arriba, GRAVEDAD) > V.AlturaSalto, "varilla: el globo la salta")
	prueba.comprobar(V.Largo < ConfiguracionPista.Ancho * 0.5, "varilla: deja lugar para esquivarla por el costado")
	prueba.comprobar(V.Armado > 0, "varilla: no le pega a su dueño al soltarla")
end

-- ── Tapa de olla ──
do
	local T = ConfiguracionPoderes.Tapa
	-- 5 corredores en fila sobre el eje Z, cada 30 studs (el 1º adelante).
	local fila = {}
	for i = 1, 5 do
		table.insert(fila, { x = 0, z = -(5 - i) * 30 })
	end
	local lista = ReglasPoderes.objetivosTapa(fila, 4, 3, T.Alcance, T.AlcanceRebote)
	prueba.igual(#lista, 3, "tapa: toca 3")
	prueba.igual(lista[1], 3, "tapa: primero al de adelante")
	local vistos: { [number]: boolean } = {}
	for _, indice in lista do
		prueba.comprobar(indice ~= 4, "tapa: nunca a quien la lanzó")
		prueba.comprobar(not vistos[indice], "tapa: nunca dos veces al mismo")
		vistos[indice] = true
	end
	-- El primero se la tira al de atrás.
	prueba.igual(ReglasPoderes.objetivosTapa(fila, 1, 3, T.Alcance, T.AlcanceRebote)[1], 2, "tapa del 1º va al 2º")
	-- Nadie al alcance: no toca a nadie (queda guardada).
	local lejos = { { x = 0, z = 0 }, { x = 0, z = 1000 } }
	prueba.igual(#ReglasPoderes.objetivosTapa(lejos, 2, 3, T.Alcance, T.AlcanceRebote), 0, "tapa: lejos no toca")
	-- Solo, tampoco.
	prueba.igual(#ReglasPoderes.objetivosTapa({ { x = 0, z = 0 } }, 1, 3, T.Alcance, T.AlcanceRebote), 0, "tapa: solo no toca")
	-- Rebota solo si el siguiente está al alcance del rebote.
	local separados = { { x = 0, z = 0 }, { x = 0, z = 10 }, { x = 0, z = 500 } }
	prueba.igual(#ReglasPoderes.objetivosTapa(separados, 2, 3, T.Alcance, T.AlcanceRebote), 1, "tapa: no salta a uno lejano")
	-- Con muchos al azar, nunca más de 3 ni repetidos.
	for _ = 1, 300 do
		local puntos = {}
		for _ = 1, 8 do
			table.insert(puntos, { x = aleatorio() * 120 - 60, z = aleatorio() * 300 })
		end
		local quien = math.random(1, 8)
		local tocados = ReglasPoderes.objetivosTapa(puntos, quien, T.Rebotes, T.Alcance, T.AlcanceRebote)
		prueba.comprobar(#tocados <= T.Rebotes, "tapa: más rebotes de la cuenta")
		local unicos: { [number]: boolean } = {}
		for _, indice in tocados do
			prueba.comprobar(indice ~= quien and not unicos[indice], "tapa: repetido o a sí mismo")
			unicos[indice] = true
		end
	end
end

-- ── Batazo: esquivar en el tercer golpe ──
do
	local B = ConfiguracionPoderes.Batazo
	local golpe = 100
	local m = B.MargenLagMaximo
	prueba.comprobar(ReglasPoderes.esquivaBatazo(golpe, golpe, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: justo en el golpe esquiva")
	prueba.comprobar(ReglasPoderes.esquivaBatazo(golpe - 0.1, golpe, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: un poco antes esquiva")
	prueba.comprobar(not ReglasPoderes.esquivaBatazo(golpe - B.EntreGolpes, golpe - B.EntreGolpes, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: en el segundo golpe no esquiva")
	prueba.comprobar(not ReglasPoderes.esquivaBatazo(golpe + 0.5, golpe + 0.5, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: tarde no esquiva")
	-- Con lag: apretó en el golpe, pero el mensaje llegó 0,12 s después.
	prueba.comprobar(ReglasPoderes.esquivaBatazo(golpe, golpe + 0.12, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: con lag esquiva")
	-- Un tramposo no puede decir que apretó mucho antes: se recorta al margen.
	prueba.comprobar(not ReglasPoderes.esquivaBatazo(golpe, golpe + 2, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: hora vieja cuela")
	-- Ni del futuro, ni basura.
	prueba.comprobar(not ReglasPoderes.esquivaBatazo(golpe, golpe - 1, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: hora del futuro cuela")
	prueba.comprobar(ReglasPoderes.esquivaBatazo("hola", golpe, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: sin hora vale la de llegada")
	prueba.comprobar(not ReglasPoderes.esquivaBatazo(0 / 0, golpe - 1, golpe, B.AntesEsquivar, B.DespuesEsquivar, m), "batazo: NaN cuela")
	-- La ventana es justa: más chica que la pausa entre golpes.
	prueba.comprobar(B.AntesEsquivar + B.DespuesEsquivar < B.EntreGolpes, "batazo: la ventana no tapa el golpe anterior")
	for _, chances in B.EsquivaIA :: any do
		prueba.comprobar(chances >= 0 and chances < 1, "batazo: la IA no siempre esquiva")
	end
end

-- ── Equilibrio ──
do
	local E = ConfiguracionPoderes.Equilibrio
	prueba.comprobar(ReglasPoderes.puedeAtaqueGrande(0, E.AtaquesGrandesMaximos), "equilibrio: sin ataques, se puede")
	prueba.comprobar(not ReglasPoderes.puedeAtaqueGrande(E.AtaquesGrandesMaximos, E.AtaquesGrandesMaximos), "equilibrio: con el máximo, no")
	prueba.comprobar(E.AtaquesGrandesMaximos >= 1 and E.AtaquesGrandesMaximos <= 4, "equilibrio: un máximo razonable")
	prueba.comprobar(E.ProteccionTrasGolpe > 0 and E.ProteccionTrasGolpe <= 3, "equilibrio: protección corta tras un golpe")
end

-- Las cajas, dentro del camino (los tramos los revisa la prueba de Pistas).
for _, lateral in ConfiguracionPoderes.Cajas.Laterales do
	prueba.comprobar(math.abs(lateral) < ConfiguracionPista.Ancho / 2, "caja fuera del camino")
end

-- ── Bostezo contagioso y gorra del Pupi ──
do
	local B = ConfiguracionPoderes.Bostezo
	prueba.comprobar(ReglasPoderes.dentroDelRadio(0, 0, B.Radio), "bostezo: encima contagia")
	prueba.comprobar(ReglasPoderes.dentroDelRadio(B.Radio, 0, B.Radio), "bostezo: justo en el borde contagia")
	prueba.comprobar(not ReglasPoderes.dentroDelRadio(B.Radio, 1, B.Radio), "bostezo: fuera del radio no")
	prueba.comprobar(ReglasPoderes.dentroDelRadio(-30, -30, B.Radio), "bostezo: atrás también")
	prueba.comprobar(B.FactorVelocidad > 0.3 and B.FactorVelocidad < 1, "bostezo: frena pero no para")
	prueba.comprobar(B.Duracion <= 4, "bostezo: el sueño dura poco")
	local P = ConfiguracionPoderes.Gorra
	prueba.comprobar(P.Duracion > 0 and P.Duracion <= 6, "gorra: dura un rato, no toda la carrera")
	prueba.comprobar(P.Apagado > 0 and P.Apagado < P.Duracion, "gorra: se apaga de a poco al final")
	-- Sin destellos: una vuelta de colores tarda más de un segundo.
	prueba.comprobar(P.VueltaColores >= 1, "gorra: los colores cambian suave")
	-- El sonido de cada poder existe (si falta uno, no suena).
	local ConfiguracionSonido = require("../.herramientas/pruebas/ConfiguracionSonido")
	for _, nombre in Lista do
		prueba.comprobar((ConfiguracionSonido.Poderes :: any)[nombre] ~= nil, "sonido de " .. nombre)
		prueba.comprobar(typeof((ConfiguracionPoderes :: any)[nombre].Nombre) == "string", "nombre visible de " .. nombre)
	end
	-- Cada poder tiene su ayuda de la primera vez.
	local ConfiguracionAyudas = require("../.herramientas/pruebas/ConfiguracionAyudas")
	for _, nombre in Lista do
		prueba.comprobar((ConfiguracionAyudas.Textos :: any)[nombre] ~= nil, "ayuda de " .. nombre)
	end
	-- La voz de MaxSpeed: un solo audio (0 = vacío).
	prueba.comprobar(typeof(ConfiguracionSonido.VozMaxSpeed) == "number", "un solo audio de voz para MaxSpeed")
	-- MaxSpeed: más que un galope perfecto, menos que el súper turbo.
	local M = ConfiguracionPoderes.MaxSpeed
	local CM = ConfiguracionMulita
	prueba.comprobar(M.Extra > CM.Galope.Perfecto.VelocidadExtra and M.Extra < CM.SuperTurbo.VelocidadExtra, "MaxSpeed entre el galope perfecto y el súper turbo")
	prueba.comprobar(M.Extra * M.Duracion < CM.SuperTurbo.VelocidadExtra * CM.SuperTurbo.Duracion, "MaxSpeed da menos que el súper turbo")
end

-- ── Varilla: 3 cargas y cuántas quedan en la pista ──
do
	local V = ConfiguracionPoderes.Varilla
	prueba.igual(V.Cargas, 3, "la varilla trae 3 cargas")
	prueba.comprobar(V.MaximasPorJugador >= V.Cargas, "caben las 3 de un jugador")
	prueba.comprobar(V.Maximas >= V.MaximasPorJugador, "el total no es menor que lo de uno")
	local sobrantes = ReglasPoderes.varillasSobrantes
	prueba.igual(#sobrantes({ "a", "a", "a" }, 3, 12), 0, "3 de uno caben")
	local q = sobrantes({ "a", "b", "a", "a", "a" }, 3, 12)
	prueba.igual(#q, 1, "la 4.ª de uno saca una")
	prueba.igual(q[1], 1, "y es la más vieja de ese jugador")
	local duenos: { string } = {}
	for i = 1, 14 do
		table.insert(duenos, "j" .. tostring(i))
	end
	local t = sobrantes(duenos, 3, 12)
	prueba.igual(#t, 2, "pasado el total salen las sobrantes")
	prueba.igual(t[1], 1, "las más viejas de todas (1)")
	prueba.igual(t[2], 2, "las más viejas de todas (2)")
	-- 8 jugadores soltando 3 cada uno: nunca más del total ni más de 3 por jugador.
	local pista: { string } = {}
	for vuelta = 1, 3 do
		for j = 1, 8 do
			table.insert(pista, "j" .. tostring(j))
			local quitar = sobrantes(pista, V.MaximasPorJugador, V.Maximas)
			for k = #quitar, 1, -1 do
				table.remove(pista, quitar[k])
			end
			prueba.comprobar(#pista <= V.Maximas, "nunca más del total")
			local cuenta: { [string]: number } = {}
			for _, d in pista do
				cuenta[d] = (cuenta[d] or 0) + 1
				prueba.comprobar(cuenta[d] <= V.MaximasPorJugador, "nunca más de las de un jugador")
			end
		end
		local _ = vuelta
	end
	prueba.igual(pista[#pista], "j8", "la recién soltada siempre queda")
end

-- ── Peñón: sigue la pista y se desvía un poco ──
do
	local P = ConfiguracionPoderes.Penon
	-- Girar hacia la derecha de golpe: como mucho GiroMaximo por segundo.
	local x, z = ReglasPoderes.girarHacia(1, 0, 0, 1, P.GiroMaximo, 0.1)
	prueba.cerca(math.atan2(z, x), P.GiroMaximo * 0.1, 1e-6, "el peñón gira de a poco")
	prueba.cerca(x * x + z * z, 1, 1e-9, "la dirección sigue de largo 1")
	local x2, z2 = ReglasPoderes.girarHacia(1, 0, 0.99, 0.01, P.GiroMaximo, 0.1)
	prueba.cerca(math.atan2(z2, x2), math.atan2(0.01, 0.99), 1e-6, "un giro chico se hace entero")
	-- Una curva de 90° en 1 s alcanza (las curvas se doblan).
	prueba.comprobar(P.GiroMaximo >= math.pi / 2, "el peñón dobla una curva de 90° en un segundo")
	-- Con un rival a 90° del camino, el peñón no va derecho hacia él.
	local mx, mz = ReglasPoderes.mezclarRumbo(1, 0, 0, 1, P.PesoDesvio)
	prueba.comprobar(mx > mz and mz > 0, "se desvía hacia el rival, pero menos que hacia la pista")
	local sx, sz = ReglasPoderes.mezclarRumbo(1, 0, nil, nil, P.PesoDesvio)
	prueba.igual(sx, 1, "sin rival, la pista")
	prueba.igual(sz, 0, "sin rival, la pista (z)")
	prueba.comprobar(P.PesoDesvio < 0.5, "el desvío es un poco, no una persecución")
	-- Rivales: adelante y cerca, sí; atrás o lejos, no.
	local puntos = { { x = 20, z = 0 }, { x = -10, z = 0 }, { x = 200, z = 0 }, { x = 10, z = 30 } }
	prueba.igual(ReglasPoderes.masCercanoAdelante(0, 0, 1, 0, puntos, P.RadioDesvio, P.ConoDesvio), 1, "el de adelante")
	prueba.igual(ReglasPoderes.masCercanoAdelante(0, 0, -1, 0, puntos, P.RadioDesvio, P.ConoDesvio), 2, "mirando atrás, el de atrás")
	prueba.igual(ReglasPoderes.masCercanoAdelante(0, 0, 0, -1, puntos, P.RadioDesvio, P.ConoDesvio), nil, "nadie en ese lado")
	prueba.igual(ReglasPoderes.masCercanoAdelante(0, 0, 1, 0, { { x = 0, z = 0 } }, P.RadioDesvio, P.ConoDesvio), nil, "encima no cuenta")
	prueba.comprobar(P.RadioAviso > P.RadioDesvio, "el aviso llega antes que el desvío")
	-- Tiempo para esquivar: rueda a Velocidad sobre un rival que va a su misma
	-- velocidad máxima; el aviso da al menos medio segundo.
	prueba.comprobar(P.RadioAviso / P.Velocidad >= 0.5, "hay tiempo para esquivar tras el aviso")
end

-- ── Tapa: rebota en los muros ──
do
	local rx, rz = ReglasPoderes.reflejar(1, 0, -1, 0)
	prueba.cerca(rx, -1, 1e-9, "contra un muro de frente, vuelve")
	prueba.cerca(rz, 0, 1e-9, "contra un muro de frente, vuelve (z)")
	local s = math.sqrt(0.5)
	local ax, az = ReglasPoderes.reflejar(s, s, 0, -1)
	prueba.cerca(ax, s, 1e-9, "en diagonal sigue de costado")
	prueba.cerca(az, -s, 1e-9, "y se da vuelta lo de frente")
	local bx, bz = ReglasPoderes.reflejar(1, 0, -3, 0)
	prueba.cerca(bx * bx + bz * bz, 1, 1e-9, "la normal no tiene que ser de largo 1")
	local T = ConfiguracionPoderes.Tapa
	prueba.igual(T.Rebotes, 3, "la tapa pega hasta 3 veces")
	prueba.comprobar(T.RebotesMuro >= 1 and T.Vida > 0, "la tapa rebota en muros y termina")
end

do -- Las dos casillas.
	local c = ReglasPoderes.casillasVacias()
	local dio
	c, dio = ReglasPoderes.recibir(c, "Batazo", nil)
	prueba.comprobar(dio and c.activo == "Batazo" and c.reserva == nil, "la primera caja va al activo")
	c, dio = ReglasPoderes.recibir(c, "Varilla", 3)
	prueba.comprobar(dio and c.activo == "Batazo" and c.reserva == "Varilla" and c.cargasReserva == 3, "la segunda va a la reserva")
	prueba.comprobar(not ReglasPoderes.hayLugar(c), "con las dos llenas no hay lugar")
	local antes = c
	c, dio = ReglasPoderes.recibir(c, "Globo", nil)
	prueba.comprobar(not dio and c == antes, "llena: la caja no da nada")
	-- Intercambiar: las cargas viajan con la varilla.
	c, dio = ReglasPoderes.intercambiar(c)
	prueba.comprobar(dio and c.activo == "Varilla" and c.cargas == 3 and c.reserva == "Batazo" and c.cargasReserva == nil, "Q intercambia con las cargas")
	c = ReglasPoderes.gastarCarga(c)
	prueba.comprobar(c.activo == "Varilla" and c.cargas == 2, "una carga menos")
	c = ReglasPoderes.gastarCarga(c)
	c = ReglasPoderes.gastarCarga(c)
	prueba.comprobar(c.activo == "Batazo" and c.reserva == nil, "con la última carga la reserva pasa a activa")
	c = ReglasPoderes.gastar(c)
	prueba.comprobar(c.activo == nil and c.reserva == nil, "gastado el último, vacías")
	local sola = ReglasPoderes.recibir(ReglasPoderes.casillasVacias(), "Globo", nil)
	local _, cambio = ReglasPoderes.intercambiar(sola)
	prueba.comprobar(not cambio, "con un solo poder, Q no hace nada")
	-- Gastar con la reserva vacía y el activo con cargas viejas: nada queda.
	prueba.igual(ReglasPoderes.llevado(sola), "Globo", "lo que llevas")
end

do -- La segunda caja nunca repite y los fuertes pesan la mitad.
	local Fuertes = ConfiguracionPoderes.Fuertes
	local f = ConfiguracionPoderes.Equilibrio.FactorFuertesConUno
	prueba.cerca(f, 0.5, 1e-9, "los fuertes pesan la mitad")
	local grupo = Pesos.Medio
	local ajustados = ReglasPoderes.pesosAjustados(grupo, "Batazo", Fuertes, f)
	prueba.igual(ajustados.Batazo, 0, "el que llevas no sale")
	prueba.cerca(ajustados.Penon, grupo.Penon * 0.5, 1e-9, "con un fuerte, otro fuerte pesa la mitad")
	prueba.cerca(ajustados.Globo, grupo.Globo, 1e-9, "los demás pesan igual")
	local conGlobo = ReglasPoderes.pesosAjustados(grupo, "Globo", Fuertes, f)
	prueba.cerca(conGlobo.Penon, grupo.Penon, 1e-9, "con uno que no es fuerte, los fuertes no cambian")
	prueba.igual(grupo.Batazo > 0, true, "la tabla original no se toca")
	-- Mil cajas con el batazo en la mano: nunca sale otro batazo.
	-- Azar propio (fuera de Roblox no hay Random): un generador congruencial.
	local semilla = 7
	local function azar(): number
		semilla = (semilla * 1103515245 + 12345) % 2147483648
		return semilla / 2147483648
	end
	local repetidos = 0
	for _ = 1, 1000 do
		if ReglasPoderes.elegir(5, 8, Lista, Pesos, azar, "Batazo", Fuertes, f) == "Batazo" then
			repetidos += 1
		end
	end
	prueba.igual(repetidos, 0, "la segunda caja nunca repite")
end

-- ── Johnatan ──
do
	local J = ConfiguracionPoderes.Johnatan
	-- A quién va: al de adelante; si vas primero, al de atrás; solo, a nadie.
	prueba.igual(ReglasPoderes.objetivoJohnatan(4, 8), 3, "Johnatan va al de adelante")
	prueba.igual(ReglasPoderes.objetivoJohnatan(1, 8), 2, "si vas primero, va al de atrás")
	prueba.comprobar(ReglasPoderes.objetivoJohnatan(1, 1) == nil, "solo en la carrera: no se gasta")
	-- La cuenta: 3, 2, 1 y después nada.
	local hasta = 100
	prueba.igual(ReglasPoderes.numeroCuenta(hasta, hasta - J.Cuenta, J.Cuenta), 3, "la cuenta empieza en 3")
	prueba.igual(ReglasPoderes.numeroCuenta(hasta, hasta - 2.5, J.Cuenta), 3, "a 2,5 s del rayo: 3")
	prueba.igual(ReglasPoderes.numeroCuenta(hasta, hasta - 1.5, J.Cuenta), 2, "a 1,5 s: 2")
	prueba.igual(ReglasPoderes.numeroCuenta(hasta, hasta - 0.2, J.Cuenta), 1, "a 0,2 s: 1")
	prueba.comprobar(ReglasPoderes.numeroCuenta(hasta, hasta, J.Cuenta) == nil, "en el rayo ya no hay número")
	prueba.igual(ReglasPoderes.numeroCuenta(hasta, hasta - 9, J.Cuenta), J.Cuenta, "nunca pasa de la cuenta")
	-- El rayo: escape, gorra, caldero y objetivo que cae.
	local function estado(c: { [string]: any }): ReglasPoderes.EstadoJohnatan
		return {
			cayo = c.cayo == true,
			turboExtra = c.extra or 0,
			turboHasta = c.hasta or 0,
			protegida = c.gorra == true,
			caldero = c.caldero == true,
		}
	end
	local t = 50
	local minimo = J.TurboParaEscapar
	local perfecto = ConfiguracionMulita.Galope.Perfecto.VelocidadExtra
	local debil = ConfiguracionMulita.Galope.Debil.VelocidadExtra
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({}), t, minimo), "Golpe", "sin turbo: lo tumba")
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({ extra = perfecto, hasta = t + 1 }), t, minimo), "Escapa", "galope perfecto: se escapa")
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({ extra = debil, hasta = t + 1 }), t, minimo), "Golpe", "galope débil: no alcanza")
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({ extra = perfecto, hasta = t - 0.01 }), t, minimo), "Golpe", "turbo que ya terminó: no sirve")
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({ extra = ConfiguracionPoderes.MaxSpeed.Extra, hasta = t + 2 }), t, minimo), "Escapa", "MaxSpeed: se escapa")
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({ gorra = true }), t, minimo), "Bloqueado", "la gorra lo bloquea")
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({ caldero = true }), t, minimo), "Bloqueado", "el caldero lo bloquea")
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({ caldero = true, extra = perfecto, hasta = t + 1 }), t, minimo), "Escapa", "quien escapa no gasta el caldero")
	prueba.igual(ReglasPoderes.resultadoJohnatan(estado({ cayo = true, extra = perfecto, hasta = t + 1 }), t, minimo), "Deshecho", "objetivo que cayó: se deshace")
	-- Con lag: un turbo que empieza dentro del margen se ve en la segunda
	-- mirada (el servidor vuelve a mirar en t + MargenTurbo).
	local tarde = estado({ extra = perfecto, hasta = t + J.MargenTurbo * 0.5 + 1.5 })
	prueba.igual(ReglasPoderes.resultadoJohnatan(tarde, t + J.MargenTurbo, minimo), "Escapa", "turbo 0,07 s tarde: se acepta")
	prueba.comprobar(J.MargenTurbo <= 0.15, "el margen por lag es de 0,15 s como mucho")
	prueba.comprobar(J.Velocidad >= 130 and J.VentajaVelocidad >= 40, "Johnatan siempre alcanza")
end

-- ── Doom ──
do
	local D = ConfiguracionPoderes.Doom
	local ancho = ConfiguracionPista.Ancho
	-- Un solo Doom por carrera.
	local vacias = { { activo = nil, reserva = nil }, { activo = "Penon", reserva = nil } }
	prueba.comprobar(ReglasPoderes.doomDisponible(false, vacias :: any), "sin Doom en juego: puede salir")
	prueba.comprobar(not ReglasPoderes.doomDisponible(true, vacias :: any), "ya se usó uno: no sale otro")
	prueba.comprobar(not ReglasPoderes.doomDisponible(false, { { activo = "Gorra", reserva = "Doom" } } :: any), "alguien lo lleva de reserva: no sale")
	prueba.comprobar(not ReglasPoderes.doomDisponible(false, { { activo = "Doom" } } :: any), "alguien lo lleva activo: no sale")
	-- Con Doom excluido, las cajas nunca lo dan (ni al último, que es quien
	-- más chances tiene).
	local salioDoom = false
	for _ = 1, 3000 do
		if ReglasPoderes.elegir(8, 8, Lista, Pesos, aleatorio, nil, nil, nil, { Doom = true }) == "Doom" then
			salioDoom = true
		end
	end
	prueba.comprobar(not salioDoom, "con Doom excluido, ninguna caja lo da")
	prueba.igual(Pesos.Adelante.Doom, 0, "el primero nunca recibe Doom")

	-- Carril fijado contra carril al caer: se compara la distancia de costado
	-- a la línea central, no la posición en el mundo.
	local RutaPista = require("../src/shared/RutaPista")
	local xs = { 0, 200, 200, 0 }
	local zs = { 0, 0, 200, 200 }
	local function pega(fx: number, fz: number, cx: number, cz: number): boolean
		local _, fijado = RutaPista.proyectar(xs, zs, fx, fz)
		local fijo = ReglasPoderes.doomFijar(fijado, ancho, D.Radio, D.Salida)
		local _, alCaer = RutaPista.proyectar(xs, zs, cx, cz)
		return ReglasPoderes.doomPega(alCaer, fijo, D.Radio, D.MargenLag)
	end
	-- Recta (hacia +X; la izquierda es -Z): siguió derecho → le pega.
	prueba.comprobar(pega(50, -3, 90, -3), "recta: siguió en su carril y le pega")
	prueba.comprobar(not pega(50, -3, 90, 6), "recta: se corrió 9 studs y lo esquiva")
	-- Curva: se fija en el primer tramo y cae en el segundo (hacia +Z, la
	-- izquierda es +X). Mismo carril (3 a la izquierda) → le pega aunque en
	-- el mundo esté en otro lado.
	prueba.comprobar(pega(190, -3, 203, 30), "curva: mismo carril después de doblar, le pega")
	prueba.comprobar(not pega(190, -3, 192, 30), "curva: cambió de carril al doblar, lo esquiva")
	-- Duda por lag: justo en el borde del radio, no le pega.
	prueba.comprobar(not ReglasPoderes.doomPega(D.Radio - 0.1, 0, D.Radio, D.MargenLag), "en el borde (lag): la duda favorece al que esquiva")
	prueba.comprobar(ReglasPoderes.doomPega(D.Radio - D.MargenLag - 0.5, 0, D.Radio, D.MargenLag), "claramente adentro: le pega")
	-- Borde de la pista: pegado al muro, el círculo se corre hacia adentro y
	-- queda salida (entre el borde del círculo y el muro).
	local pegado = ancho / 2 - 1.5
	local fijo = ReglasPoderes.doomFijar(pegado, ancho, D.Radio, D.Salida)
	prueba.comprobar(fijo < pegado, "pegado al muro: el círculo se corre hacia adentro")
	prueba.comprobar(ancho / 2 - (fijo + D.Radio) >= D.Salida - 1e-9, "queda salida entre el círculo y el muro")
	prueba.comprobar(ReglasPoderes.doomFijar(-pegado, ancho, D.Radio, D.Salida) == -fijo, "igual del otro lado")
	prueba.igual(ReglasPoderes.doomFijar(2, ancho, D.Radio, D.Salida), 2, "en el medio, el círculo queda donde estaba")
	-- La mula pegada al muro (centro a medio ancho de él) queda justo fuera.
	local mulaAlMuro = ancho / 2 - ConfiguracionMulita.Apariencia.Tamano.X / 2
	prueba.comprobar(not ReglasPoderes.doomPega(mulaAlMuro, ReglasPoderes.doomFijar(mulaAlMuro, ancho, D.Radio, D.Salida), D.Radio, D.MargenLag), "pegada al muro, apenas fuera")
	prueba.comprobar(ReglasPoderes.doomPega(mulaAlMuro - 3, ReglasPoderes.doomFijar(mulaAlMuro - 3, ancho, D.Radio, D.Salida), D.Radio, D.MargenLag), "a 3 del muro, adentro: tiene que moverse")
	-- Más suave que Johnatan.
	prueba.comprobar(D.Arriba < ConfiguracionPoderes.Johnatan.Arriba and D.SinControl < ConfiguracionPoderes.Johnatan.SinControl, "el Doom pega más suave que Johnatan")
end

-- ── Vacío ──
do
	local V = ConfiguracionPoderes.Vacio
	prueba.comprobar(V.Tamano < ConfiguracionPista.Ancho / 2, "el Vacío se esquiva cambiando de lado")
	prueba.comprobar(V.Arriba <= 25, "el Vacío hace flotar, no volar")
	prueba.comprobar(table.find(ConfiguracionPoderes.Fuertes, "Vacio") ~= nil and table.find(ConfiguracionPoderes.Fuertes, "Doom") ~= nil, "Vacío y Doom son fuertes")
end

prueba.terminar()
