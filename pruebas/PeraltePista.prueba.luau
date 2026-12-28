--!strict
-- Prueba de PeraltePista (las cuentas de las curvas inclinadas) con las
-- medidas reales del Óvalo del Pelero.
-- Se corre con: luau pruebas/PeraltePista.prueba.luau

local Prueba = require("./Prueba")
local PeraltePista = require("../src/shared/PeraltePista")
local ConfiguracionPista = require("../.herramientas/pruebas/ConfiguracionPista")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("PeraltePista")

local function cerca(a: number, b: number, margen: number?): boolean
	return math.abs(a - b) < (margen or 1e-6)
end

-- Medidas de prueba simples.
local m: PeraltePista.Medidas = { Ancho = 40, AlturaMaxima = 16, PendienteAbajo = 0.4, Transicion = 0.2 }

-- Factor: 0 en las puntas, 1 en el medio, y sube sin saltos.
prueba.comprobar(cerca(PeraltePista.factor(0, 0.2), 0), "factor 0 al entrar")
prueba.comprobar(cerca(PeraltePista.factor(1, 0.2), 0), "factor 0 al salir")
prueba.comprobar(cerca(PeraltePista.factor(0.5, 0.2), 1), "factor 1 en el medio")
prueba.comprobar(cerca(PeraltePista.factor(0.2, 0.2), 1), "factor 1 al terminar la transición")
local anterior = 0
for k = 1, 20 do
	local f = PeraltePista.factor(k / 200, 0.2)
	prueba.comprobar(f >= anterior and f - anterior < 0.1, "el factor sube de a poco")
	anterior = f
end

-- Perfil: adentro a la altura de las rectas, afuera a la altura máxima, y
-- cada vez más empinado hacia afuera.
prueba.comprobar(cerca(PeraltePista.altura(0, 1, m), 0), "el borde de adentro no sube")
prueba.comprobar(cerca(PeraltePista.altura(1, 1, m), 16), "el borde de afuera sube la altura máxima")
prueba.comprobar(PeraltePista.pendiente(1, m) > PeraltePista.pendiente(0, m), "arriba es más empinado que abajo")
prueba.comprobar(cerca(PeraltePista.altura(0.5, 0, m), 0), "sin peralte, plano")

-- Puntos del arco: la curva 1 del Óvalo empieza en (85, -195) y en la mitad
-- pasa por (0, -280).
local O = ConfiguracionPista.Pistas[#ConfiguracionPista.Pistas] :: any
prueba.igual(O.Nombre, "Óvalo del Pelero", "el Óvalo es la última pista")
local curva = O.Peralte.Curvas[1]
local x, z = PeraltePista.punto(curva, 0, 0)
prueba.comprobar(cerca(x, 85) and cerca(z, -195), "el arco empieza en la punta de la recta")
x, z = PeraltePista.punto(curva, 0.5, 0)
prueba.comprobar(cerca(x, 0) and cerca(z, -280), "a la mitad del arco, lo más lejos")
x, z = PeraltePista.punto(curva, 0.5, 10)
prueba.comprobar(cerca(z, -290), "hacia afuera es más lejos del centro")

-- alturaEn: en la mitad de la curva, arriba alto y abajo plano; en las rectas, 0.
local mO: PeraltePista.Medidas = { Ancho = ConfiguracionPista.Ancho, AlturaMaxima = O.Peralte.AlturaMaxima, PendienteAbajo = O.Peralte.PendienteAbajo, Transicion = O.Peralte.Transicion }
prueba.comprobar(cerca(PeraltePista.alturaEn(O.Peralte.Curvas, mO, 0, -195 - 85 - 20), mO.AlturaMaxima), "borde de afuera de la curva 1")
prueba.comprobar(cerca(PeraltePista.alturaEn(O.Peralte.Curvas, mO, 0, -195 - 85 + 20), 0), "borde de adentro de la curva 1")
prueba.comprobar(cerca(PeraltePista.alturaEn(O.Peralte.Curvas, mO, 0, 195 + 85 + 20), mO.AlturaMaxima), "borde de afuera de la curva 2")
prueba.comprobar(cerca(PeraltePista.alturaEn(O.Peralte.Curvas, mO, 85, 0), 0), "la recta principal es plana")
prueba.comprobar(cerca(PeraltePista.alturaEn(O.Peralte.Curvas, mO, -85, 100), 0), "la recta de enfrente es plana")
prueba.comprobar(cerca(PeraltePista.alturaEn(O.Peralte.Curvas, mO, 0, 0), 0), "el medio del óvalo no es curva")

-- Lo más empinado no pasa de 40° (más, y la mulita se sentiría "contra una
-- pared"), y abajo es suave (menos de 15°): ahí está la línea corta.
local arriba = math.deg(math.atan(PeraltePista.pendiente(1, mO)))
local abajo = math.deg(math.atan(PeraltePista.pendiente(0, mO)))
prueba.comprobar(arriba <= 40, string.format("el peralte es demasiado empinado arriba (%.0f°)", arriba))
prueba.comprobar(abajo <= 15, string.format("el peralte es empinado abajo (%.0f°)", abajo))
-- Arriba el peralte da todo el extra de velocidad (la línea rápida).
local senoArriba = math.sin(math.atan(PeraltePista.pendiente(1, mO)))
prueba.comprobar(senoArriba >= ConfiguracionMulita.Manejo.PeralteInclinacionCompleta, "arriba se llega al extra completo")

prueba.comprobar(PeraltePista.tramoEnCurva(O.Peralte.Curvas, 5), "el tramo 5 es curva")
prueba.comprobar(not PeraltePista.tramoEnCurva(O.Peralte.Curvas, 2), "el tramo 2 es recta")

prueba.terminar()
