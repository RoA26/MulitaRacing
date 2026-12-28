--!strict
-- Prueba de ReglasCarrera con los números reales de la carrera.

local Prueba = require("./Prueba")
local ReglasCarrera = require("../src/server/ReglasCarrera")
local ConfiguracionCarrera = require("../.herramientas/pruebas/ConfiguracionCarrera")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")
local ConfiguracionPista = require("../.herramientas/pruebas/ConfiguracionPista")

local prueba = Prueba.nueva("ReglasCarrera")
local vueltas = ConfiguracionCarrera.Vueltas

-- Vueltas y checkpoints con 8 checkpoints (como los comentarios del módulo).
prueba.igual(ReglasCarrera.siguienteCheckpoint(0, 8), 2, "al largar sigue el 2")
prueba.igual(ReglasCarrera.siguienteCheckpoint(6, 8), 8, "6 cruces → el 8")
prueba.igual(ReglasCarrera.siguienteCheckpoint(7, 8), 1, "7 cruces → la meta")
prueba.igual(ReglasCarrera.siguienteCheckpoint(8, 8), 2, "8 cruces → el 2 otra vez")
prueba.igual(ReglasCarrera.checkpointAnterior(0, 8), 1, "al largar el anterior es la meta")
prueba.igual(ReglasCarrera.vueltaActual(0, 8, 3), 1, "largada: vuelta 1")
prueba.igual(ReglasCarrera.vueltaActual(8, 8, 3), 2, "una vuelta: vuelta 2")
prueba.igual(ReglasCarrera.vueltaActual(24, 8, 3), 3, "terminó: no muestra vuelta 4")

-- Recorrer cada carrera real cruce por cruce: termina exactamente al cruzar la
-- meta en la última vuelta, y los checkpoints siguen el orden 2, 3, …, n, 1.
for _, pista in ConfiguracionPista.Pistas do
	local cps = #pista.Checkpoints
	for cruces = 0, cps * vueltas - 1 do
		prueba.comprobar(not ReglasCarrera.termino(cruces, cps, vueltas), pista.Nombre .. ": terminó antes: " .. cruces)
		local esperado = (cruces + 1) % cps + 1
		prueba.igual(ReglasCarrera.siguienteCheckpoint(cruces, cps), esperado, pista.Nombre .. ": orden con " .. cruces .. " cruces")
	end
	prueba.comprobar(ReglasCarrera.termino(cps * vueltas, cps, vueltas), pista.Nombre .. ": no terminó al cruzar la meta final")
	prueba.igual(ReglasCarrera.siguienteCheckpoint(cps * vueltas - 1, cps), 1, pista.Nombre .. ": lo último es cruzar la meta")
end

-- Avance creíble: a toda velocidad, sin lag (1/60 s) y con un corte de lag de
-- 0,5 s, el movimiento real siempre entra; un teletransporte instantáneo no.
local tope = ConfiguracionMulita.Manejo.VelocidadMaxima + ConfiguracionMulita.Galope.Perfecto.VelocidadExtra
for _, segundos in { 1 / 60, 0.1, 0.33, 0.5, 1 } do
	local real = tope * segundos
	prueba.comprobar(ReglasCarrera.avancePermitido(segundos, tope, ConfiguracionCarrera) >= real, "rechaza movimiento real en " .. segundos .. " s")
end
prueba.comprobar(ReglasCarrera.avancePermitido(1 / 60, tope, ConfiguracionCarrera) < 50, "acepta teletransporte de 50 studs")
-- Quedarse quieto mucho rato no habilita saltos enormes.
prueba.comprobar(ReglasCarrera.avancePermitido(60, tope, ConfiguracionCarrera) < tope * 2, "quieto 60 s habilita un salto enorme")

-- Progreso en el tramo: A en (0,0), B en (0,-100).
prueba.igual(ReglasCarrera.progresoEnTramo(0, 0, 0, 0, 0, -100), 0, "en A")
prueba.igual(ReglasCarrera.progresoEnTramo(0, -100, 0, 0, 0, -100), 1, "en B")
-- Dos corredores a la misma altura del tramo, uno a cada costado, quedan parejos.
prueba.igual(
	ReglasCarrera.progresoEnTramo(-15, -50, 0, 0, 0, -100),
	ReglasCarrera.progresoEnTramo(15, -50, 0, 0, 0, -100),
	"mismo avance por adentro y por afuera"
)

-- Orden de posiciones.
local function avance(terminado: boolean, tiempo: number?, cruces: number, progreso: number): ReglasCarrera.Avance
	return { terminado = terminado, tiempoFinal = tiempo, cruces = cruces, progreso = progreso }
end
local corredores = {
	a = avance(false, nil, 10, 0.9),
	b = avance(true, 95, 24, 0),
	c = avance(true, 90, 24, 0),
	d = avance(false, nil, 11, 0.1),
	e = avance(false, nil, 11, -math.huge), -- sin mulita
}
local orden = ReglasCarrera.ordenar({ "a", "b", "c", "d", "e" }, function(nombre: string)
	return corredores[nombre]
end)
prueba.igual(table.concat(orden, ""), "cbdea", "orden: terminados por tiempo, luego cruces, luego progreso")

-- Tramo final: la última vuelta; en una carrera de una vuelta, el último tercio.
local Eventos = require("../.herramientas/pruebas/ConfiguracionEventos")
local fraccion = Eventos.TramoFinal.FraccionUnaVuelta
prueba.comprobar(not ReglasCarrera.tramoFinal(0, 8, 3, fraccion), "largada: no es el tramo final")
prueba.comprobar(not ReglasCarrera.tramoFinal(15, 8, 3, fraccion), "vuelta 2: todavía no")
prueba.comprobar(ReglasCarrera.tramoFinal(16, 8, 3, fraccion), "empieza la vuelta 3: tramo final")
prueba.comprobar(ReglasCarrera.tramoFinal(24, 8, 3, fraccion), "terminó: sigue siendo final")
prueba.comprobar(ReglasCarrera.tramoFinal(8, 8, 2, fraccion), "de 2 vueltas: la segunda")
prueba.comprobar(not ReglasCarrera.tramoFinal(5, 8, 1, fraccion), "una vuelta: a los 5 de 8 todavía no")
prueba.comprobar(ReglasCarrera.tramoFinal(6, 8, 1, fraccion), "una vuelta: desde el último tercio")
prueba.comprobar(ReglasCarrera.tramoFinal(vueltas * 8 - 8, 8, vueltas, fraccion), "con las vueltas reales: la última")

prueba.terminar()
