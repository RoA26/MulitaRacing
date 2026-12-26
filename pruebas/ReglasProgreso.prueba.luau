--!strict
-- Prueba de ReglasProgreso con la configuración real: misiones del día,
-- progreso, premios, récords y datos guardados rotos o tramposos.

local Prueba = require("./Prueba")
local ReglasProgreso = require("../src/server/ReglasProgreso")
local ReglasTienda = require("../src/server/ReglasTienda")
local ConfiguracionProgreso = require("../.herramientas/pruebas/ConfiguracionProgreso")
local ConfiguracionPista = require("../.herramientas/pruebas/ConfiguracionPista")
local ConfiguracionTienda = require("../.herramientas/pruebas/ConfiguracionTienda")

local prueba = Prueba.nueva("ReglasProgreso")
local C = ConfiguracionProgreso :: any
local pistas: { string } = {}
for _, p in ConfiguracionPista.Pistas do
	table.insert(pistas, p.Nombre)
end

-- ── Configuración con sentido ────────────────────────────────────────────────
do
	local ids: { [string]: boolean } = {}
	for _, m in C.Misiones do
		prueba.comprobar(not ids[m.Id], "id repetido: " .. m.Id)
		ids[m.Id] = true
		prueba.comprobar(m.Meta >= 1 and m.Meta == math.floor(m.Meta), m.Id .. ": meta entera")
		prueba.comprobar(m.Premio > 0, m.Id .. ": da monedas")
		prueba.comprobar(m.Premio <= ConfiguracionTienda.Premios.PorPosicion[1] * 3, m.Id .. ": premio razonable")
		if m.Pista ~= nil then
			prueba.comprobar(table.find(pistas, m.Pista) ~= nil, m.Id .. ": la pista existe")
			prueba.igual(m.Tipo, "Carreras", m.Id .. ": pista solo en misiones de carreras")
		end
		prueba.comprobar(
			table.find({ "Carreras", "Podio", "Ganar", "Perfectos", "Poderes", "Duelos" }, m.Tipo) ~= nil,
			m.Id .. ": tipo conocido"
		)
		-- Nada de pagar: ninguna misión habla de Robux ni de comprar.
		local texto = string.lower(m.Texto)
		prueba.comprobar(not string.find(texto, "robux") and not string.find(texto, "compra"), m.Id .. ": no pide pagar")
	end
	prueba.comprobar(#C.Misiones >= C.MisionesPorDia, "hay misiones suficientes")
end

-- ── Días ─────────────────────────────────────────────────────────────────────
do
	local base = 1800000000 -- una fecha cualquiera (año 2027)
	local d = ReglasProgreso.dia(base, C)
	prueba.igual(ReglasProgreso.dia(base + 60, C), d, "un minuto después: mismo día")
	-- El día cambia justo a la hora de cambio.
	local inicioDia = (d + 1) * 86400 + C.HoraCambioUTC * 3600
	prueba.igual(ReglasProgreso.dia(inicioDia - 1, C), d, "un segundo antes del cambio")
	prueba.igual(ReglasProgreso.dia(inicioDia, C), d + 1, "al cambio, día siguiente")

	local vistas: { [string]: boolean } = {}
	for dia = d, d + 200 do
		local lista = ReglasProgreso.misionesDelDia(dia, C)
		prueba.igual(#lista, C.MisionesPorDia, "misiones por día")
		local ids: { [string]: boolean } = {}
		for _, m in lista do
			prueba.comprobar(not ids[m.Id], "sin repetir en el mismo día")
			ids[m.Id] = true
			vistas[m.Id] = true
		end
		-- Siempre las mismas para el mismo día (todos los servidores igual).
		local otra = ReglasProgreso.misionesDelDia(dia, C)
		for i, m in lista do
			prueba.igual(otra[i].Id, m.Id, "mismo día, mismas misiones")
		end
	end
	for _, m in C.Misiones do
		prueba.comprobar(vistas[m.Id] == true, "en 200 días sale alguna vez " .. m.Id)
	end
end

-- Busca un día que tenga una misión de este tipo (y pista).
local function diaCon(tipo: string, pista: string?): (number, any)
	for dia = 20000, 21000 do
		for _, m in ReglasProgreso.misionesDelDia(dia, C) do
			if m.Tipo == tipo and m.Pista == pista then
				return dia, m
			end
		end
	end
	error("no hay día con " .. tipo)
end

-- ── Avanzar ──────────────────────────────────────────────────────────────────
do -- Hasta la meta: se cobra una vez sola.
	local dia, m = diaCon("Perfectos")
	local estado = ReglasProgreso.nuevasMisiones(dia)
	local total = 0
	for i = 1, m.Meta + 5 do
		local premio, cumplidas
		estado, premio, cumplidas = ReglasProgreso.avanzar(estado, dia, "Perfectos", 1, nil, C)
		total += premio
		if i == m.Meta then
			prueba.comprobar(#cumplidas >= 1, "se cumple en la meta")
		end
	end
	prueba.igual(total, m.Premio, "el premio se cobra una sola vez")
	prueba.igual(estado.Progreso[m.Id], m.Meta, "el progreso no pasa la meta")
	prueba.igual(estado.Cobradas[m.Id], true, "queda cobrada")
end
do -- Otro tipo no cuenta.
	local dia, m = diaCon("Duelos")
	local estado = ReglasProgreso.avanzar(ReglasProgreso.nuevasMisiones(dia), dia, "Poderes", 1, nil, C)
	prueba.igual(estado.Progreso[m.Id], nil, "otro tipo no suma")
end
do -- Misión de una pista: solo cuenta en esa pista.
	local dia, m = diaCon("Carreras", "Glaciar")
	local estado = ReglasProgreso.nuevasMisiones(dia)
	estado = ReglasProgreso.avanzar(estado, dia, "Carreras", 1, "Pradera", C)
	prueba.igual(estado.Progreso[m.Id], nil, "en otra pista no cuenta")
	estado = ReglasProgreso.avanzar(estado, dia, "Carreras", 1, "Glaciar", C)
	prueba.igual(estado.Progreso[m.Id], 1, "en su pista cuenta")
end
do -- Cambio de día: empieza de cero.
	local dia, m = diaCon("Perfectos")
	local estado = ReglasProgreso.avanzar(ReglasProgreso.nuevasMisiones(dia), dia, "Perfectos", 3, nil, C)
	prueba.igual(estado.Progreso[m.Id], 3, "suma varias de una vez")
	local manana = ReglasProgreso.avanzar(estado, dia + 1, "Nada", 1, nil, C)
	prueba.igual(manana.Dia, dia + 1, "al otro día, estado nuevo")
	prueba.igual(next(manana.Progreso), nil, "al otro día, sin progreso")
end
do -- Cantidades raras no suman ni rompen.
	local dia = diaCon("Perfectos")
	local estado = ReglasProgreso.nuevasMisiones(dia)
	for _, n in { 0, -5, 0 / 0 } do
		local nuevo, premio = ReglasProgreso.avanzar(estado, dia, "Perfectos", n, nil, C)
		prueba.igual(premio, 0, "cantidad rara: sin premio")
		prueba.igual(next(nuevo.Progreso), nil, "cantidad rara: sin progreso")
	end
end
do -- Avanzar no cambia el estado que recibe.
	local dia, m = diaCon("Perfectos")
	local estado = ReglasProgreso.nuevasMisiones(dia)
	ReglasProgreso.avanzar(estado, dia, "Perfectos", 1, nil, C)
	prueba.igual(estado.Progreso[m.Id], nil, "el original queda igual")
end

-- ── Datos guardados ──────────────────────────────────────────────────────────
do
	local dia, m = diaCon("Perfectos")
	prueba.igual(ReglasProgreso.normalizarMisiones(nil, dia, C).Dia, dia, "nil: misiones nuevas")
	prueba.igual(ReglasProgreso.normalizarMisiones("hola", dia, C).Dia, dia, "texto: misiones nuevas")
	local viejo = ReglasProgreso.normalizarMisiones({ Dia = dia - 1, Progreso = { [m.Id] = 3 } }, dia, C)
	prueba.igual(next(viejo.Progreso), nil, "de otro día: de cero")
	local trampa = ReglasProgreso.normalizarMisiones({
		Dia = dia,
		Progreso = { [m.Id] = 99999, Inventada = 5, [1] = 3 },
		Cobradas = { Inventada = true, [m.Id] = "si" },
	}, dia, C)
	prueba.igual(trampa.Progreso[m.Id], m.Meta, "progreso inflado: tope en la meta")
	prueba.igual(trampa.Progreso["Inventada"], nil, "misión inventada: fuera")
	prueba.igual(trampa.Cobradas[m.Id], nil, "cobrada que no es true: fuera")
	local nan = ReglasProgreso.normalizarMisiones({ Dia = dia, Progreso = { [m.Id] = 0 / 0 } }, dia, C)
	prueba.igual(nan.Progreso[m.Id], nil, "NaN: fuera")
end

-- ── Récords ──────────────────────────────────────────────────────────────────
do
	local r = {}
	local mejoro
	r, mejoro = ReglasProgreso.registrarTiempo(r, "Pradera", 90.5, C)
	prueba.comprobar(mejoro, "primer tiempo: récord")
	r, mejoro = ReglasProgreso.registrarTiempo(r, "Pradera", 95, C)
	prueba.comprobar(not mejoro, "más lento: no")
	prueba.igual(r.Pradera, 90.5, "se queda el mejor")
	r, mejoro = ReglasProgreso.registrarTiempo(r, "Pradera", 90.5, C)
	prueba.comprobar(not mejoro, "igual: no es récord")
	r, mejoro = ReglasProgreso.registrarTiempo(r, "Pradera", 80, C)
	prueba.comprobar(mejoro, "más rápido: récord")
	prueba.igual(r.Pradera, 80, "nuevo récord")
	local antes = r
	r, mejoro = ReglasProgreso.registrarTiempo(r, "Cañón", 70, C)
	prueba.igual(antes["Cañón"], nil, "registrar no cambia el original")
	-- Imposibles: no se guardan.
	for _, t in { 1, C.TiempoMinimoValido - 0.01, -10, 0 / 0, math.huge } do
		local _, ok = ReglasProgreso.registrarTiempo({}, "Pradera", t, C)
		prueba.comprobar(not ok, "tiempo imposible no es récord: " .. tostring(t))
	end
	local limpio = ReglasProgreso.normalizarRecords({ Pradera = 85, Inventada = 50, Glaciar = 2, ["Cañón"] = "rapido" }, pistas, C)
	prueba.igual(limpio.Pradera, 85, "récord bueno se queda")
	prueba.igual(limpio["Inventada"], nil, "pista inventada: fuera")
	prueba.igual(limpio.Glaciar, nil, "tiempo imposible guardado: fuera")
	prueba.igual(limpio["Cañón"], nil, "texto: fuera")
	prueba.igual(next(ReglasProgreso.normalizarRecords(nil, pistas, C)), nil, "nil: sin récords")
end
do -- Milésimas: nunca mejor de lo que fue.
	prueba.igual(ReglasProgreso.milesimas(80.1234), 80124, "redondea hacia arriba")
	prueba.igual(ReglasProgreso.milesimas(80.5), 80500, "exacto queda igual")
end

-- ── Los datos nuevos sobreviven a comprar y sumar monedas ────────────────────
do
	local T = ConfiguracionTienda :: any
	local datos = ReglasTienda.normalizar({ Monedas = 1000 }, T)
	datos.Records = { Pradera = 80 }
	datos.Misiones = ReglasProgreso.nuevasMisiones(5)
	local sumados = ReglasTienda.sumar(datos, 10, T)
	prueba.igual(sumados.Records and sumados.Records.Pradera, 80, "sumar monedas conserva los récords")
	prueba.igual(sumados.Misiones and sumados.Misiones.Dia, 5, "sumar monedas conserva las misiones")
	local comprados = ReglasTienda.comprar(datos, T.Orden[1], T)
	prueba.igual(comprados and comprados.Records and comprados.Records.Pradera, 80, "comprar conserva los récords")
end

prueba.terminar()
