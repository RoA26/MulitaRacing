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

-- Cada grupo tiene peso para los 5 poderes, y ninguno negativo.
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

-- Quien va atrás recibe mejores poderes: pulgas y alfalfa salen más seguido
-- para el último que para el primero.
local function chanceBuenos(posicion: number): number
	local buenos = 0
	local veces = 20000
	for _ = 1, veces do
		local poder = ReglasPoderes.elegir(posicion, 8, Lista, Pesos, aleatorio)
		if poder == "Pulgas" or poder == "Alfalfa" then
			buenos += 1
		end
	end
	return buenos / veces
end
local primero, medio, ultimo = chanceBuenos(1), chanceBuenos(4), chanceBuenos(8)
print(string.format("  pulgas o alfalfa: 1º %.0f%%, 4º %.0f%%, 8º %.0f%%", primero * 100, medio * 100, ultimo * 100))
prueba.comprobar(ultimo > medio and medio > primero, "los de atrás reciben mejores poderes")

-- Objetivos.
prueba.igual(ReglasPoderes.objetivoHerradura(3, 8), 2, "herradura del 3º va al 2º")
prueba.igual(ReglasPoderes.objetivoHerradura(1, 8), 2, "herradura del 1º va al 2º")
prueba.igual(ReglasPoderes.objetivoHerradura(1, 1), nil, "herradura solo")
prueba.igual(ReglasPoderes.objetivoPulgas(5, 8), 1, "pulgas del 5º van al 1º")
prueba.igual(ReglasPoderes.objetivoPulgas(1, 8), 2, "pulgas del 1º van al 2º")
prueba.igual(ReglasPoderes.objetivoPulgas(1, 1), nil, "pulgas solo")
-- Nadie se golpea a sí mismo.
for total = 1, 8 do
	for posicion = 1, total do
		prueba.comprobar(ReglasPoderes.objetivoHerradura(posicion, total) ~= posicion, "herradura a sí mismo")
		prueba.comprobar(ReglasPoderes.objetivoPulgas(posicion, total) ~= posicion, "pulgas a sí mismo")
	end
end

-- Rebuzno: dentro del radio empuja hacia afuera; fuera, nada.
local R = ConfiguracionPoderes.Rebuzno
local vx, vy, vz = ReglasPoderes.empujeRebuzno(10, 0, R.Radio, R.Fuerza, R.Arriba)
prueba.comprobar(vx ~= nil and vx > 0 and vz == 0 and vy == R.Arriba, "rebuzno empuja hacia afuera")
prueba.igual((ReglasPoderes.empujeRebuzno(R.Radio + 1, 0, R.Radio, R.Fuerza, R.Arriba)), nil, "fuera del radio")
local x0 = ReglasPoderes.empujeRebuzno(0, 0, R.Radio, R.Fuerza, R.Arriba)
prueba.comprobar(x0 ~= nil, "justo encima también empuja")

-- Herradura: frena (la velocidad horizontal queda menor) y lanza hacia arriba.
local H = ConfiguracionPoderes.Herradura
local hx, hy, hz = ReglasPoderes.golpeHerradura(0, -45, H.Frenado, H.Arriba)
prueba.comprobar(hx == 0 and hz > 0 and hy == H.Arriba, "herradura frena y lanza")
prueba.comprobar(math.abs(-45 + hz) < 45, "queda más lenta")

-- Saltos (globo y herradura) por debajo de la altura de los checkpoints: si no,
-- se podría saltar un checkpoint sin que cuente. Se suma el alto de la mulita.
local altoMulita = ConfiguracionMulita.Apariencia.Tamano.Y
for nombre, arriba in { Globo = ConfiguracionPoderes.Globo.Arriba, Herradura = H.Arriba, Rebuzno = R.Arriba, Bate = ConfiguracionPoderes.Bate.Arriba } do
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
prueba.comprobar(largo(ReglasPoderes.golpeHerradura(0, -velocidadConTurbo, H.Frenado, H.Arriba)) <= tope, "herradura dentro del tope")
local G = ConfiguracionPoderes.Globo
prueba.comprobar(largo(ReglasPoderes.saltoGlobo(0, -1, G.Adelante, G.Arriba)) <= tope, "globo dentro del tope")

