--!strict
-- Prueba de ReglasDuelo con la configuración real: combinaciones, empate,
-- desconexión, lag y trampas.

local Prueba = require("./Prueba")
local ReglasDuelo = require("../src/server/ReglasDuelo")
local ConfiguracionDuelo = require("../.herramientas/pruebas/ConfiguracionDuelo")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasDuelo")
local C = ConfiguracionDuelo
local T0 = 1000

-- Un azar que se puede repetir (siempre la misma serie).
local function azarFijo(semilla: number): () -> number
	local x = semilla
	return function()
		x = (x * 1103515245 + 12345) % 2147483648
		return x / 2147483648
	end
end

-- Un duelo con la combinación fija ▲ ▶ ▼ ◀ (las primeras 4 de Simbolos).
local function duelo(quien: string): ReglasDuelo.Duelo<string>
	local secuencia = {}
	for i = 1, C.LargoCombinacion do
		secuencia[i] = C.Simbolos[(i - 1) % #C.Simbolos + 1]
	end
	return ReglasDuelo.nuevo(quien, T0, secuencia, C)
end

-- Aprieta la combinación entera, una tecla cada "paso" segundos, desde que se
-- puede reaccionar. "hasta" = cuántas acierta (después se equivoca).
local function apretar(d: ReglasDuelo.Duelo<string>, quien: string, paso: number, hasta: number, desde: number?)
	local t = (desde or d.revela + C.ReaccionMinima) + 0.01
	for i = 1, #d.secuencia do
		local simbolo = d.secuencia[i]
		if i > hasta then
			-- Una equivocada: cualquier otra.
			simbolo = if simbolo == C.Simbolos[1] then C.Simbolos[2] else C.Simbolos[1]
		end
		ReglasDuelo.tecla(d, quien, simbolo, t, C)
		if i > hasta then
			return
		end
		t += paso
	end
end

-- ── Configuración con sentido ─────────────────────────────────────────────────
prueba.comprobar(C.VentanaUnirse + C.TiempoCombinacion <= 2, "la cámara lenta dura cerca de un segundo")
prueba.comprobar(C.FactorLento > 0 and C.FactorLento < 1, "la cámara lenta frena pero no para")
prueba.comprobar(C.CostoEstamina <= ConfiguracionMulita.Estamina.Maxima, "alcanza la estamina para un duelo")
prueba.comprobar(C.LargoCombinacion * C.ExtraPorAcierto <= ConfiguracionMulita.SuperTurbo.VelocidadExtra, "el turbo del duelo no supera al súper turbo")
-- Un jugador humano rápido (0,15 s por tecla) llega a apretar todo a tiempo.
prueba.comprobar(C.ReaccionMinima + C.LargoCombinacion * 0.15 <= C.TiempoCombinacion + C.MargenLag, "da tiempo a apretar toda la combinación")
for nombre, ia in C.IA do
	prueba.comprobar(ia.Acierto > 0 and ia.Acierto < 1, nombre .. ": la IA a veces falla")
	prueba.comprobar(ia.TiempoMinimo >= C.IntervaloMinimo, nombre .. ": la IA no aprieta más rápido de lo permitido")
	prueba.comprobar(C.ReaccionMinima + C.LargoCombinacion * ia.TiempoMaximo <= C.TiempoCombinacion, nombre .. ": la IA llega a tiempo")
end

-- ── Combinaciones al azar ────────────────────────────────────────────────────
do
	local azar = azarFijo(7)
	local vistos: { [string]: boolean } = {}
	for _ = 1, 200 do
		local s = ReglasDuelo.secuencia(azar, C)
		prueba.igual(#s, C.LargoCombinacion, "largo de la combinación")
		for _, simbolo in s do
			prueba.comprobar(table.find(C.Simbolos, simbolo) ~= nil, "símbolo válido")
			vistos[simbolo] = true
		end
	end
	for _, simbolo in C.Simbolos do
		prueba.comprobar(vistos[simbolo] == true, "sale alguna vez " .. simbolo)
	end
	-- Aunque el azar devuelva justo 1 (no debería), no se sale de la lista.
	local s = ReglasDuelo.secuencia(function() return 1 end, C)
	prueba.igual(s[1], C.Simbolos[#C.Simbolos], "azar = 1 no se sale de la lista")
end

-- ── El que acierta todo gana el turbo de sus aciertos ───────────────────────
-- (Con un rival que no acertó nada; un duelo sin rivales se anula: ver
-- "Duelo sin rivales".)
do
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0)
	apretar(d, "ana", 0.15, C.LargoCombinacion)
	local r = ReglasDuelo.resultado(d, C)
	prueba.igual(r.ganador, "ana", "acierta todo: gana")
	prueba.igual(r.aciertos, C.LargoCombinacion, "acierta todo: todos los aciertos")
	prueba.igual(r.extra, C.LargoCombinacion * C.ExtraPorAcierto, "acierta todo: turbo según aciertos")
end

-- ── Quien acierta más acelera más ────────────────────────────────────────────
do
	local d = duelo("ana")
	prueba.comprobar(ReglasDuelo.unir(d, "beto", T0 + 0.1), "beto se une a tiempo")
	apretar(d, "ana", 0.15, 3)
	apretar(d, "beto", 0.15, 1)
	local r = ReglasDuelo.resultado(d, C)
	prueba.igual(r.ganador, "ana", "más aciertos gana")
	prueba.igual(r.extra, 3 * C.ExtraPorAcierto, "turbo de 3 aciertos")
end

-- ── Empate: se anula ─────────────────────────────────────────────────────────
do
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0 + 0.1)
	ReglasDuelo.unir(d, "caro", T0 + 0.2)
	apretar(d, "ana", 0.15, 2)
	apretar(d, "beto", 0.2, 2)
	apretar(d, "caro", 0.15, 1)
	local r = ReglasDuelo.resultado(d, C)
	prueba.igual(r.ganador, nil, "empate arriba: nadie gana")
	prueba.igual(r.empate, true, "empate arriba: se anula")
	prueba.igual(r.extra, 0, "empate: sin turbo")
	-- Empatar más rápido no desempata (el lag no decide).
end
do -- Empate en todo: los dos completan.
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0)
	apretar(d, "ana", 0.12, C.LargoCombinacion)
	apretar(d, "beto", 0.2, C.LargoCombinacion)
	prueba.igual(ReglasDuelo.resultado(d, C).empate, true, "los dos completan: empate")
end
do -- Nadie acierta: nadie gana, y no es "empate".
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0)
	apretar(d, "ana", 0.15, 0)
	apretar(d, "beto", 0.15, 0)
	local r = ReglasDuelo.resultado(d, C)
	prueba.igual(r.ganador, nil, "cero aciertos: nadie gana")
	prueba.igual(r.empate, false, "cero aciertos: no es empate")
