--!strict
-- Prueba de ReglasManejo: las dos opciones de "Manejo", las teclas que
-- quedaron apretadas y el cambio de opción a mitad de carrera.

local Prueba = require("./Prueba")
local ReglasManejo = require("../src/shared/ReglasManejo")

local prueba = Prueba.nueva("ReglasManejo")
local papel = ReglasManejo.papel

-- ── Opciones ──
prueba.igual(ReglasManejo.normalizar(nil), "WASD", "sin nada guardado: WASD")
prueba.igual(ReglasManejo.normalizar("Flechas"), "Flechas", "Flechas guardada")
prueba.igual(ReglasManejo.normalizar("Turbo"), "WASD", "algo raro: WASD")
prueba.igual(ReglasManejo.siguiente("WASD"), "Flechas", "alterna a Flechas")
prueba.igual(ReglasManejo.siguiente("Flechas"), "WASD", "y vuelve a WASD")

-- ── Fuera del duelo, las dos manejan (con cualquier opción) ──
for _, opcion in ReglasManejo.Opciones do
	for _, tecla in { "W", "A", "S", "D", "Up", "Left", "Down", "Right", "DPadLeft", "DPadRight" } do
		prueba.igual(papel(tecla, opcion, false), "maneja", tecla .. " maneja fuera del duelo con " .. opcion)
	end
	prueba.igual(papel("DPadUp", opcion, false), nil, "la cruz arriba no hace nada fuera del duelo")
	prueba.igual(papel("E", opcion, false), nil, "otras teclas no son de manejo")
end

-- ── En el duelo, las elegidas manejan y las otras responden ──
for _, tecla in { "W", "A", "S", "D" } do
	prueba.igual(papel(tecla, "WASD", true), "maneja", tecla .. " maneja en el duelo con WASD")
	prueba.igual(papel(tecla, "Flechas", true), "responde", tecla .. " responde en el duelo con Flechas")
end
for _, tecla in { "Up", "Left", "Down", "Right" } do
	prueba.igual(papel(tecla, "WASD", true), "responde", tecla .. " responde en el duelo con WASD")
	prueba.igual(papel(tecla, "Flechas", true), "maneja", tecla .. " maneja en el duelo con Flechas")
end
for _, tecla in { "DPadUp", "DPadLeft", "DPadDown", "DPadRight" } do
	prueba.igual(papel(tecla, "WASD", true), "responde", "la cruz responde en el duelo: " .. tecla)
end

-- ── Manejo con teclas ──
local function manejo(estado, apretadas, opcion, enDuelo)
	return ReglasManejo.manejo(estado, apretadas, opcion, enDuelo)
end
do
	local e = ReglasManejo.nuevoEstado()
	local giro, acelerar, frenar = manejo(e, { W = true, A = true }, "WASD", false)
	prueba.comprobar(giro == 1 and acelerar and not frenar, "W + A: acelera y gira a la izquierda")
	giro, acelerar = manejo(e, { Up = true, Right = true }, "WASD", false)
	prueba.comprobar(giro == -1 and acelerar, "fuera del duelo las flechas también manejan")
	giro = manejo(e, { A = true, D = true }, "WASD", false)
	prueba.igual(giro, 0, "izquierda y derecha juntas se anulan")
end
do
	-- En el duelo con WASD: WASD maneja, las flechas no mueven la mulita.
	local e = ReglasManejo.nuevoEstado()
	manejo(e, {}, "WASD", true)
	local giro, acelerar = manejo(e, { W = true, Left = true }, "WASD", true)
	prueba.comprobar(giro == 0 and acelerar, "duelo con WASD: W acelera, la flecha no gira")
	prueba.igual(ReglasManejo.respuesta(e, "Left", "WASD"), "Izquierda", "duelo con WASD: la flecha responde")
	prueba.igual(ReglasManejo.respuesta(e, "A", "WASD"), nil, "duelo con WASD: A no responde")
	-- Con Flechas, al revés.
	local f = ReglasManejo.nuevoEstado()
	manejo(f, {}, "Flechas", true)
	giro, acelerar = manejo(f, { Up = true, A = true }, "Flechas", true)
	prueba.comprobar(giro == 0 and acelerar, "duelo con Flechas: arriba acelera, A no gira")
	prueba.igual(ReglasManejo.respuesta(f, "A", "Flechas"), "Izquierda", "duelo con Flechas: A responde")
	prueba.igual(ReglasManejo.respuesta(f, "Up", "Flechas"), nil, "duelo con Flechas: la flecha no responde")
	prueba.igual(ReglasManejo.respuesta(f, "DPadDown", "Flechas"), "Abajo", "la cruz responde")
