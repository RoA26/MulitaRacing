--!strict
-- Prueba de ReglasVuelco con la configuración real.

local Prueba = require("./Prueba")
local ReglasVuelco = require("../src/shared/ReglasVuelco")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasVuelco")
local V = ConfiguracionMulita.Vuelco

-- Suelo: lo plano, las rampas y el peralte sí; las caras casi paradas no.
prueba.comprobar(ReglasVuelco.sueloValido(1, V), "piso plano")
prueba.comprobar(ReglasVuelco.sueloValido(0.97, V), "rampa de ~14°")
prueba.comprobar(ReglasVuelco.sueloValido(math.cos(math.rad(33)), V), "el peralte más empinado del Óvalo (33°)")
-- Las que se midieron en Studio (extremos de bloques en el borde de rampas).
prueba.comprobar(not ReglasVuelco.sueloValido(0.17, V), "cara del extremo en la cima del Glaciar (0,17)")
prueba.comprobar(not ReglasVuelco.sueloValido(0.24, V), "cara del extremo en el salto del Cielo (0,24)")
prueba.comprobar(not ReglasVuelco.sueloValido(0, V), "una pared")

-- Cabeceo en el aire: sube = trompa arriba, cae = trompa abajo, con tope.
local maximo = math.rad(V.InclinacionMaximaAire)
prueba.cerca(ReglasVuelco.inclinacionAire(0, 45, V), 0, 1e-9, "vuela horizontal: derecha")
prueba.comprobar(ReglasVuelco.inclinacionAire(5, 45, V) > 0, "subiendo levanta la trompa")
prueba.comprobar(ReglasVuelco.inclinacionAire(-5, 45, V) < 0, "cayendo baja la trompa")
prueba.cerca(ReglasVuelco.inclinacionAire(200, 10, V), maximo, 1e-9, "salto muy empinado: no pasa del tope")
prueba.cerca(ReglasVuelco.inclinacionAire(-80, 0, V), -maximo, 1e-9, "cae derecho sin avanzar: tope, nunca vertical")
prueba.comprobar(maximo < math.rad(45), "el tope está lejos de quedar vertical")

-- Red de seguridad.
local t, ya = ReglasVuelco.contarVolcada(0, 1, 0.1, false, V)
prueba.comprobar(t == 0 and not ya, "derecha: no cuenta (quieta en la salida o frenando)")
t, ya = ReglasVuelco.contarVolcada(0, 0.2, 0.5, false, V)
prueba.comprobar(t == 0.5 and not ya, "volcada medio segundo: todavía no")
t, ya = ReglasVuelco.contarVolcada(V.TiempoVolcada - 0.05, 0.2, 0.1, false, V)
prueba.comprobar(t == 0 and ya, "volcada más de TiempoVolcada: se endereza y el tiempo vuelve a 0")
t, ya = ReglasVuelco.contarVolcada(1.4, 0.2, 0.5, true, V)
prueba.comprobar(t == 0 and not ya, "empujada por un poder (exenta): no cuenta y reinicia")
t, ya = ReglasVuelco.contarVolcada(1.0, 0.95, 0.1, false, V)
prueba.comprobar(t == 0 and not ya, "se enderezó sola a tiempo: el tiempo vuelve a 0")
-- Un poco inclinada en un peralte o en una rampa nunca es "volcada".
t, ya = ReglasVuelco.contarVolcada(0, math.cos(math.rad(33)), 5, false, V)
prueba.comprobar(t == 0 and not ya, "en el peralte de 33°: no es volcada")

prueba.terminar()