end
do -- Un empate abajo no importa: gana el de arriba.
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0)
	ReglasDuelo.unir(d, "caro", T0)
	apretar(d, "ana", 0.15, 3)
	apretar(d, "beto", 0.15, 1)
	apretar(d, "caro", 0.15, 1)
	prueba.igual(ReglasDuelo.resultado(d, C).ganador, "ana", "empate abajo: gana el de arriba")
end

-- ── Unirse ───────────────────────────────────────────────────────────────────
do
	local d = duelo("ana")
	prueba.comprobar(not ReglasDuelo.unir(d, "ana", T0 + 0.1), "no se une dos veces")
	prueba.comprobar(not ReglasDuelo.unir(d, "beto", d.cierraUnion + 0.01), "tarde: no se une")
	prueba.igual(d.cantidad, 1, "sigue uno solo")
	prueba.igual(ReglasDuelo.tecla(d, "beto", C.Simbolos[1], d.revela + 0.3, C), "no participa", "el que no está no aprieta")
end

-- ── Desconexión ──────────────────────────────────────────────────────────────
do -- El que iba ganando se va: gana el otro.
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0)
	apretar(d, "ana", 0.15, 4)
	apretar(d, "beto", 0.15, 2)
	ReglasDuelo.quitar(d, "ana")
	prueba.igual(d.cantidad, 1, "quedó uno")
	prueba.igual(ReglasDuelo.resultado(d, C).ganador, "beto", "se fue el que ganaba: gana el otro")
end
do -- Empatados, uno se va: ya no hay empate.
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0)
	apretar(d, "ana", 0.15, 2)
	apretar(d, "beto", 0.15, 2)
	ReglasDuelo.quitar(d, "beto")
	prueba.igual(ReglasDuelo.resultado(d, C).ganador, "ana", "empate deshecho por desconexión")
