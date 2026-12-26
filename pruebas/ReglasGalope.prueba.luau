--!strict
-- Prueba de ReglasGalope con los números reales de ConfiguracionMulita.Galope.
-- Comprueba, sobre todo, que un doble toque rápido nunca dé turbo.

local Prueba = require("./Prueba")
local ReglasGalope = require("../src/server/ReglasGalope")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasGalope")
local tiempos = ConfiguracionMulita.Galope

-- Recorremos todos los tiempos de 0 a 2 segundos, de milésima en milésima.
for milesimas = 0, 2000 do
	local t = milesimas / 1000
	local resultado = ReglasGalope.clasificar(t, tiempos)
	local texto = string.format("%.3f s → %s", t, resultado)

	-- 1. Antes del tiempo mínimo (doble toque): siempre perdido, nunca turbo.
	if t < tiempos.TiempoMinimoConfirmacion then
		prueba.comprobar(resultado == "Perdido", "doble toque dio turbo: " .. texto)
	end
	-- 2. Perfecto solo dentro de la ventana.
	if resultado == "Perfecto" then
		prueba.comprobar(math.abs(t - tiempos.DuracionAnillo) <= tiempos.VentanaPerfecta, "perfecto fuera de la ventana: " .. texto)
	end
	-- 3. Pasado el atraso máximo: perdido.
	if t > tiempos.DuracionAnillo + tiempos.TiempoMaximoAtraso then
		prueba.comprobar(resultado == "Perdido", "turbo demasiado tarde: " .. texto)
	end
end

-- 4. El perfecto tiene que poder lograrse (el tiempo mínimo no lo tapa).
prueba.comprobar(
	tiempos.TiempoMinimoConfirmacion < tiempos.DuracionAnillo - tiempos.VentanaPerfecta,
	"el tiempo mínimo tapa la ventana perfecta"
)
prueba.igual(ReglasGalope.clasificar(tiempos.DuracionAnillo, tiempos), "Perfecto", "apretar justo")

-- 5. Un doble toque real tarda ~0,15–0,25 s. Aunque el lag separe los dos
-- mensajes 0,1 s más, sigue siendo perdido.
for _, dobleToque in { 0.05, 0.15, 0.25 } do
	prueba.igual(ReglasGalope.clasificar(dobleToque + 0.1, tiempos), "Perdido", "doble toque de " .. dobleToque .. " s con lag")
end

prueba.terminar()
