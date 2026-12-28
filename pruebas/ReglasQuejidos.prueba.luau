--!strict
-- Prueba de ReglasQuejidos con la configuración real.

local Prueba = require("./Prueba")
local ReglasQuejidos = require("../src/shared/ReglasQuejidos")
local ConfiguracionSonido = require("../.herramientas/pruebas/ConfiguracionSonido")

local prueba = Prueba.nueva("ReglasQuejidos")
local Q = ConfiguracionSonido.Quejidos

-- ── Sin repetir el anterior ──
do
	local e = ReglasQuejidos.nuevoEstado()
	local lista = { 11, 22, 33 }
	local siempre1 = function(_n: number): number
		return 1
	end
	local anterior = nil
	for _ = 1, 30 do
		local id = ReglasQuejidos.elegir(e, lista, siempre1)
		prueba.comprobar(id ~= nil and id ~= anterior, "nunca repite el anterior")
		anterior = id
	end
	-- Un azar simple y repetible (fuera de Roblox no hay Random).
	local semilla = 12345
	anterior = nil
	for _ = 1, 200 do
		local id = ReglasQuejidos.elegir(e, lista, function(n: number): number
			semilla = (semilla * 1103515245 + 12345) % 2147483648
			return semilla % n + 1
		end)
		prueba.comprobar(id ~= anterior, "al azar tampoco repite")
		anterior = id
	end
	prueba.igual(ReglasQuejidos.elegir(e, {}, siempre1), nil, "lista vacía: nada (se usa el sonido de siempre)")
	prueba.igual(ReglasQuejidos.elegir(e, { 0, 0 }, siempre1), nil, "lista con ceros: nada")
	local uno = ReglasQuejidos.nuevoEstado()
	prueba.igual(ReglasQuejidos.elegir(uno, { 7 }, siempre1), 7, "con uno solo suena ese")
	prueba.igual(ReglasQuejidos.elegir(uno, { 7 }, siempre1), 7, "y se repite (no hay otro)")
end

-- ── Esperas y máximo a la vez ──
do
	local e = ReglasQuejidos.nuevoEstado()
	prueba.comprobar(ReglasQuejidos.puede(e, "A", 10, 0, Q), "el primero suena")
	ReglasQuejidos.anotar(e, "A", 10)
	prueba.comprobar(not ReglasQuejidos.puede(e, "B", 10 + Q.EsperaEntreTodos / 2, 0, Q), "otro corredor espera un poquito")
	prueba.comprobar(ReglasQuejidos.puede(e, "B", 10 + Q.EsperaEntreTodos + 0.01, 0, Q), "pasada la espera, suena")
	prueba.comprobar(not ReglasQuejidos.puede(e, "A", 10 + Q.EsperaPorCorredor / 2, 0, Q), "el mismo corredor espera más")
	prueba.comprobar(ReglasQuejidos.puede(e, "A", 10 + Q.EsperaPorCorredor + 0.01, 0, Q), "y después vuelve a sonar")
	prueba.comprobar(not ReglasQuejidos.puede(e, "C", 100, Q.MaximoALaVez, Q), "con el máximo sonando, no suena otro")
	prueba.comprobar(Q.MaximoALaVez >= 1 and Q.MaximoALaVez <= 4, "pocos a la vez")
end

-- 8 corredores golpeados en el mismo segundo: suenan pocos.
do
	local e = ReglasQuejidos.nuevoEstado()
	local sonaron = 0
	for i = 1, 8 do
		local t = 50 + i * 0.05
		if ReglasQuejidos.puede(e, "C" .. i, t, 0, Q) then
			ReglasQuejidos.anotar(e, "C" .. i, t)
			sonaron += 1
		end
	end
	prueba.comprobar(sonaron <= 4, "8 golpes juntos no hacen 8 quejidos")
end

-- ── Tono ──
for _, u in { 0, 0.25, 0.5, 1 } do
	local t = ReglasQuejidos.tono(1, u, Q)
	prueba.comprobar(t >= 1 - Q.VariacionTono - 1e-9 and t <= 1 + Q.VariacionTono + 1e-9, "el tono varía poco")
end
prueba.comprobar(ReglasQuejidos.tono(1, 0, Q) < ReglasQuejidos.tono(1, 1, Q), "y varía de verdad")

-- ── Grupos ──
prueba.igual(ReglasQuejidos.grupoGolpe(20, false, Q.SubidaVolando), "GolpeLeve", "el rebuzno empuja: golpe leve")
prueba.igual(ReglasQuejidos.grupoGolpe(60, false, Q.SubidaVolando), "SalirVolando", "el martillo lanza: sale volando")
prueba.igual(ReglasQuejidos.grupoGolpe(20, true, Q.SubidaVolando), "TumbadoFinal", "en el último tramo, el grupo del final")
for _, grupo in { "GolpeLeve", "SalirVolando", "Caida", "TumbadoFinal" } do
	prueba.comprobar(typeof(Q.Grupos[grupo]) == "table", "existe la lista " .. grupo)
end

prueba.terminar()
