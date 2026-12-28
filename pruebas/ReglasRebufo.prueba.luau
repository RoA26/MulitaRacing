--!strict
-- Prueba de ReglasRebufo con la configuración real.

local Prueba = require("./Prueba")
local ReglasRebufo = require("../src/server/ReglasRebufo")
local ReglasVelocidad = require("../src/server/ReglasVelocidad")
local ConfiguracionEventos = require("../.herramientas/pruebas/ConfiguracionEventos")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasRebufo")
local R = ConfiguracionEventos.Rebufo
local maxima = ConfiguracionMulita.Manejo.VelocidadMaxima

-- Los dos van hacia -Z (como "adelante" en Roblox) a la máxima.
local function detras(ax: number, az: number, bx: number, bz: number, vb: number?, direccionB: number?): boolean
	local angulo = math.rad(direccionB or 0)
	local rapidezB = vb or maxima
	return ReglasRebufo.detras(ax, az, 0, -maxima, bx, bz, math.sin(angulo) * rapidezB, -math.cos(angulo) * rapidezB, R)
end

prueba.comprobar(detras(0, 0, 0, -10), "justo detrás, a 10 studs")
prueba.comprobar(detras(0, 0, 2, -20), "detrás y apenas corrido")
prueba.comprobar(not detras(0, 0, 0, -(R.DistanciaMaxima + 1)), "muy lejos")
prueba.comprobar(not detras(0, 0, 0, -1), "pegado (es un choque, no un rebufo)")
prueba.comprobar(not detras(0, 0, 0, 10), "el otro va atrás")
prueba.comprobar(not detras(0, 0, R.Costado + 1, -10), "muy de costado")
prueba.comprobar(not detras(0, 0, 0, -10, R.VelocidadMinima - 1), "el de adelante va despacio")
prueba.comprobar(not detras(0, 0, 0, -10, nil, 90), "el de adelante va para otro lado")
prueba.comprobar(not detras(0, 0, 0, -10, nil, 180), "el de adelante viene de frente")
prueba.comprobar(not ReglasRebufo.detras(0, 0, 0, -10, 0, -10, 0, -maxima, R), "el de atrás va despacio")
-- En cualquier dirección (no solo hacia -Z): girando todo junto da lo mismo.
for grados = 0, 350, 10 do
	local a = math.rad(grados)
	local dx, dz = math.sin(a), -math.cos(a)
	prueba.comprobar(
		ReglasRebufo.detras(5, 5, dx * maxima, dz * maxima, 5 + dx * 12, 5 + dz * 12, dx * maxima, dz * maxima, R),
		"detrás yendo a " .. grados .. " grados"
	)
end

-- La carga: hace falta estar TiempoCarga detrás; después dura Duracion.
local estado = ReglasRebufo.nuevoEstado()
local dt = 0.1
local t = 0
local pasos = math.floor(R.TiempoCarga / dt + 0.5) - 1
for _ = 1, pasos do
	t += dt
	prueba.comprobar(ReglasRebufo.paso(estado, true, dt, t, R) <= t, "todavía cargando a los " .. t .. " s")
end
t += dt
local hasta = ReglasRebufo.paso(estado, true, dt, t, R)
prueba.cerca(hasta, t + R.Duracion, 1e-9, "cargado: dura Duracion más")
-- Sale de atrás: le dura un rato y después se apaga.
t += dt
prueba.comprobar(ReglasRebufo.paso(estado, false, dt, t, R) > t, "al salir de atrás sigue un rato")
t += R.Duracion
prueba.comprobar(ReglasRebufo.paso(estado, false, dt, t, R) <= t, "después se apaga")
-- Salir un momento corta la carga: hay que cargarlo de nuevo entero.
local otro = ReglasRebufo.nuevoEstado()
ReglasRebufo.paso(otro, true, R.TiempoCarga * 0.9, 1, R)
ReglasRebufo.paso(otro, false, dt, 1.1, R)
prueba.comprobar(ReglasRebufo.paso(otro, true, R.TiempoCarga * 0.9, 1.2, R) <= 1.2, "salir corta la carga")

-- Es chico: ayuda a alcanzar sin reemplazar al galope.
local galope = ConfiguracionMulita.Galope.Perfecto.VelocidadExtra
prueba.comprobar(R.VelocidadExtra > 0 and R.VelocidadExtra <= maxima * 0.2, "el rebufo es chico")
prueba.comprobar(R.VelocidadExtra < galope, "el rebufo es menos que un galope perfecto")
prueba.comprobar(R.Duracion <= 2, "el rebufo dura poco")

-- La validación de velocidad no lo castiga: con rebufo y súper turbo a la
-- vez, lo permitido alcanza.
local V = ConfiguracionMulita.ValidacionVelocidad :: any
local super = ConfiguracionMulita.SuperTurbo.VelocidadExtra
local sinMargen = ReglasVelocidad.velocidadSinMargen(maxima + R.VelocidadExtra, 10, super, {}, 0, V)
prueba.comprobar(ReglasVelocidad.permitida(sinMargen, V) >= maxima + R.VelocidadExtra + super, "rebufo y súper turbo entran en lo permitido")

prueba.terminar()
