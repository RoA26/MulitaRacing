--!strict
-- ReglasTripleAcierto
-- Las cuentas del poder "Triple acierto", sin Roblox (se prueban fuera del
-- juego; la configuración llega como argumento):
--   - armar las tres pruebas (cuándo abre y cierra cada una, dónde está la
--     zona, qué tan rápido gira la aguja);
--   - dónde está la aguja en un momento dado;
--   - juzgar un toque, con margen por el lag;
--   - el premio según los aciertos y el plan de una IA.
--
-- Ángulos en grados, desde arriba y en el sentido del reloj. La aguja arranca
-- en 0 cuando abre la prueba.

local ReglasTripleAcierto = {}

export type ConfigPrueba = { Ancho: number, Velocidad: number, Vueltas: number }
export type ConfigPremio = { Extra: number, Duracion: number }
export type Config = {
	Aviso: number,
	Pausa: number,
	Pruebas: { ConfigPrueba },
	CentroDesde: number,
	CentroHasta: number,
	MargenLagMinimo: number,
	MargenLagMaximo: number,
	Premios: { ConfigPremio },
	IA: { [string]: { number } },
}

export type Prueba = {
	abre: number,
	cierra: number,
	-- Centro y ancho de la zona (grados).
	centro: number,
	ancho: number,
	-- Grados por segundo de la aguja.
	velocidad: number,
	-- nil = todavía no respondió; true/false = acertó o falló.
	resultado: boolean?,
}

export type Estado = {
	pruebas: { Prueba },
	termina: number,
}

-- Las tres pruebas, una detrás de otra, empezando "inicio" (hora del
-- servidor). La zona de cada una cae al azar entre CentroDesde y CentroHasta.
function ReglasTripleAcierto.nuevo(inicio: number, aleatorio: () -> number, C: Config): Estado
	local pruebas: { Prueba } = {}
	local hora = inicio + C.Aviso
	for _, datos in C.Pruebas do
		local duracion = datos.Vueltas * 360 / datos.Velocidad
		table.insert(pruebas, {
			abre = hora,
			cierra = hora + duracion,
			centro = C.CentroDesde + aleatorio() * (C.CentroHasta - C.CentroDesde),
			ancho = datos.Ancho,
			velocidad = datos.Velocidad,
			resultado = nil,
		})
		hora += duracion + C.Pausa
	end
	return { pruebas = pruebas, termina = hora - C.Pausa }
end

-- Dónde está la aguja (0 a 360) en la hora "t". Antes de abrir, en 0.
function ReglasTripleAcierto.angulo(prueba: Prueba, t: number): number
	local pasado = math.max(t - prueba.abre, 0)
	return (pasado * prueba.velocidad) % 360
end

-- ¿Ese ángulo cae dentro de la zona? (sirve aunque la zona cruce el 0)
function ReglasTripleAcierto.enZona(prueba: Prueba, angulo: number): boolean
	local diferencia = (angulo - prueba.centro + 180) % 360 - 180
	return math.abs(diferencia) <= prueba.ancho / 2
end

-- La prueba que está abierta en la hora "t" (o nil).
function ReglasTripleAcierto.abierta(estado: Estado, t: number): number?
	for i, prueba in estado.pruebas do
		if t >= prueba.abre and t <= prueba.cierra then
			return i
		end
	end
	return nil
end

-- El margen por lag de un jugador: su ping, entre los dos topes.
function ReglasTripleAcierto.margen(ping: number?, C: Config): number
	local p = if typeof(ping) == "number" and ping == ping then ping else 0
	return math.clamp(p, C.MargenLagMinimo, C.MargenLagMaximo)
end

-- Juzga un toque. "horaCliente" es cuándo dice el cliente que apretó (con el
-- reloj del servidor); "ahora", cuándo llegó el mensaje. No se le cree del
-- todo: la hora se recorta para que no sea del futuro ni más vieja que el
-- margen por lag. Así, con lag, el toque se juzga donde estaba la aguja
-- cuando el jugador la vio, y un tramposo solo puede "correrlo" un margen
-- chico hacia atrás.
-- Devuelve el número de la prueba y "acierto" o "fallo", o nil si no había
-- ninguna prueba abierta (o ya había respondido esa).
function ReglasTripleAcierto.responder(estado: Estado, horaCliente: any, ahora: number, margen: number, C: Config): (number?, string?)
	local m = math.clamp(margen, 0, C.MargenLagMaximo)
	local hora = if typeof(horaCliente) == "number" and horaCliente == horaCliente then horaCliente else ahora
	hora = math.clamp(hora, ahora - m, ahora)
	local indice = ReglasTripleAcierto.abierta(estado, hora)
	if indice == nil then
		return nil, nil
	end
	local prueba = estado.pruebas[indice]
	if prueba.resultado ~= nil then
		return nil, nil
	end
	local acierta = ReglasTripleAcierto.enZona(prueba, ReglasTripleAcierto.angulo(prueba, hora))
	prueba.resultado = acierta
	return indice, if acierta then "acierto" else "fallo"
end

-- Cierra como fallo las pruebas que ya pasaron sin respuesta (hasta "ahora"
-- menos el margen máximo, por si el toque viene en camino). Devuelve los
-- números de las que cerró.
function ReglasTripleAcierto.cerrarVencidas(estado: Estado, ahora: number, C: Config): { number }
	local cerradas = {}
	for i, prueba in estado.pruebas do
		if prueba.resultado == nil and ahora > prueba.cierra + C.MargenLagMaximo then
			prueba.resultado = false
			table.insert(cerradas, i)
		end
	end
	return cerradas
end

function ReglasTripleAcierto.terminado(estado: Estado, ahora: number, C: Config): boolean
	return ahora > estado.termina + C.MargenLagMaximo
end

function ReglasTripleAcierto.aciertos(estado: Estado): number
	local n = 0
	for _, prueba in estado.pruebas do
		if prueba.resultado == true then
			n += 1
		end
	end
	return n
end

-- El premio por esa cantidad de aciertos (nil con 0).
function ReglasTripleAcierto.premio(aciertos: number, C: Config): ConfigPremio?
	if aciertos <= 0 then
		return nil
	end
	return C.Premios[math.min(aciertos, #C.Premios)]
end

-- Qué hará una IA en cada prueba: true = acierta. Según su dificultad.
function ReglasTripleAcierto.planIA(dificultad: string?, aleatorio: () -> number, C: Config): { boolean }
	local probabilidades = C.IA[dificultad or "Normal"] or C.IA.Normal
	local plan = {}
	for i = 1, #C.Pruebas do
		table.insert(plan, aleatorio() < (probabilidades[i] or 0))
	end
	return plan
end

-- Para una IA que acierta: el momento en que la aguja pasa por el centro de
-- la zona. (La que falla no aprieta: la prueba se cierra sola como fallo.)
function ReglasTripleAcierto.momentoIA(prueba: Prueba): number
	return prueba.abre + prueba.centro / prueba.velocidad
end

return ReglasTripleAcierto
