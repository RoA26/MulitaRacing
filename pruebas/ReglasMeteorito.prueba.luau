--!strict
-- Prueba de ReglasMeteorito con la configuración real.

local Prueba = require("./Prueba")
local ReglasMeteorito = require("../src/shared/ReglasMeteorito")
local ReglasPoderes = require("../src/server/ReglasPoderes")
local ConfiguracionEventos = require("../.herramientas/pruebas/ConfiguracionEventos")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")
local ConfiguracionPoderes = require("../.herramientas/pruebas/ConfiguracionPoderes")

local prueba = Prueba.nueva("ReglasMeteorito")
local M = ConfiguracionEventos.Meteorito

-- El momento cae siempre dentro de lo configurado.
for i = 0, 10 do
	local m = ReglasMeteorito.momento(M.DesdeFraccion, M.HastaFraccion, function()
		return i / 10
	end)
	prueba.comprobar(m >= M.DesdeFraccion and m <= M.HastaFraccion, "momento dentro del rango")
end
prueba.comprobar(M.DesdeFraccion > 0 and M.HastaFraccion < 1, "no cae en la largada ni en la meta")

-- Uno por carrera, y nunca durante un duelo.
prueba.comprobar(ReglasMeteorito.puedeCaer(false, 0.5, 0.4, false), "llegó el momento")
prueba.comprobar(not ReglasMeteorito.puedeCaer(false, 0.3, 0.4, false), "todavía no")
prueba.comprobar(not ReglasMeteorito.puedeCaer(true, 0.5, 0.4, false), "ya cayó uno")
prueba.comprobar(not ReglasMeteorito.puedeCaer(false, 0.5, 0.4, true), "hay un duelo")

-- A quién le pega.
prueba.comprobar(ReglasMeteorito.alcanza(0, 0, 0, M.Radio, M.Alto), "en el centro")
prueba.comprobar(ReglasMeteorito.alcanza(M.Radio * 0.7, 1, M.Radio * 0.7, M.Radio, M.Alto), "adentro del círculo")
prueba.comprobar(not ReglasMeteorito.alcanza(M.Radio, 0, M.Radio, M.Radio, M.Alto), "afuera del círculo")
prueba.comprobar(not ReglasMeteorito.alcanza(0, M.Alto + 1, 0, M.Radio, M.Alto), "pasa saltando muy alto")
prueba.comprobar(not ReglasMeteorito.alcanza(0, -M.Alto, 0, M.Radio, M.Alto), "está en otro piso, abajo")

-- Se puede esquivar: en el aviso, a la máxima, se recorre más que el radio
-- (te alcanza para salir del círculo de costado o de frente), y el círculo
-- deja lugar en un camino de 40 de ancho.
local maxima = ConfiguracionMulita.Manejo.VelocidadMaxima
prueba.comprobar(maxima * M.Aviso > M.Radio * 2, "da tiempo a esquivarlo")
prueba.comprobar(M.Radio * 2 <= 40 * 0.65, "el círculo deja lugar para pasar por un costado")
prueba.comprobar(M.Aviso >= 1.5 and M.Aviso <= 3, "avisa unos 2 segundos antes")

-- La roca baja desde arriba y llega al piso justo al terminar el aviso.
prueba.cerca(ReglasMeteorito.altura(0, M.Aviso, M.AlturaCaida), M.AlturaCaida, 1e-9, "empieza arriba")
prueba.cerca(ReglasMeteorito.altura(M.Aviso, M.Aviso, M.AlturaCaida), 0, 1e-9, "llega al piso al final")
local anterior = math.huge
for i = 0, 20 do
	local h = ReglasMeteorito.altura(M.Aviso * i / 20, M.Aviso, M.AlturaCaida)
	prueba.comprobar(h <= anterior, "siempre baja")
	anterior = h
end

-- El golpe es como el de los poderes: sube, frena y devuelve el control
-- rápido, sin pasarse del tope de la validación.
local gx, gy, gz = ReglasPoderes.golpe(0, -maxima, M.Frenado, M.Arriba)
prueba.comprobar(gy == M.Arriba and gy > 0, "sale volando hacia arriba")
prueba.comprobar(math.sqrt((gx * gx) + (gz * gz)) <= maxima, "no lo acelera hacia adelante")
prueba.comprobar(M.SinControl <= 1, "devuelve el control rápido")
prueba.comprobar(M.Arriba <= ConfiguracionMulita.ValidacionVelocidad.ExtraMaximoAutorizado, "dentro del tope de la validación")
prueba.comprobar(ConfiguracionPoderes.Equilibrio.ProteccionTrasGolpe > 0, "después del golpe hay protección")

-- El cráter sirve de rampa: el borde sube suave (no es un muro) y dura poco.
local pendiente = math.deg(math.atan(M.AltoBorde / (M.AnchoBorde / 2)))
prueba.comprobar(pendiente <= 35, "el borde es una rampa, no un muro (" .. math.floor(pendiente) .. " grados)")
prueba.comprobar(M.DuracionCrater >= 5 and M.DuracionCrater <= 20, "el cráter dura un rato y desaparece")
prueba.comprobar(M.Tramos >= 8, "el borde es redondo (suficientes tramos)")

prueba.terminar()
