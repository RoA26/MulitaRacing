--!strict
-- Prueba de ReglasEstamina con los números reales.

local Prueba = require("./Prueba")
local ReglasEstamina = require("../src/server/ReglasEstamina")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasEstamina")
local E = ConfiguracionMulita.Estamina
local G = ConfiguracionMulita.Galope

-- Nunca pasa del máximo ni baja de 0, ni con dt raros.
prueba.igual(ReglasEstamina.recargar(E.Maxima, 10, false, E), E.Maxima, "no pasa del máximo")
prueba.igual(ReglasEstamina.recargar(0, -5, false, E), 0, "dt negativo no resta")
prueba.igual(ReglasEstamina.cobrar(1, E), 0, "cobrar no deja negativo")

-- Galopando no se recarga.
prueba.igual(ReglasEstamina.recargar(10, 1, true, E), 10, "no recarga galopando")

-- De vacía a llena tarda Maxima / RecargaPorSegundo segundos (a 60 cuadros por s).
local estamina, segundos = 0, 0
while estamina < E.Maxima do
	estamina = ReglasEstamina.recargar(estamina, 1 / 60, false, E)
	segundos += 1 / 60
end
prueba.comprobar(math.abs(segundos - E.Maxima / E.RecargaPorSegundo) < 0.05, "tiempo de recarga " .. segundos)

-- Con la barra llena se puede galopar, y no alcanza para un galope extra sin
-- esperar: el galope sigue siendo una decisión.
prueba.comprobar(ReglasEstamina.alcanza(E.Maxima, E), "llena alcanza")
prueba.comprobar(not ReglasEstamina.alcanza(E.CostoGalope - 1, E), "casi alcanza no alcanza")

-- Tres galopes seguidos con la barra llena (lo que pide el súper turbo):
-- cobrar, turbo perfecto sin recarga, espera recargando, y repetir.
estamina = E.Maxima
local logrados = 0
for _ = 1, 3 do
	if ReglasEstamina.alcanza(estamina, E) then
		estamina = ReglasEstamina.cobrar(estamina, E)
		logrados += 1
		estamina = ReglasEstamina.recargar(estamina, G.DuracionAnillo + G.Perfecto.Duracion, true, E)
		estamina = ReglasEstamina.recargar(estamina, G.EsperaEntreGalopes, false, E)
	end
end
prueba.igual(logrados, 3, "tres galopes seguidos con la barra llena")

prueba.terminar()
