--!strict
-- Prueba de ReglasRitmoMulita (las cuentas del andar de la mulita).

local Prueba = require("./Prueba")
local ReglasRitmoMulita = require("../src/shared/ReglasRitmoMulita")
local ConfiguracionAnimacionMulita = require("../.herramientas/pruebas/ConfiguracionAnimacionMulita")
local ConfiguracionMulitas = require("../.herramientas/pruebas/ConfiguracionMulitas")

local prueba = Prueba.nueva("ReglasRitmoMulita")
local C = ConfiguracionAnimacionMulita :: any
local R = ReglasRitmoMulita

local function cerca(a: number, b: number, margen: number?): boolean
	return math.abs(a - b) < (margen or 1e-6)
end

-- 1. Qué ritmo toca a cada velocidad (la máxima del juego es 45).
prueba.igual(R.ritmo(0, C).nombre, "Quieta", "a 0 está quieta")
prueba.igual(R.ritmo(3, C).nombre, "Paso", "a 3 va al paso")
prueba.igual(R.ritmo(14, C).nombre, "Trote", "a 14 trota")
prueba.igual(R.ritmo(45, C).nombre, "Galope", "a la máxima galopa")
prueba.igual(R.ritmo(75, C).nombre, "Galope", "con turbo galopa")

-- 2. A la máxima (45) el galope es completo: las fases son las del galope.
local galope = R.ritmo(45, C)
for i = 1, 4 do
	prueba.comprobar(cerca(galope.fases[i], C.Ritmos.Galope.Fases[i]), "fase del galope " .. i)
end

-- 3. Orden de pisada del galope: trasera, trasera, delantera, delantera.
local f = C.Ritmos.Galope.Fases
prueba.comprobar(f[1] < f[2] and f[2] < f[3] and f[3] < f[4], "galope: atrás, atrás, adelante, adelante")

-- 4. Un instante del galope con las cuatro patas en el aire, y nunca en el
-- paso (siempre hay al menos dos patas en el piso).
local hayVuelo = false
local minimoPaso = 4
local paso = R.ritmo(3, C)
for i = 0, 199 do
	local fase = i / 200
	if R.patasEnPiso(fase, galope) == 0 then
		hayVuelo = true
	end
	minimoPaso = math.min(minimoPaso, R.patasEnPiso(fase, paso))
end
prueba.comprobar(hayVuelo, "el galope tiene un momento de vuelo")
prueba.comprobar(minimoPaso >= 2, "al paso siempre hay dos patas en el piso")

-- 5. El cuerpo sube más en el momento de vuelo que cuando pisan las de atrás.
local subeVuelo = R.cuerpo(0.92, galope)
local subePisada = R.cuerpo(0.42, galope)
prueba.comprobar(subeVuelo > subePisada, "el cuerpo sube en el vuelo")

-- 6. Ciclos por segundo: 0 quieta, crecen con la velocidad y nunca pasan
-- del máximo (unos 3: más rápido se ve como un temblor).
prueba.igual(R.ciclosPorSegundo(0, C), 0, "quieta no hay ciclos")
prueba.comprobar(R.ciclosPorSegundo(20, C) > R.ciclosPorSegundo(5, C), "más rápido, más ciclos")
prueba.comprobar(R.ciclosPorSegundo(45, C) <= C.CiclosMaximo, "a la máxima no pasa el tope")
prueba.comprobar(R.ciclosPorSegundo(200, C) <= 3.05, "nunca más de 3 ciclos por segundo")

-- 7. Mezcla suave: subiendo la velocidad de a poco, ninguna fase ni ningún
-- número del ritmo salta de golpe.
local anterior = R.ritmo(0, C)
local copia = { fases = table.clone(anterior.fases), giro = anterior.giro, apoyo = anterior.apoyo }
local maxSaltoFase, maxSaltoGiro = 0, 0
local v = 0
while v <= 80 do
	local r = R.ritmo(v, C)
	for i = 1, 4 do
		local d = math.abs((r.fases[i] - copia.fases[i] + 0.5) % 1 - 0.5)
		maxSaltoFase = math.max(maxSaltoFase, d)
	end
	maxSaltoGiro = math.max(maxSaltoGiro, math.abs(r.giro - copia.giro))
	copia = { fases = table.clone(r.fases), giro = r.giro, apoyo = r.apoyo }
	v += 0.25
end
prueba.comprobar(maxSaltoFase < 0.03, "las fases cambian suave (salto " .. maxSaltoFase .. ")")
prueba.comprobar(maxSaltoGiro < 1, "el giro de las patas cambia suave")

