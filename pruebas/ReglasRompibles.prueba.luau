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
	local apariencias = { tipo }
	for _, otra in tipo.Apariencias or {} do
		table.insert(apariencias, otra)
	end
	if tipo.Laterales ~= nil then
		prueba.igual(#tipo.Laterales, #tipo.Tramos, pista.Nombre .. ": un lateral por objeto")
	end
	-- Las cajas de cada tramo (para no poner un objeto en el carril de una).
	local conCajas: { [number]: boolean } = {}
	for _, filaCajas in pista.CajasPoder do
		conCajas[filaCajas.Tramo] = true
	end
	local peralte = (pista :: any).Peralte
	for n, tramo in tipo.Tramos do
		local aspecto = apariencias[(n - 1) % #apariencias + 1]
		local alto, radio = ReglasRompibles.medidas(aspecto.Forma, aspecto.Tamano.X, aspecto.Tamano.Y, aspecto.Tamano.Z)
		local lateral = ReglasRompibles.lateralDe(n, tipo.Laterales, Config.Lateral)
		-- Entra en el camino, sin tocar el muro. En una curva con peralte el
		-- arco se aleja de la cuerda hasta ~3 studs: se deja ese margen.
		local margen = 0
		if peralte ~= nil then
			for _, curva in peralte.Curvas do
				if tramo >= curva.TramoDesde and tramo <= curva.TramoHasta then
					margen = 3
				end
			end
		end
		prueba.comprobar(math.abs(lateral) + radio + margen < ConfiguracionPista.Ancho / 2, string.format("%s: el objeto %d queda dentro del camino", pista.Nombre, n))
		-- Es chico: no tapa la vista de la pista.
		prueba.comprobar(alto <= 5, pista.Nombre .. ": el objeto es bajo")
		prueba.comprobar(aspecto.Forma == "Block" or aspecto.Forma == "Ball" or aspecto.Forma == "Cylinder", pista.Nombre .. ": forma conocida")
		-- No se confunde con las cajas de poderes de su tramo: ninguno queda
		-- en el mismo carril que una caja.
		if conCajas[tramo] then
			for _, lateralCaja in ConfiguracionPoderes.Cajas.Laterales do
				prueba.comprobar(math.abs(lateral - lateralCaja) >= ConfiguracionPoderes.Cajas.RadioRecoger, string.format("%s: el objeto %d está en el carril de una caja", pista.Nombre, n))
			end
		end
	end
end

-- El lateral de siempre (el que alterna) también queda lejos de los carriles
-- de las cajas (las cajas están más al centro).
for _, lateral in ConfiguracionPoderes.Cajas.Laterales do
	prueba.comprobar(math.abs(math.abs(lateral) - Config.Lateral) >= ConfiguracionPoderes.Cajas.RadioRecoger, "rompible lejos del carril de una caja")
end
prueba.comprobar(Config.Vuelo.Duracion <= 2, "los que vuelan desaparecen pronto")
prueba.igual(ReglasRompibles.lateralDe(3, { 5, -6, 7 }, 17), 7, "lateral de la lista")
prueba.igual(ReglasRompibles.lateralDe(2, nil, 17), -17, "lateral alternado")
local alto, radio = ReglasRompibles.medidas("Cylinder", 3.4, 3, 3)
prueba.comprobar(alto == 3.4 and radio == 1.5, "medidas de un cilindro parado")

-- Los pedazos duran poco (no se acumulan) y son pocos.
prueba.comprobar(Config.DuracionPedazos <= 2, "los pedazos desaparecen pronto")
prueba.comprobar(Config.Pedazos <= 12, "pocos pedazos por objeto")
prueba.comprobar(Config.TiempoReaparicion > 0, "vuelven a aparecer")

prueba.terminar()