end
do -- Se van todos: nadie gana y no se rompe nada.
	local d = duelo("ana")
	ReglasDuelo.quitar(d, "ana")
	ReglasDuelo.quitar(d, "ana")
	prueba.igual(d.cantidad, 0, "quitar dos veces no resta dos")
	prueba.igual(ReglasDuelo.resultado(d, C).ganador, nil, "duelo vacío: nadie gana")
	prueba.igual(ReglasDuelo.tecla(d, "ana", C.Simbolos[1], d.revela + 0.3, C), "no participa", "el que se fue no aprieta")
end

-- ── Duelo sin rivales ────────────────────────────────────────────────────────
do -- Nadie se unió: aunque acierte todo, no gana (sería un turbo y una misión gratis).
	local d = duelo("ana")
	apretar(d, "ana", 0.15, C.LargoCombinacion)
	local r = ReglasDuelo.resultado(d, C)
	prueba.igual(r.ganador, nil, "solo: nadie gana")
	prueba.igual(r.solo, true, "solo: se marca para devolver la estamina")
	prueba.igual(r.extra, 0, "solo: sin turbo")
end
do -- Se unió uno y se fue: el duelo existió, gana el que quedó.
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0)
	ReglasDuelo.quitar(d, "beto")
	apretar(d, "ana", 0.15, 3)
	local r = ReglasDuelo.resultado(d, C)
	prueba.igual(r.ganador, "ana", "el rival se fue: gana el que quedó")
	prueba.igual(r.solo, false, "el rival se fue: no cuenta como solo")
end
do -- Unirse dos veces no cuenta como dos.
	local d = duelo("ana")
	ReglasDuelo.unir(d, "ana", T0)
	prueba.igual(d.unidos, 1, "unirse dos veces no suma dos")
end

-- ── Lag ──────────────────────────────────────────────────────────────────────
do -- Las teclas que llegan tarde, dentro del margen, valen.
	local d = duelo("ana")
	local ultima = d.termina + C.MargenLag - 0.01
	local t = ultima - (C.LargoCombinacion - 1) * 0.1
	for i = 1, C.LargoCombinacion do
		ReglasDuelo.tecla(d, "ana", d.secuencia[i], t, C)
		t += 0.1
	end
	prueba.igual(d.participantes["ana"].aciertos, C.LargoCombinacion, "con lag, dentro del margen: valen")
	prueba.comprobar(not ReglasDuelo.terminado(d, d.termina + C.MargenLag - 0.01, C), "no se cierra antes del margen")
	prueba.comprobar(ReglasDuelo.terminado(d, d.termina + C.MargenLag + 0.01, C), "se cierra después del margen")
end
do -- Fuera del margen no valen, pero tampoco son error.
	local d = duelo("ana")
	prueba.igual(ReglasDuelo.tecla(d, "ana", d.secuencia[1], d.termina + C.MargenLag + 0.01, C), "tarde", "muy tarde: no vale")
	prueba.igual(d.participantes["ana"].fallo, false, "tarde no cuenta como error")
end
do -- Dos jugadores, uno con lag: el lag no lo hace perder si acierta igual.
	local d = duelo("ana")
	ReglasDuelo.unir(d, "beto", T0)
	apretar(d, "ana", 0.15, C.LargoCombinacion)
	apretar(d, "beto", 0.15, C.LargoCombinacion, d.revela + C.ReaccionMinima + 0.25)
	prueba.igual(ReglasDuelo.resultado(d, C).empate, true, "con lag y mismos aciertos: empate (no pierde por lag)")
end

-- ── Trampas ──────────────────────────────────────────────────────────────────
do -- Mandar teclas antes de ver la combinación no sirve.
	local d = duelo("ana")
	prueba.igual(ReglasDuelo.tecla(d, "ana", d.secuencia[1], d.revela - 0.05, C), "temprano", "antes de revelar: no vale")
	prueba.igual(ReglasDuelo.tecla(d, "ana", d.secuencia[1], d.revela + C.ReaccionMinima / 2, C), "temprano", "reacción imposible: no vale")
	prueba.igual(d.participantes["ana"].aciertos, 0, "las tempranas no suman")
	prueba.igual(d.participantes["ana"].fallo, false, "ni cuentan como error")
