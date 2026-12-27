--!strict
-- Prueba de ReglasRompibles y de ConfiguracionRompibles.
-- Se corre con: luau pruebas/ReglasRompibles.prueba.luau

local Prueba = require("./Prueba")
local ReglasRompibles = require("../src/server/ReglasRompibles")
local ConfiguracionRompibles = require("../.herramientas/pruebas/ConfiguracionRompibles")
local ConfiguracionPista = require("../.herramientas/pruebas/ConfiguracionPista")
local ConfiguracionPoderes = require("../.herramientas/pruebas/ConfiguracionPoderes")

local prueba = Prueba.nueva("ReglasRompibles")
local Config = ConfiguracionRompibles

local function cerca(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- Lugar: en un tramo que va hacia -Z (adelante), la derecha es +X.
do
	local x, z = ReglasRompibles.lugar(0, 0, 0, -100, 0.5, 15, 1)
	prueba.comprobar(cerca(x, 15) and cerca(z, -50), "a la derecha de un tramo hacia -Z")
	x, z = ReglasRompibles.lugar(0, 0, 0, -100, 0.5, 15, -1)
	prueba.comprobar(cerca(x, -15) and cerca(z, -50), "a la izquierda de un tramo hacia -Z")
	-- Hacia +X, la derecha es +Z.
	x, z = ReglasRompibles.lugar(0, 0, 100, 0, 0.25, 10, 1)
	prueba.comprobar(cerca(x, 25) and cerca(z, 10), "a la derecha de un tramo hacia +X")
	-- Un tramo sin largo no da números raros.
	x, z = ReglasRompibles.lugar(5, 5, 5, 5, 0.5, 10, 1)
	prueba.comprobar(cerca(x, 5) and cerca(z, 5), "tramo sin largo")
end

prueba.igual(ReglasRompibles.lado(1), 1, "el primero va a la derecha")
prueba.igual(ReglasRompibles.lado(2), -1, "el segundo, a la izquierda")

-- Romper: dentro del objeto más la distancia, sí; más lejos, no.
prueba.comprobar(ReglasRompibles.rompe(0, 0, 2, 2.5), "encima lo rompe")
prueba.comprobar(ReglasRompibles.rompe(4.5, 0, 2, 2.5), "justo en el borde lo rompe")
prueba.comprobar(not ReglasRompibles.rompe(4.6, 0, 2, 2.5), "más lejos no")
prueba.comprobar(ReglasRompibles.rompe(-3, -3, 2, 2.5), "de costado y de atrás también")

-- La configuración de cada pista.
local tramosDeAtajo: { [string]: { [number]: boolean } } = {}
for _, pista in ConfiguracionPista.Pistas do
	local tipo = (Config.PorPista :: any)[pista.Nombre]
	prueba.comprobar(tipo ~= nil, "la pista " .. pista.Nombre .. " tiene objetos rompibles")
	if tipo == nil then
		continue
	end
	local prohibidos: { [number]: boolean } = {}
	for _, atajo in (pista :: any).Atajos or {} do
		prohibidos[atajo.TramoSalida] = true
		prohibidos[atajo.TramoLlegada] = true
	end
	-- Ni en un salto ni en la rampa que lleva a él.
	for _, salto in (pista :: any).Saltos or {} do
		prohibidos[salto.Tramo] = true
		prohibidos[salto.Tramo - 1] = true
	end
	tramosDeAtajo[pista.Nombre] = prohibidos
	prueba.comprobar(#tipo.Tramos >= 4 and #tipo.Tramos <= 12, pista.Nombre .. ": entre 4 y 12 objetos (se ven, y no pesan)")
	for _, tramo in tipo.Tramos do
		prueba.comprobar(tramo >= 1 and tramo <= #pista.Puntos, string.format("%s: el tramo %d existe", pista.Nombre, tramo))
		-- El tramo 1 es el de la largada: nada en la parrilla.
		prueba.comprobar(tramo ~= 1, pista.Nombre .. ": nada en la parrilla de salida")
		prueba.comprobar(not prohibidos[tramo], string.format("%s: el tramo %d es del atajo", pista.Nombre, tramo))
	end
	-- Entra en el camino, sin tocar el muro.
	local mitad = math.max(tipo.Tamano.X, tipo.Tamano.Z) / 2
	prueba.comprobar(Config.Lateral + mitad < ConfiguracionPista.Ancho / 2, pista.Nombre .. ": el objeto queda dentro del camino")
	-- Es chico: no tapa la vista de la pista.
	prueba.comprobar(tipo.Tamano.Y <= 5, pista.Nombre .. ": el objeto es bajo")
	prueba.comprobar(tipo.Forma == "Block" or tipo.Forma == "Ball" or tipo.Forma == "Cylinder", pista.Nombre .. ": forma conocida")
end

-- No se confunden con las cajas de poderes: ninguno queda en el mismo carril
-- que una caja (las cajas están más al centro).
for _, lateral in ConfiguracionPoderes.Cajas.Laterales do
	prueba.comprobar(math.abs(math.abs(lateral) - Config.Lateral) >= ConfiguracionPoderes.Cajas.RadioRecoger, "rompible lejos del carril de una caja")
end

-- Los pedazos duran poco (no se acumulan) y son pocos.
prueba.comprobar(Config.DuracionPedazos <= 2, "los pedazos desaparecen pronto")
prueba.comprobar(Config.Pedazos <= 12, "pocos pedazos por objeto")
prueba.comprobar(Config.TiempoReaparicion > 0, "vuelven a aparecer")

prueba.terminar()