-- Bate: le pega solo al de justo adelante; el primero le pega al aire.
local B = ConfiguracionPoderes.Bate
prueba.igual(ReglasPoderes.objetivoBate(1), nil, "bate del 1º: no hay nadie adelante")
prueba.igual(ReglasPoderes.objetivoBate(2), 1, "bate del 2º va al 1º")
prueba.igual(ReglasPoderes.objetivoBate(8), 7, "bate del 8º va al 7º")
prueba.comprobar(largo(ReglasPoderes.golpeBate(0, -velocidadConTurbo, B.Frenado, B.Arriba)) <= tope, "bate dentro del tope")
do
	-- Sale volando hacia arriba, más lenta, y nunca hacia atrás ni adelante
	-- de más: después del golpe va en la misma dirección, más despacio.
	local bx, by, bz = ReglasPoderes.golpeBate(0, -60, B.Frenado, B.Arriba)
	local despuesZ = -60 + bz
	prueba.comprobar(bx == 0 and by == B.Arriba, "bate: la manda hacia arriba")
	prueba.comprobar(despuesZ < 0 and despuesZ > -60, "bate: sigue para adelante, más lenta")
	-- Aunque la configuración se pase, el frenado queda entre 0 y 1 (nunca
	-- la da vuelta).
	local _, _, raro = ReglasPoderes.golpeBate(0, -60, 3, B.Arriba)
	prueba.comprobar(-60 + raro <= 0, "bate: un frenado raro no la da vuelta")
	-- Vuelve pronto: el vuelo (subir y bajar) y el tiempo sin control son
	-- cortos.
	local vuelo = 2 * B.Arriba / GRAVEDAD
	prueba.comprobar(vuelo < 1 and B.SinControl <= 1.5, string.format("bate: vuela %.2f s y vuelve pronto", vuelo))
	prueba.comprobar(B.Alcance > 0 and B.Alcance <= 100, "bate: alcance razonable")
end

-- Las cajas, dentro del camino (los tramos los revisa la prueba de Pistas).
for _, lateral in ConfiguracionPoderes.Cajas.Laterales do
	prueba.comprobar(math.abs(lateral) < ConfiguracionPista.Ancho / 2, "caja fuera del camino")
end

-- ── Bostezo contagioso y poncho giratorio ──
do
	local B = ConfiguracionPoderes.Bostezo
	prueba.comprobar(ReglasPoderes.dentroDelRadio(0, 0, B.Radio), "bostezo: encima contagia")
	prueba.comprobar(ReglasPoderes.dentroDelRadio(B.Radio, 0, B.Radio), "bostezo: justo en el borde contagia")
	prueba.comprobar(not ReglasPoderes.dentroDelRadio(B.Radio, 1, B.Radio), "bostezo: fuera del radio no")
	prueba.comprobar(ReglasPoderes.dentroDelRadio(-30, -30, B.Radio), "bostezo: atrás también")
	prueba.comprobar(B.FactorVelocidad > 0.3 and B.FactorVelocidad < 1, "bostezo: frena pero no para")
	prueba.comprobar(B.Duracion <= 4, "bostezo: el sueño dura poco")
	local P = ConfiguracionPoderes.Poncho
	prueba.comprobar(P.Duracion > 0 and P.Duracion <= 6, "poncho: dura un rato, no toda la carrera")
	-- El sonido de cada poder existe (si falta uno, no suena).
	local ConfiguracionSonido = require("../.herramientas/pruebas/ConfiguracionSonido")
	for _, nombre in Lista do
		prueba.comprobar((ConfiguracionSonido.Poderes :: any)[nombre] ~= nil, "sonido de " .. nombre)
		prueba.comprobar(typeof((ConfiguracionPoderes :: any)[nombre].Nombre) == "string", "nombre visible de " .. nombre)
	end
end

prueba.terminar()