end
do -- Conexión lenta: las teclas llegan todas juntas (amontonadas por el
	-- lag) aunque se apretaron separadas. Cuentan todas, en orden.
	local d = duelo("ana")
	local t = d.revela + C.ReaccionMinima + 0.3
	for i = 1, C.LargoCombinacion do
		prueba.igual(ReglasDuelo.tecla(d, "ana", d.secuencia[i], t, C), "acierto", "amontonada " .. i .. ": cuenta")
	end
	prueba.igual(d.participantes["ana"].aciertos, C.LargoCombinacion, "todas juntas por el lag: valen todas")
	prueba.igual(d.participantes["ana"].fallo, false, "y no hay error")
end
do -- Dos llegan juntas y la tercera, sola: el orden se respeta.
	local d = duelo("ana")
	local t = d.revela + C.ReaccionMinima + 0.2
	ReglasDuelo.tecla(d, "ana", d.secuencia[1], t, C)
	ReglasDuelo.tecla(d, "ana", d.secuencia[2], t, C)
	prueba.igual(ReglasDuelo.tecla(d, "ana", d.secuencia[3], t + 0.3, C), "acierto", "la tercera es la tercera flecha")
end
do -- Amontonadas justo al final: las que caerían después del margen no valen.
	local d = duelo("ana")
	local t = d.termina + C.MargenLag - C.IntervaloMinimo / 2
	prueba.igual(ReglasDuelo.tecla(d, "ana", d.secuencia[1], t, C), "acierto", "justo antes del final")
	prueba.igual(ReglasDuelo.tecla(d, "ana", d.secuencia[2], t, C), "tarde", "la amontonada cae después del final")
end
do -- Adivinar a lo loco: al primer error se acaba. La combinación no va en
	-- el orden de C.Simbolos (con la de duelo(), probarlas en orden sería
	-- acertar: antes esta prueba pasaba solo porque, por redondeo, algunas
	-- teclas caían como "demasiado rápidas" y se ignoraban).
	local d = ReglasDuelo.nuevo("ana", T0, { "Izquierda", "Abajo", "Derecha", "Arriba", "Abajo" }, C)
	local t = d.revela + C.ReaccionMinima + 0.01
	for _ = 1, 20 do
		for _, simbolo in C.Simbolos do
			ReglasDuelo.tecla(d, "ana", simbolo, t, C)
			t += C.IntervaloMinimo
		end
	end
	prueba.comprobar(d.participantes["ana"].aciertos <= 1, "probar todas: a lo sumo un acierto")
	prueba.igual(d.participantes["ana"].fallo, true, "probar todas: queda afuera")
end
do -- Datos raros del cliente.
	local d = duelo("ana")
	local t = d.revela + 0.3
	prueba.igual(ReglasDuelo.tecla(d, "ana", nil, t, C), "simbolo invalido", "nil")
	prueba.igual(ReglasDuelo.tecla(d, "ana", 5, t, C), "simbolo invalido", "número")
	prueba.igual(ReglasDuelo.tecla(d, "ana", { "Arriba" }, t, C), "simbolo invalido", "tabla")
	prueba.igual(ReglasDuelo.tecla(d, "ana", "Saltar", t, C), "simbolo invalido", "texto que no es flecha")
	prueba.igual(d.participantes["ana"].fallo, false, "lo inválido no cuenta como error")
end
do -- Después de completar, más teclas no suman.
	local d = duelo("ana")
	apretar(d, "ana", 0.12, C.LargoCombinacion)
	ReglasDuelo.tecla(d, "ana", d.secuencia[1], d.termina, C)
	prueba.igual(d.participantes["ana"].aciertos, C.LargoCombinacion, "no se pasa del largo")
end

-- ── IA ───────────────────────────────────────────────────────────────────────
do
	for nombre, ia in C.IA do
		local azar = azarFijo(11)
		local total, completas = 0, 0
		for _ = 1, 2000 do
			local plan = ReglasDuelo.planIA(C.LargoCombinacion, ia.Acierto, ia.TiempoMinimo, ia.TiempoMaximo, azar)
			local aciertos = 0
			local anterior = 0
			for _, p in plan do
				prueba.comprobar(p.espera - anterior >= C.IntervaloMinimo, nombre .. ": intervalo legal")
				anterior = p.espera
				if p.acierta then
					aciertos += 1
				end
			end
			total += aciertos
			if aciertos == C.LargoCombinacion then
				completas += 1
			end
		end
		print(string.format("  %s: %.1f aciertos de media, completa %d%%", nombre, total / 2000, math.floor(completas / 20)))
	end
end

prueba.terminar()
