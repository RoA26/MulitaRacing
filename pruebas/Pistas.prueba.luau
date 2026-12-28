--!strict
-- Prueba de las 3 pistas de ConfiguracionPista: que cada una sea una carrera
-- válida (largada con lugar para 8, rampa, bajada, curvas, checkpoints en orden)
-- y que ningún tramo se cruce con otro ni las pistas se encimen.

local Prueba = require("./Prueba")
local ConfiguracionPista = require("../.herramientas/pruebas/ConfiguracionPista")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")
local ConfiguracionCarrera = require("../.herramientas/pruebas/ConfiguracionCarrera")

local prueba = Prueba.nueva("Pistas")
local C = ConfiguracionPista

-- Materiales que existen en Roblox (Enum.Material) y usamos en los temas.
local MATERIALES = {
	Ground = true, WoodPlanks = true, Grass = true, Sand = true, Slate = true,
	Glacier = true, Snow = true, Ice = true, SmoothPlastic = true, Rock = true,
	Sandstone = true, Basalt = true, CrackedLava = true, Marble = true,
	Asphalt = true, Concrete = true,
}

type P = { X: number, Y: number, Z: number }

-- Distancia (en el plano) de un punto a un segmento.
local function distanciaPuntoSegmento(px: number, pz: number, a: P, b: P): number
	local dx, dz = b.X - a.X, b.Z - a.Z
	local largo2 = dx * dx + dz * dz
	local t = if largo2 > 0 then math.clamp(((px - a.X) * dx + (pz - a.Z) * dz) / largo2, 0, 1) else 0
	local cx, cz = a.X + dx * t - px, a.Z + dz * t - pz
	return math.sqrt(cx * cx + cz * cz)
end

-- ¿Se cruzan dos segmentos en el plano?
local function seCruzan(a: P, b: P, c: P, d: P): boolean
	local function lado(p: P, q: P, r: P): number
		return (q.X - p.X) * (r.Z - p.Z) - (q.Z - p.Z) * (r.X - p.X)
	end
	local d1, d2 = lado(c, d, a), lado(c, d, b)
	local d3, d4 = lado(a, b, c), lado(a, b, d)
	return (d1 * d2 < 0) and (d3 * d4 < 0)
end

-- Distancia mínima (en el plano) entre dos segmentos.
local function distanciaSegmentos(a: P, b: P, c: P, d: P): number
	if seCruzan(a, b, c, d) then
		return 0
	end
	return math.min(
		distanciaPuntoSegmento(a.X, a.Z, c, d),
		distanciaPuntoSegmento(b.X, b.Z, c, d),
		distanciaPuntoSegmento(c.X, c.Z, a, b),
		distanciaPuntoSegmento(d.X, d.Z, a, b)
	)
end

local function largoPlano(a: P, b: P): number
	return math.sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)
end

-- Ángulo de giro (grados) en el punto b, viniendo de a y yendo a c.
local function giro(a: P, b: P, c: P): number
	local ux, uz = b.X - a.X, b.Z - a.Z
	local vx, vz = c.X - b.X, c.Z - b.Z
	local cos = (ux * vx + uz * vz) / (math.sqrt(ux * ux + uz * uz) * math.sqrt(vx * vx + vz * vz))
	return math.deg(math.acos(math.clamp(cos, -1, 1)))
end

-- Separación mínima entre los centros de dos tramos que no son vecinos: el ancho
-- del camino más los dos muros, y un margen para que no se toquen.
local SEPARACION_MINIMA = C.Ancho + 2 * C.GrosorMuro + 10
-- Lo que ocupa la parrilla detrás de la línea de salida.
local Parrilla = C.Parrilla
local filas = math.ceil(Parrilla.Lugares / 2)
local largoParrilla = Parrilla.DistanciaPrimeraFila + (filas - 1) * Parrilla.SeparacionFilas
	+ ConfiguracionMulita.Apariencia.Tamano.Z / 2

