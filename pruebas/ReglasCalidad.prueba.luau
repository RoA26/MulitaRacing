--!strict
-- Prueba de ReglasCalidad y ConfiguracionGraficos: la calidad automática baja
-- si va lento, sube si va sobrado, no salta por un tirón, y ningún nivel
-- esconde cosas del juego (solo cambia cómo se dibuja).

local Prueba = require("./Prueba")
local ReglasCalidad = require("../src/shared/ReglasCalidad")
local ConfiguracionGraficos = require("../.herramientas/pruebas/ConfiguracionGraficos")

local prueba = Prueba.nueva("ReglasCalidad")
local G = ConfiguracionGraficos :: any
local C = G.Automatica
local cantidad = #G.Orden

-- Avanza "segundos" a "fps", de a 0,1 s. Devuelve cuántas veces cambió.
local function correr(estado, fps: number, segundos: number): number
	local cambios = 0
	for _ = 1, math.round(segundos / 0.1) do
		if ReglasCalidad.paso(estado, fps, 0.1, cantidad, C) then
			cambios += 1
		end
	end
	return cambios
end

-- Va lento: baja de a un nivel, hasta el último y no más.
local e = ReglasCalidad.nuevo(1)
correr(e, 25, C.SegundosParaBajar + 0.2)
prueba.igual(e.indice, 2, "no bajó a Media yendo lento")
correr(e, 25, 60)
prueba.igual(e.indice, cantidad, "no llegó a Baja yendo lento")

-- Un tirón corto (menos que SegundosParaBajar) no baja nada.
local t = ReglasCalidad.nuevo(1)
correr(t, 20, C.SegundosParaBajar - 0.5)
correr(t, 50, 1)
correr(t, 20, C.SegundosParaBajar - 0.5)
prueba.igual(t.indice, 1, "un tirón corto bajó la calidad")

-- Va sobrado: sube, pero más despacio de lo que baja.
local s = ReglasCalidad.nuevo(cantidad)
correr(s, 60, C.SegundosParaBajar + 0.2)
prueba.igual(s.indice, cantidad, "subió tan rápido como baja")
correr(s, 60, C.SegundosParaSubir)
prueba.igual(s.indice, cantidad - 1, "no subió yendo sobrado")
correr(s, 60, 200)
prueba.igual(s.indice, 1, "no llegó a Alta yendo sobrado")

-- En el medio (va bien) se queda donde está.
local m = ReglasCalidad.nuevo(2)
prueba.igual(correr(m, (C.BajarDebajoDe + C.SubirArribaDe) / 2, 120), 0, "cambió yendo bien")

-- No salta de un lado a otro: con un juego que alterna lento y sobrado cada
-- 2 s, casi no cambia.
local a = ReglasCalidad.nuevo(2)
local cambios = 0
for _ = 1, 30 do
	cambios += correr(a, 20, 2)
	cambios += correr(a, 60, 2)
end
prueba.comprobar(cambios <= 1, "salta de nivel con un juego desparejo: " .. cambios)

prueba.comprobar(C.SubirArribaDe > C.BajarDebajoDe, "los umbrales se cruzan")
prueba.comprobar(C.SegundosParaSubir > C.SegundosParaBajar, "sube más rápido de lo que baja")
prueba.comprobar(G.Niveles[C.Inicial] ~= nil, "la automática empieza en un nivel que no existe")

-- Los niveles solo traen campos de dibujo (ninguno esconde muros, árboles,
-- cajas ni corredores) y van de mejor a peor.
local PERMITIDOS = {
	DistanciaAnimar = true, DistanciaRuedas = true, DistanciaDetalle = true,
	SombrasCarromulas = true, SombrasPaisaje = true, Sombras = true,
	Bloom = true, SunRays = true, DepthOfField = true, Particulas = true,
}
local anterior = nil
for _, nombre in G.Orden do
	local n = G.Niveles[nombre]
	prueba.comprobar(n ~= nil, "falta el nivel " .. nombre)
	for campo in n do
		prueba.comprobar(PERMITIDOS[campo] == true, nombre .. ": campo que no es de dibujo " .. campo)
	end
	if anterior ~= nil then
		prueba.comprobar(n.DistanciaDetalle <= anterior.DistanciaDetalle and n.DistanciaAnimar <= anterior.DistanciaAnimar,
			nombre .. " dibuja más que el nivel anterior")
	end
	anterior = n
end

prueba.terminar()