-- 8. La mezcla de fases va por el camino corto: de 0,9 a 0,1 pasa por 0.
prueba.comprobar(cerca(R.mezclarFase(0.9, 0.1, 0.5), 0), "fase por el camino corto")

-- 9. La pata: en el piso va de adelante (+giro) hacia atrás (-giro), sin
-- doblar la rodilla; en el aire dobla la rodilla.
local c0, r0 = R.pata(0, 0, galope)
local c1, _ = R.pata(galope.apoyo * 0.99, 0, galope)
local _, rAire = R.pata(galope.apoyo + (1 - galope.apoyo) / 2, 0, galope)
prueba.comprobar(cerca(c0, galope.giro) and r0 == 0, "al pisar, la pata está adelante y estirada")
prueba.comprobar(c1 < -galope.giro * 0.9, "al despegar, la pata quedó atrás")
prueba.comprobar(rAire > galope.dobla * 0.9, "en el aire la rodilla se dobla")
-- Y es continua: al final del ciclo vuelve a donde empezó.
local cFin = R.pata(0.9999, 0, galope)
prueba.comprobar(cerca(cFin, galope.giro, 0.1), "la pata cierra el ciclo sin saltar")

-- 10. El resorte llega tarde y se pasa un poco, y al final se queda quieto.
local x, vel = 0, 0
local maximo = 0
local tiempoMitad: number? = nil
for i = 1, 300 do
	x, vel = R.resorte(x, vel, 10, C.Resorte.RigidezOrejas, C.Resorte.Amortiguacion, 1 / 60, C.Resorte.Pasos)
	maximo = math.max(maximo, x)
	if tiempoMitad == nil and x >= 5 then
		tiempoMitad = i / 60
	end
end
prueba.comprobar(tiempoMitad ~= nil and (tiempoMitad :: number) > 0.05, "el resorte llega tarde")
prueba.comprobar(maximo > 10.2, "el resorte se pasa un poco")
prueba.comprobar(cerca(x, 10, 0.05), "el resorte termina en su lugar")
-- Con un cuadro larguísimo no se desarma.
local xl = R.resorte(0, 0, 10, C.Resorte.RigidezOrejas, C.Resorte.Amortiguacion, 0.25, C.Resorte.Pasos)
prueba.comprobar(xl == xl and math.abs(xl) < 30, "el resorte aguanta un cuadro lento")

-- 11. El lomo: 0 afuera, 1 en el medio.
prueba.igual(R.pico(0, 1, 2), 0, "pico antes")
prueba.comprobar(cerca(R.pico(1.5, 1, 2), 1), "pico en el medio")
prueba.igual(R.pico(3, 1, 2), 0, "pico después")

-- 12. Altura del casco: con la pata derecha toca justo el piso de la caja
-- (-2); girada, el casco sube; con el cuerpo cabeceando nariz arriba, las de
-- adelante suben y las de atrás bajan.
local Pata = (ConfiguracionMulitas :: any).Piezas.Pata
local piso = Pata.Casco.Y - Pata.Casco.Tamano.Y / 2
prueba.comprobar(cerca(R.alturaCasco(0, 0, Pata.ZAdelante, 0, Pata), piso), "pata derecha: casco en el piso")
prueba.comprobar(R.alturaCasco(30, 0, Pata.ZAdelante, 0, Pata) > piso, "pata girada: el casco sube")
prueba.comprobar(R.alturaCasco(0, -60, Pata.ZAdelante, 0, Pata) > piso + 0.2, "rodilla doblada: el casco sube")
prueba.comprobar(R.alturaCasco(0, 0, Pata.ZAdelante, 5, Pata) > piso, "nariz arriba: la de adelante sube")
prueba.comprobar(R.alturaCasco(0, 0, Pata.ZAtras, 5, Pata) < piso, "nariz arriba: la de atrás baja")

-- 13. El vuelo: despega solo cerca de la fase 0,92 (sin patas en el piso).
prueba.comprobar(cerca(R.vuelo(0.92, galope), galope.sube), "vuelo completo en 0,92")
prueba.igual(R.vuelo(0.42, galope), 0, "sin vuelo cuando pisan las de adelante")
prueba.igual(R.vuelo(0.92, R.ritmo(14, C)), 0, "al trote no vuela")
for i = 0, 99 do
	local fase = i / 100
	if R.vuelo(fase, galope) > galope.sube * 0.5 then
		prueba.comprobar(R.patasEnPiso(fase, galope) <= 1, "vuela solo con casi ninguna pata en el piso (" .. fase .. ")")
	end
end

prueba.terminar()
