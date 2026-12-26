--!strict
-- Prueba de ReglasParticipantes: con más jugadores que lugares, todos corren.

local Prueba = require("./Prueba")
local ReglasParticipantes = require("../src/server/ReglasParticipantes")

local prueba = Prueba.nueva("ReglasParticipantes")

-- Con lugar para todos, corren todos, en orden de llegada.
local elegidos = ReglasParticipantes.elegir({ "a", "b", "c" }, {}, 8)
prueba.igual(#elegidos, 3, "con lugar corren todos")
prueba.igual(elegidos[1], "a", "orden de llegada")

-- Simula muchas carreras y revisa que el reparto sea parejo.
local function simular(cantidad: number, cupo: number, carreras: number)
	local jugadores = {}
	for i = 1, cantidad do
		table.insert(jugadores, "j" .. i)
	end
	local corridas: { [string]: number } = {}
	local esperaSeguida: { [string]: number } = {}
	for _ = 1, carreras do
		local carrera = ReglasParticipantes.elegir(jugadores, corridas, cupo)
		prueba.igual(#carrera, math.min(cupo, cantidad), "cupo lleno")
		corridas = ReglasParticipantes.actualizarCorridas(jugadores, carrera, corridas)
		for _, j in jugadores do
			esperaSeguida[j] = if table.find(carrera, j) then 0 else (esperaSeguida[j] or 0) + 1
			-- Nadie espera más carreras seguidas que las necesarias para la rotación.
			local maximoEspera = math.ceil((cantidad - cupo) / cupo)
			prueba.comprobar(esperaSeguida[j] <= maximoEspera, j .. " esperó " .. esperaSeguida[j] .. " seguidas")
		end
	end
	local minimo, maximo = math.huge, 0
	for _, j in jugadores do
		minimo = math.min(minimo, corridas[j] or 0)
		maximo = math.max(maximo, corridas[j] or 0)
	end
	prueba.comprobar(maximo - minimo <= 1, cantidad .. " jugadores: reparto de " .. minimo .. " a " .. maximo)
end
simular(10, 8, 20)
simular(12, 8, 30)
simular(20, 8, 40)

-- Quien llega nuevo empieza con el mínimo de los demás (no con 0).
local nueva = ReglasParticipantes.actualizarCorridas({ "a", "b", "nuevo" }, {}, { a = 7, b = 9, viejo = 3 })
prueba.igual(nueva.nuevo, 7, "el nuevo empieza con el mínimo")
prueba.igual(nueva.viejo, nil, "el que se fue no queda")

prueba.terminar()