end

-- ── Teclas sostenidas al empezar el duelo ──
do
	local e = ReglasManejo.nuevoEstado()
	-- Antes del duelo: maneja con la flecha izquierda y W.
	local giro = manejo(e, { Left = true, W = true }, "WASD", false)
	prueba.igual(giro, 1, "antes del duelo la flecha gira")
	-- Empieza el duelo con las dos todavía apretadas.
	local acelerar
	giro, acelerar = manejo(e, { Left = true, W = true }, "WASD", true)
	prueba.igual(giro, 0, "la flecha sostenida no deja la mulita girando")
	prueba.comprobar(acelerar, "W sostenida sigue acelerando (manejaba y sigue manejando)")
	prueba.igual(ReglasManejo.respuesta(e, "Left", "WASD"), nil, "la flecha sostenida no cuenta como respuesta")
	-- La suelta y la vuelve a apretar: ahora sí responde.
	manejo(e, { W = true }, "WASD", true)
	prueba.igual(ReglasManejo.respuesta(e, "Left", "WASD"), "Izquierda", "al soltarla y apretarla, responde")
end
do
	-- Una tecla de responder sostenida al TERMINAR el duelo no gira.
	local e = ReglasManejo.nuevoEstado()
	manejo(e, {}, "WASD", true)
	local giro = manejo(e, { Right = true }, "WASD", true)
	prueba.igual(giro, 0, "en el duelo la flecha no gira")
	giro = manejo(e, { Right = true }, "WASD", false)
	prueba.igual(giro, 0, "al terminar, la flecha que seguía apretada no gira")
	manejo(e, {}, "WASD", false)
	giro = manejo(e, { Right = true }, "WASD", false)
	prueba.igual(giro, -1, "soltándola y apretándola, vuelve a manejar: todo normal")
end
do
	-- La cruz del mando sostenida al empezar.
	local e = ReglasManejo.nuevoEstado()
	manejo(e, { DPadLeft = true }, "WASD", false)
	local giro = manejo(e, { DPadLeft = true }, "WASD", true)
	prueba.igual(giro, 0, "la cruz sostenida no gira en el duelo")
	prueba.igual(ReglasManejo.respuesta(e, "DPadLeft", "WASD"), nil, "ni responde hasta soltarla")
end

-- ── Cambio de opción a mitad de carrera ──
do
	local e = ReglasManejo.nuevoEstado()
	-- Fuera del duelo cambiar la opción no cambia nada: las dos manejan.
	manejo(e, { A = true }, "WASD", false)
	local giro = manejo(e, { A = true }, "Flechas", false)
	prueba.igual(giro, 1, "fuera del duelo, cambiar la opción no corta el giro")
	-- En medio de un duelo, con A apretada (manejando con WASD), pasa a
	-- Flechas: A ahora respondería, pero está sostenida, así que no cuenta.
	manejo(e, {}, "WASD", true)
	manejo(e, { A = true }, "WASD", true)
	giro = manejo(e, { A = true }, "Flechas", true)
	prueba.igual(giro, 0, "A sostenida ya no gira con Flechas")
	prueba.igual(ReglasManejo.respuesta(e, "A", "Flechas"), nil, "ni cuenta como respuesta")
	manejo(e, {}, "Flechas", true)
	prueba.igual(ReglasManejo.respuesta(e, "A", "Flechas"), "Izquierda", "apretándola de nuevo, responde")
	local acelerar
	giro, acelerar = manejo(e, { Up = true, Left = true }, "Flechas", true)
	prueba.comprobar(giro == 1 and acelerar, "y las flechas manejan")
	-- Vuelve a WASD sin soltar las flechas: dejan de manejar hasta soltarlas.
	giro, acelerar = manejo(e, { Up = true, Left = true }, "WASD", true)
	prueba.comprobar(giro == 0 and not acelerar, "de vuelta a WASD, las flechas sostenidas no manejan")
end

-- ── La ayuda del duelo ──
prueba.igual(ReglasManejo.ayuda(1, -1, 0.5), 1, "si el jugador gira, manda él")
prueba.igual(ReglasManejo.ayuda(-0.3, 1, 0.5), -0.3, "aunque gire poquito con la palanca")
prueba.igual(ReglasManejo.ayuda(0, 1, 0.5), 0.5, "sin tocar, la ayuda gira con tope")
prueba.igual(ReglasManejo.ayuda(0, -0.2, 0.5), -0.2, "una corrección chica pasa entera")
prueba.comprobar(math.abs(ReglasManejo.ayuda(0, -9, 0.5)) < 1, "la ayuda nunca gira tanto como el jugador")

prueba.terminar()