prueba.comprobar(#C.Pistas >= 3, "hay menos de 3 pistas")

local cajas: { { minX: number, maxX: number, minZ: number, maxZ: number, nombre: string } } = {}
local nombres: { [string]: boolean } = {}

for _, pista in C.Pistas do
	local n = #pista.Puntos
	local nombre = pista.Nombre
	prueba.comprobar(not nombres[nombre], "nombre repetido " .. nombre)
	nombres[nombre] = true
	prueba.comprobar(n >= 8, nombre .. ": pocos puntos")
	prueba.igual(pista.Origen.Y, C.Origen.Y, nombre .. ": todas las pistas a la misma altura")

	local function punto(i: number): P
		return pista.Puntos[((i - 1) % n) + 1]
	end

	-- Largada: la línea en el segmento 1, con lugar para la parrilla detrás.
	local salida = pista.Checkpoints[1]
	prueba.igual(salida.Segmento, 1, nombre .. ": la línea de salida va en el segmento 1")
	local delante = salida.Fraccion * largoPlano(punto(1), punto(2))
	prueba.comprobar(delante >= largoParrilla, string.format("%s: la parrilla no entra (%.0f de %.0f)", nombre, delante, largoParrilla))
	prueba.comprobar(punto(1).Y == 0 and punto(2).Y == 0, nombre .. ": la largada debe ser plana")

	-- Checkpoints: al menos 6, en orden y dentro de la pista.
	prueba.comprobar(#pista.Checkpoints >= 6, nombre .. ": pocos checkpoints")
	for i, lugar in pista.Checkpoints do
		prueba.comprobar(lugar.Segmento >= 1 and lugar.Segmento <= n, nombre .. ": checkpoint fuera de la pista")
		prueba.comprobar(lugar.Fraccion >= 0 and lugar.Fraccion <= 1, nombre .. ": fracción de checkpoint")
		if i > 1 then
			local anterior = pista.Checkpoints[i - 1]
			prueba.comprobar(
				lugar.Segmento > anterior.Segmento or (lugar.Segmento == anterior.Segmento and lugar.Fraccion > anterior.Fraccion),
				nombre .. ": checkpoints fuera de orden"
			)
		end
	end
	-- Atajos: unen dos tramos que existen, hacia adelante en la vuelta, y entre
	-- ellos no hay ningún checkpoint (si lo hubiera, quien usa el atajo se lo
	-- saltearía y la vuelta no contaría). Los extremos del puente caen sobre
	-- su tramo, lejos de las puntas (el hueco del muro entra en el tramo).
	local saltados: { [number]: boolean } = {}
	for _, atajo in (pista :: any).Atajos or {} do
		local s, l = atajo.TramoSalida, atajo.TramoLlegada
		prueba.comprobar(s >= 1 and l <= n and s < l, nombre .. ": atajo entre tramos que no existen")
		for _, lugar in pista.Checkpoints do
			prueba.comprobar(
				lugar.Segmento < s or lugar.Segmento > l,
				string.format("%s: checkpoint en el tramo %d, dentro de lo que salta el atajo", nombre, lugar.Segmento)
			)
		end
		for k = s + 1, l do
			saltados[k] = true
		end
		prueba.comprobar(distanciaPuntoSegmento(atajo.Desde.X, atajo.Desde.Z, punto(s), punto(s + 1)) < 1, nombre .. ": el atajo no sale de su tramo")
		prueba.comprobar(distanciaPuntoSegmento(atajo.Hasta.X, atajo.Hasta.Z, punto(l), punto(l + 1)) < 1, nombre .. ": el atajo no llega a su tramo")
		prueba.comprobar(atajo.Desde.Y == punto(s).Y and atajo.Hasta.Y == punto(l).Y, nombre .. ": el atajo va a la altura del camino")
		prueba.comprobar(atajo.Ancho >= 8 and atajo.Ancho < C.Ancho, nombre .. ": el atajo es más angosto que el camino (pero entra una mulita)")
		for _, extremo in { { atajo.Desde, s }, { atajo.Hasta, l } } do
			local p, t = extremo[1], extremo[2]
			local margen = math.min(largoPlano(p, punto(t)), largoPlano(p, punto(t + 1)))
			prueba.comprobar(margen >= C.Ancho / 2, nombre .. ": el atajo sale muy cerca de la punta de su tramo")
		end
	end

	-- Ningún tramo largo sin checkpoint: si no, se podría cortar camino ahí.
	-- (Entre dos checkpoints seguidos, como mucho 4 segmentos; lo que salta un
	-- atajo no cuenta, porque ahí la falta de checkpoints es a propósito.)
	for i = 1, #pista.Checkpoints do
		local a = pista.Checkpoints[i].Segmento
		local b = if i < #pista.Checkpoints then pista.Checkpoints[i + 1].Segmento else n + 1
		local contados = 0
		for k = a + 1, b do
			if not saltados[k] then
				contados += 1
			end
		end
		prueba.comprobar(contados <= 4, string.format("%s: muchos segmentos sin checkpoint después del %d", nombre, i))
	end

	-- Rampa, bajada y curvas; pendientes que se puedan subir.
	local sube, baja, curvas = false, false, 0
	for i = 1, n do
		local a, b, c = punto(i), punto(i + 1), punto(i + 2)
		local pendiente = (b.Y - a.Y) / largoPlano(a, b)
		if pendiente > 0 then
			sube = true
		elseif pendiente < 0 then
			baja = true
		end
		prueba.comprobar(math.abs(pendiente) <= 0.25, string.format("%s: tramo %d muy empinado (%.2f)", nombre, i, pendiente))
		local angulo = giro(a, b, c)
		if angulo > 20 then
			curvas += 1
		end
		prueba.comprobar(angulo <= 120, string.format("%s: curva demasiado cerrada en el punto %d (%.0f°)", nombre, i + 1, angulo))
		prueba.comprobar(largoPlano(a, b) >= C.Ancho, string.format("%s: tramo %d muy corto", nombre, i))
		-- Las curvas, planas a los dos lados. Si en una curva también cambia la
		-- pendiente, queda un agujero en la esquina de afuera (visto en Studio:
		-- había agujeros en el Cañón y el Glaciar). Así, además, la pendiente
		-- solo cambia en rectas, donde los tramos se juntan sin escalón.
		if angulo > 1 then
			prueba.comprobar(
				a.Y == b.Y and b.Y == c.Y,
				string.format("%s: la curva del punto %d no es plana (cambia la pendiente en una curva)", nombre, i + 1)
			)
		end
	end
	-- Las pistas con peralte suben y bajan en sus curvas inclinadas (la línea
	-- central queda a la altura de las rectas): no necesitan rampa.
	local peralte = (pista :: any).Peralte
	prueba.comprobar(sube or peralte ~= nil, nombre .. ": no tiene rampa")
	prueba.comprobar(baja or peralte ~= nil, nombre .. ": no tiene bajada")
	prueba.comprobar(curvas >= 4, nombre .. ": pocas curvas")

	-- Ningún tramo se cruza ni se acerca demasiado a otro que no sea su vecino.
	for i = 1, n do
		for j = i + 2, n do
			local vecinos = (i == 1 and j == n)
			if not vecinos then
				local distancia = distanciaSegmentos(punto(i), punto(i + 1), punto(j), punto(j + 1))
				-- Los que están a un tramo de distancia (i y i+2) se tocan en las
				-- curvas por el ancho del camino: se les pide la mitad.
				local minimo = if j == i + 2 or (i == 1 and j == n - 1) or (i == 2 and j == n)
					then SEPARACION_MINIMA / 2
					else SEPARACION_MINIMA
				prueba.comprobar(distancia >= minimo, string.format("%s: tramos %d y %d muy cerca (%.0f)", nombre, i, j, distancia))
			end
		end
	end

	-- Salida lanzada: las mulitas ruedan durante la cuenta regresiva; la fila
	-- de atrás tiene que empezar todavía sobre la recta de largada.
	local lanzada = (pista :: any).SalidaLanzada
	if lanzada ~= nil then
		local rodado = lanzada.Velocidad * ConfiguracionCarrera.CuentaRegresiva
		prueba.comprobar(delante >= largoParrilla + rodado, string.format("%s: la salida lanzada no entra en la recta (%.0f de %.0f)", nombre, delante, largoParrilla + rodado))
		prueba.comprobar(lanzada.Velocidad > 0 and lanzada.Velocidad < ConfiguracionMulita.Manejo.VelocidadMaxima, nombre .. ": velocidad de la salida lanzada")
	end

	-- Peraltes: cada curva es un grupo de tramos seguidos, con puntas sobre su
	-- arco (la IA y los checkpoints siguen las cuerdas), sin cajas ni atajos
	-- en ella, y que gira lo mismo que sus cuerdas.
	if peralte ~= nil then
		prueba.comprobar(peralte.AlturaMaxima > 0, nombre .. ": altura del peralte")
		for _, curva in peralte.Curvas do
			prueba.comprobar(curva.TramoDesde >= 1 and curva.TramoHasta <= n and curva.TramoDesde < curva.TramoHasta, nombre .. ": tramos de la curva con peralte")
			for k = curva.TramoDesde, curva.TramoHasta + 1 do
				local p = punto(k)
				local r = math.sqrt((p.X - curva.CentroX) ^ 2 + (p.Z - curva.CentroZ) ^ 2)
				prueba.comprobar(math.abs(r - curva.Radio) < 0.01, string.format("%s: el punto %d no está sobre el arco de su peralte", nombre, k))
			end
			for _, filaCajas in pista.CajasPoder do
				prueba.comprobar(filaCajas.Tramo < curva.TramoDesde or filaCajas.Tramo > curva.TramoHasta, nombre .. ": caja dentro de un peralte")
			end
			for _, atajo in (pista :: any).Atajos or {} do
				for _, t in { atajo.TramoSalida, atajo.TramoLlegada } do
					prueba.comprobar(t < curva.TramoDesde or t > curva.TramoHasta, nombre .. ": atajo que sale de un peralte")
				end
			end
			-- La curva gira lo que giran sus cuerdas (media vuelta = 180°).
			local girado = 0
			for k = curva.TramoDesde, curva.TramoHasta + 1 do
				girado += giro(punto(k - 1), punto(k), punto(k + 1))
			end
			prueba.comprobar(math.abs(girado - math.deg(math.abs(curva.Giro))) < 0.5, string.format("%s: el arco gira %.0f° y sus cuerdas %.0f°", nombre, math.deg(math.abs(curva.Giro)), girado))
		end
	end

	-- Cajas en tramos que existen.
	for _, filaCajas in pista.CajasPoder do
		prueba.comprobar(filaCajas.Tramo >= 1 and filaCajas.Tramo <= n, nombre .. ": caja en tramo inexistente")
	end

	-- Tema.
	prueba.comprobar(MATERIALES[pista.MaterialCamino] == true, nombre .. ": material de camino desconocido")
	prueba.comprobar(MATERIALES[pista.MaterialMuro] == true, nombre .. ": material de muro desconocido")
	prueba.comprobar(MATERIALES[pista.Decoracion.Material] == true, nombre .. ": material de decoración desconocido")
	prueba.comprobar(#pista.Decoracion.Colores > 0, nombre .. ": decoración sin colores")
	prueba.comprobar(pista.Decoracion.TamanoMinimo <= pista.Decoracion.TamanoMaximo, nombre .. ": tamaños de decoración")
	prueba.comprobar(pista.Ambiente.Hora >= 0 and pista.Ambiente.Hora <= 24, nombre .. ": hora")
	local A = pista.Ambiente
	prueba.comprobar(A.Atmosfera.Densidad >= 0 and A.Atmosfera.Densidad <= 1, nombre .. ": densidad del aire")
	prueba.comprobar(A.Nubes.Cobertura >= 0 and A.Nubes.Cobertura <= 1, nombre .. ": cobertura de nubes")
	prueba.comprobar(A.Nubes.Densidad >= 0 and A.Nubes.Densidad <= 1, nombre .. ": densidad de nubes")
	-- Paisaje: un tipo conocido, materiales que existen y colores.
	local Pa = pista.Paisaje
	prueba.comprobar(Pa.Tipo == "Arboles" or Pa.Tipo == "Mesetas" or Pa.Tipo == "Hielos" or Pa.Tipo == "Islas", nombre .. ": tipo de paisaje desconocido")

	-- Saltos: en un tramo plano (se sale volando de la rampa de antes), sin
	-- checkpoints ni cajas en el tramo, con lugar para aterrizar antes de la
	-- curva, y con un viento que cubre todo el hueco y alcanza para cruzarlo.
	local GRAVEDAD = 196.2
	-- El impulso del viento no lleva más allá de la velocidad máxima normal
	-- (si no, la validación de velocidad castigaría a quien salta).
	prueba.comprobar(C.ImpulsoViento.VelocidadMinima < ConfiguracionMulita.Manejo.VelocidadMaxima, "el impulso del viento supera la velocidad máxima")
	prueba.comprobar(C.CentradoViento.Fuerza > 0 and C.CentradoViento.Rapidez > 0, "centrado del viento")
	for _, salto in (pista :: any).Saltos or {} do
		local t = salto.Tramo
		local a, b = punto(t), punto(t + 1)
		prueba.comprobar(a.Y == b.Y, string.format("%s: el salto del tramo %d no es plano", nombre, t))
		prueba.comprobar(salto.Desde >= 0 and salto.Hasta > salto.Desde and salto.Hasta < 1, nombre .. ": fracciones del salto")
		local hueco = (salto.Hasta - salto.Desde) * largoPlano(a, b)
		local aterrizaje = (1 - salto.Hasta) * largoPlano(a, b)
		prueba.comprobar(hueco >= 60, string.format("%s: el salto del tramo %d es corto (%.0f)", nombre, t, hueco))
		prueba.comprobar(aterrizaje >= 70, string.format("%s: poco lugar para aterrizar en el tramo %d (%.0f)", nombre, t, aterrizaje))
		-- El tramo de antes sube (es la rampa) y va en la misma dirección.
		local antes = punto(t - 1)
		prueba.comprobar(a.Y > antes.Y and giro(antes, a, b) < 1, string.format("%s: el salto del tramo %d no sale de una rampa", nombre, t))
		for _, lugar in pista.Checkpoints do
			prueba.comprobar(lugar.Segmento ~= t, string.format("%s: checkpoint dentro del salto del tramo %d", nombre, t))
		end
		for _, filaCajas in pista.CajasPoder do
			prueba.comprobar(filaCajas.Tramo ~= t, string.format("%s: cajas dentro del salto del tramo %d", nombre, t))
		end
		local cubierto = false
		for _, viento in (pista :: any).Vientos or {} do
			if viento.Tramo == t and viento.Desde <= salto.Desde and viento.Hasta >= salto.Hasta then
				cubierto = true
				prueba.comprobar(viento.Empuje > GRAVEDAD, nombre .. ": el viento no vence a la gravedad")
				prueba.comprobar(viento.VelocidadSubida > 0 and viento.Alto > 0 and viento.Abajo > 0, nombre .. ": medidas del viento")
				-- El viento no llega hasta la altura de caída: quien cae de
				-- costado (fuera del viento) reaparece.
				prueba.comprobar(a.Y - viento.Abajo > -C.AlturaCaida, nombre .. ": el viento llega debajo de la altura de caída")
				-- Más bajo que la barrera de los muros + los checkpoints: no se
				-- vuela por encima de nada.
				prueba.comprobar(viento.Alto < C.AlturaCheckpoint, nombre .. ": el viento sube más alto que los checkpoints")
			end
		end
		prueba.comprobar(cubierto, string.format("%s: el salto del tramo %d no tiene viento que lo cubra", nombre, t))
	end
	prueba.comprobar(MATERIALES[Pa.MaterialSuelo] == true and MATERIALES[Pa.Material] == true, nombre .. ": material de paisaje desconocido")
	prueba.comprobar(#Pa.Colores > 0 and Pa.Cantidad >= 0, nombre .. ": paisaje sin colores")

	-- Rectángulo que ocupa (con muros y un margen) para ver que no se encime.
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, p in pista.Puntos do
		minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
		minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
	end
	local borde = C.Ancho / 2 + C.GrosorMuro + 20
	table.insert(cajas, {
		minX = pista.Origen.X + minX - borde,
		maxX = pista.Origen.X + maxX + borde,
		minZ = pista.Origen.Z + minZ - borde,
		maxZ = pista.Origen.Z + maxZ + borde,
		nombre = nombre,
	})
end

-- El suelo del paisaje queda debajo de la altura de caída: nadie llega a tocarlo.
prueba.comprobar(C.Paisaje.AlturaSuelo < -C.AlturaCaida, "el suelo del paisaje está por encima de la altura de caída")

-- El lobby también ocupa lugar.
local L = C.Lobby
local lobbyX, lobbyZ = C.Origen.X + L.Centro.X, C.Origen.Z + L.Centro.Z
table.insert(cajas, {
	minX = lobbyX - L.Ancho / 2,
	maxX = lobbyX + L.Ancho / 2,
	minZ = lobbyZ - L.Largo / 2,
	maxZ = lobbyZ + L.Largo / 2,
	nombre = "Lobby",
})
for i = 1, #cajas do
	for j = i + 1, #cajas do
		local a, b = cajas[i], cajas[j]
		local encimadas = a.minX < b.maxX and b.minX < a.maxX and a.minZ < b.maxZ and b.minZ < a.maxZ
		prueba.comprobar(not encimadas, a.nombre .. " y " .. b.nombre .. " se enciman")
	end
end

-- Tiempo de cierre por pista: cada nombre es una pista que existe y nunca da
-- menos tiempo que el general (la idea es dar más, no menos).
local nombresPistas: { [string]: boolean } = {}
for _, tema in C.Pistas do
	nombresPistas[tema.Nombre] = true
end
for nombre, segundos in ConfiguracionCarrera.TiempoLimitePorPista do
	prueba.comprobar(nombresPistas[nombre] == true, "TiempoLimitePorPista: no hay pista " .. nombre)
	prueba.comprobar(segundos >= ConfiguracionCarrera.TiempoLimiteTrasGanador, "TiempoLimitePorPista: " .. nombre .. " da menos tiempo que el general")
end

prueba.terminar()
