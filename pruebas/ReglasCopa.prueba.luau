--!strict
-- Prueba de ReglasCopa: puntos, desempates, jugadores que entran y salen a
-- mitad de copa, alineación de IA, premios y votación.

local Prueba = require("./Prueba")
local ReglasCopa = require("../src/server/ReglasCopa")
local ConfiguracionCopa = require("../.herramientas/pruebas/ConfiguracionCopa")
local ConfiguracionTienda = require("../.herramientas/pruebas/ConfiguracionTienda")
local ConfiguracionIA = require("../.herramientas/pruebas/ConfiguracionIA")

local prueba = Prueba.nueva("ReglasCopa")
local cfg: ReglasCopa.Config = ConfiguracionCopa

-- La configuración tiene sentido.
prueba.comprobar(cfg.Carreras >= 2, "una copa tiene al menos 2 carreras")
for i = 2, #cfg.PuntosPorPuesto do
	prueba.comprobar(cfg.PuntosPorPuesto[i] <= cfg.PuntosPorPuesto[i - 1], "los puntos bajan con el puesto")
end
prueba.comprobar(cfg.PuntosNoTermino <= cfg.PuntosPorPuesto[#cfg.PuntosPorPuesto], "no terminar no da más que llegar último")
for i = 2, #cfg.PremioMonedas do
	prueba.comprobar(cfg.PremioMonedas[i] <= cfg.PremioMonedas[i - 1], "el premio baja con el puesto")
end
local skin = ConfiguracionTienda.Skins[cfg.SkinGanador]
prueba.comprobar(skin ~= nil, "la skin del ganador existe en la tienda")
prueba.comprobar(skin ~= nil and skin.Exclusiva ~= nil, "la skin del ganador es exclusiva (no se compra)")

-- Puntos por puesto.
prueba.igual(ReglasCopa.puntosDe(1, true, cfg), cfg.PuntosPorPuesto[1], "1º")
prueba.igual(ReglasCopa.puntosDe(8, true, cfg), cfg.PuntosPorPuesto[8], "8º")
prueba.igual(ReglasCopa.puntosDe(20, true, cfg), cfg.PuntosPorPuesto[#cfg.PuntosPorPuesto], "más allá de la lista, el último valor")
prueba.igual(ReglasCopa.puntosDe(1, false, cfg), cfg.PuntosNoTermino, "no terminó")

local function llegada(clave: string, puesto: number, termino: boolean?): ReglasCopa.Llegada
	return {
		clave = clave,
		nombre = clave,
		esJugador = string.sub(clave, 1, 1) == "J",
		puesto = puesto,
		termino = termino ~= false,
	}
end

local function claves(lista: { ReglasCopa.Fila }): string
	local t = {}
	for _, f in lista do
		table.insert(t, f.clave)
	end
	return table.concat(t, ",")
end

-- Una copa normal de 4 carreras con 8 corredores.
do
	local copa = ReglasCopa.nueva(cfg, {})
	local orden = { "J1", "IA:a", "IA:b", "IA:c", "IA:d", "IA:e", "IA:f", "IA:g" }
	for carrera = 1, 4 do
		prueba.comprobar(not ReglasCopa.terminada(copa), "no terminada antes de la carrera " .. carrera)
		local llegadas = {}
		for puesto, clave in orden do
			table.insert(llegadas, llegada(clave, puesto))
		end
		ReglasCopa.sumarCarrera(copa, llegadas, cfg)
	end
	prueba.comprobar(ReglasCopa.terminada(copa), "terminada tras 4 carreras")
	local tabla = ReglasCopa.tabla(copa)
	prueba.igual(#tabla, 8, "8 filas")
	prueba.igual(tabla[1].clave, "J1", "gana quien ganó todas")
	prueba.igual(tabla[1].puntos, 4 * cfg.PuntosPorPuesto[1], "4 victorias")
	prueba.igual(tabla[1].puestos[1], 4, "cuenta las victorias")
	prueba.igual(tabla[8].clave, "IA:g", "el último")
	local premios = ReglasCopa.premios(copa, cfg)
	prueba.igual(#premios, 1, "solo los jugadores reciben premio")
	prueba.igual(premios[1].monedas, cfg.PremioMonedas[1], "monedas del 1º")
	prueba.igual(premios[1].skin, cfg.SkinGanador, "el ganador se lleva la skin")
end

-- Empates.
do
	-- Mismos puntos: gana el que tiene más victorias.
	local copa = ReglasCopa.nueva(cfg, {})
	-- 10 + 0 contra 5 + 5 (con puntos 10,8,6,5: A gana y no termina; B 4º y 4º).
	ReglasCopa.sumarCarrera(copa, { llegada("A", 1), llegada("B", 4) }, cfg)
	ReglasCopa.sumarCarrera(copa, { llegada("A", 1, false), llegada("B", 4) }, cfg)
	local t = ReglasCopa.tabla(copa)
	prueba.igual(t[1].puntos, t[2].puntos, "empatados en puntos")
	prueba.igual(t[1].clave, "A", "desempata la victoria")

	-- Mismos puntos y mismos puestos: mejor puesto en la última carrera.
	local copa2 = ReglasCopa.nueva(cfg, {})
	ReglasCopa.sumarCarrera(copa2, { llegada("A", 1), llegada("B", 2) }, cfg)
	ReglasCopa.sumarCarrera(copa2, { llegada("B", 1), llegada("A", 2) }, cfg)
	local t2 = ReglasCopa.tabla(copa2)
	prueba.igual(t2[1].puntos, t2[2].puntos, "empate total en puntos y puestos")
	prueba.igual(t2[1].clave, "B", "desempata la última carrera")

	-- Empate perfecto (nunca corrieron): el nombre, siempre igual.
	local copa3 = ReglasCopa.nueva(cfg, {})
	ReglasCopa.anotar(copa3, "J2", "Zoe", true)
	ReglasCopa.anotar(copa3, "J1", "Ana", true)
	prueba.igual(claves(ReglasCopa.tabla(copa3)), "J1,J2", "sin carreras, por nombre")
	prueba.igual(claves(ReglasCopa.tabla(copa3)), "J1,J2", "y siempre el mismo orden")
end

-- Un jugador que entra a mitad de copa empieza con 0 y suma desde ahí.
do
	local copa = ReglasCopa.nueva(cfg, {})
	ReglasCopa.sumarCarrera(copa, { llegada("J1", 1), llegada("IA:a", 2) }, cfg)
	ReglasCopa.anotar(copa, "J2", "J2", true)
	local t = ReglasCopa.tabla(copa)
	prueba.igual(#t, 3, "el que entra aparece en la tabla")
	prueba.igual(copa.filas.J2.puntos, 0, "con 0 puntos")
	ReglasCopa.sumarCarrera(copa, { llegada("J2", 1), llegada("J1", 2), llegada("IA:a", 3) }, cfg)
	prueba.igual(copa.filas.J2.puntos, cfg.PuntosPorPuesto[1], "y suma desde ahí")
	prueba.igual(copa.filas.J2.ultimosPuntos, cfg.PuntosPorPuesto[1], "puntos de la última carrera")
end

-- Un jugador que se va: sus puntos quedan, pero no recibe premio. Si era el
-- primero, la skin no es para nadie.
do
	local copa = ReglasCopa.nueva(cfg, {})
	ReglasCopa.sumarCarrera(copa, { llegada("J1", 1), llegada("J2", 2), llegada("IA:a", 3) }, cfg)
	ReglasCopa.marcarAusente(copa, "J1")
	ReglasCopa.sumarCarrera(copa, { llegada("J2", 1), llegada("IA:a", 2) }, cfg)
	prueba.igual(copa.filas.J1.ultimosPuntos, 0, "quien no corrió suma 0 en esa carrera")
	prueba.igual(copa.filas.J1.puntos, cfg.PuntosPorPuesto[1], "sus puntos quedan")
	local premios = ReglasCopa.premios(copa, cfg)
	prueba.igual(#premios, 1, "el que se fue no recibe premio")
	prueba.igual(premios[1].clave, "J2", "solo el que sigue")
	-- J2: 8 + 10 = 18; J1: 10. J2 es el primero.
	prueba.igual(premios[1].skin, cfg.SkinGanador, "J2 ganó la copa")

	local copa2 = ReglasCopa.nueva(cfg, {})
	ReglasCopa.sumarCarrera(copa2, { llegada("J1", 1), llegada("J2", 2) }, cfg)
	ReglasCopa.marcarAusente(copa2, "J1")
	local premios2 = ReglasCopa.premios(copa2, cfg)
	prueba.igual(#premios2, 1, "J2 recibe premio")
	prueba.igual(premios2[1].puesto, 2, "como 2º de la tabla")
	prueba.igual(premios2[1].skin, nil, "sin skin: el primero se fue")
	-- Si vuelve, cuenta de nuevo.
	ReglasCopa.anotar(copa2, "J1", "J1", true)
	prueba.igual(#ReglasCopa.premios(copa2, cfg), 2, "quien vuelve recupera el premio")

	-- Si gana una IA, nadie se lleva la skin.
	local copa3 = ReglasCopa.nueva(cfg, {})
	ReglasCopa.sumarCarrera(copa3, { llegada("IA:a", 1), llegada("J1", 2) }, cfg)
	local premios3 = ReglasCopa.premios(copa3, cfg)
	prueba.igual(premios3[1].skin, nil, "gana una IA: sin skin")
	prueba.igual(premios3[1].monedas, cfg.PremioMonedas[2], "el jugador cobra como 2º")
end

-- Alineación de IA: las mismas toda la copa; con más jugadores descansan las
-- últimas; con menos, se agregan nombres nuevos.
do
	local nombres = ConfiguracionIA.Nombres
	local dificultades = { "Facil", "Normal", "Dificil" }
	local inicial = ReglasCopa.alineacionNueva(7, nombres, dificultades)
	prueba.igual(#inicial, 7, "7 IA")
	prueba.igual(inicial[3].dificultad, "Dificil", "dificultades en ciclo")
	local copa = ReglasCopa.nueva(cfg, inicial)
	local a = ReglasCopa.alineacionPara(copa, 7, nombres, dificultades)
	prueba.igual(a[1].nombre, inicial[1].nombre, "las mismas IA")
	local b = ReglasCopa.alineacionPara(copa, 5, nombres, dificultades)
	prueba.igual(#b, 5, "entraron 2 jugadores: 5 IA")
	prueba.igual(b[5].nombre, inicial[5].nombre, "descansan las últimas")
	local c = ReglasCopa.alineacionPara(copa, 7, nombres, dificultades)
	prueba.igual(c[7].nombre, inicial[7].nombre, "las que descansaron vuelven")
	local d = ReglasCopa.alineacionPara(copa, 8, nombres, dificultades)
	prueba.igual(#d, 8, "se fue un jugador más: 8 IA")
	local vistos: { [string]: boolean } = {}
	for _, e in d do
		prueba.comprobar(not vistos[e.nombre], "sin nombres repetidos: " .. e.nombre)
		vistos[e.nombre] = true
	end
	prueba.igual(#copa.alineacion, 8, "la nueva queda en la alineación")
	prueba.igual(#ReglasCopa.alineacionPara(copa, 20, nombres, dificultades), #nombres, "no se inventan nombres")
	prueba.igual(#ReglasCopa.alineacionPara(copa, 0, nombres, dificultades), 0, "puestos llenos de jugadores: 0 IA")
	prueba.igual(#inicial, 7, "la alineación inicial no se toca")
end

-- Votación: la copa necesita más votos que la carrera suelta.
prueba.comprobar(ReglasCopa.ganaCopa(2, 1), "más votos de copa")
prueba.comprobar(not ReglasCopa.ganaCopa(1, 1), "empate: carrera suelta")
prueba.comprobar(not ReglasCopa.ganaCopa(0, 0), "nadie votó: carrera suelta")

-- Claves.
prueba.igual(ReglasCopa.claveJugador(42), "J42", "clave de jugador")
prueba.igual(ReglasCopa.claveIA("Pocha (IA)"), "IA:Pocha (IA)", "clave de IA")

-- Pistas de la copa: 4 entre las 5, sin repetir, empezando por la del lobby.
do
	local ConfiguracionPista = require("../.herramientas/pruebas/ConfiguracionPista")
	local todas: { string } = {}
	for _, pista in ConfiguracionPista.Pistas do
		table.insert(todas, pista.Nombre)
	end
	prueba.comprobar(#todas > 4, "hay más pistas que carreras de copa")
	prueba.igual(cfg.Carreras, 4, "la copa no tiene 4 carreras")
	local semilla = 7
	local function azar(): number
		semilla = (semilla * 1103515245 + 12345) % 2147483648
		return semilla / 2147483648
	end
	local afuera: { [string]: number } = {}
	for _ = 1, 2000 do
		local primera = todas[math.floor(azar() * #todas) + 1]
		local lista = ReglasCopa.sortearPistas(primera, todas, cfg.Carreras, azar)
		prueba.igual(#lista, cfg.Carreras, "la copa no tiene una pista por carrera")
		prueba.igual(lista[1], primera, "la copa no empieza por la pista del lobby")
		local vistas: { [string]: boolean } = {}
		for _, nombre in lista do
			prueba.comprobar(not vistas[nombre], "pista repetida en la copa: " .. nombre)
			vistas[nombre] = true
		end
		for _, nombre in todas do
			if not vistas[nombre] then
				afuera[nombre] = (afuera[nombre] or 0) + 1
			end
		end
	end
	-- Cada pista queda afuera más o menos las mismas veces: con 6 pistas y 4
	-- carreras, 2 de cada 6 copas (≈667 de 2000), con un margen de 100.
	local esperado = 2000 * (#todas - cfg.Carreras) / #todas
	for _, nombre in todas do
		local veces = afuera[nombre] or 0
		prueba.comprobar(math.abs(veces - esperado) < 100, string.format("%s queda afuera %d de 2000 copas", nombre, veces))
	end
	-- Con menos pistas que carreras, se repiten sin romperse.
	prueba.igual(#ReglasCopa.sortearPistas("A", { "A", "B" }, 4, azar), 4, "con 2 pistas no arma 4 carreras")
	prueba.igual(#ReglasCopa.sortearPistas("A", { "A" }, 4, azar), 1, "con 1 pista se cuelga")
	-- La próxima pista sigue la lista.
	local copa = ReglasCopa.nueva(cfg, {})
	copa.pistas = { "A", "B", "C", "D" }
	prueba.igual(ReglasCopa.proximaPista(copa), "A", "primera pista de la copa")
	copa.carrera = 3
	prueba.igual(ReglasCopa.proximaPista(copa), "D", "última pista de la copa")
	copa.carrera = 4
	prueba.igual(ReglasCopa.proximaPista(copa), nil, "pista después de terminar")
end

prueba.terminar()
