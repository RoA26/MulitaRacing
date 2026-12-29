--!strict
-- ReglasRitmoMulita
-- Las cuentas del andar de la mulita (los RITMOS de mula.js): qué ritmo toca
-- a cada velocidad, cuántos ciclos por segundo, dónde va cada pata en cada
-- momento del ciclo, cuánto sube y cabecea el cuerpo, y el resorte de orejas
-- y cola. Sin nada de Roblox: se prueban con pruebas/ReglasRitmoMulita.prueba.luau.
-- Quien las usa es AnimacionMulita (en cada computadora).
--
-- El "ciclo" es una vuelta completa de las cuatro patas; "fase" dice en qué
-- parte del ciclo va la mulita, de 0 a 1.

local ReglasRitmoMulita = {}

-- La parte de la configuración que se usa aquí (ConfiguracionAnimacionMulita).
export type RitmoConfig = {
	Fases: { number },
	Apoyo: number,
	Giro: number,
	Dobla: number,
	Sube: number,
	Cabeceo: number,
	Cuello: number,
}
export type Config = {
	Ritmos: { Paso: RitmoConfig, Trote: RitmoConfig, Galope: RitmoConfig },
	TroteDesde: number,
	TroteHasta: number,
	GalopeDesde: number,
	GalopeHasta: number,
	CiclosBase: number,
	CiclosPorStud: number,
	CiclosMaximo: number,
	VelocidadQuieta: number,
}

-- El ritmo ya mezclado para una velocidad.
export type Mezcla = {
	fases: { number },
	apoyo: number,
	giro: number,
	dobla: number,
	sube: number,
	cabeceo: number,
	cuello: number,
	-- Cuánto de galope tiene (0 a 1): el vuelo es solo del galope.
	galope: number,
	-- "Quieta", "Paso", "Trote" o "Galope" (para las pruebas y para mirar).
	nombre: string,
}

local function limitar(x: number, a: number, b: number): number
	return math.min(b, math.max(a, x))
end

local function mezclar(a: number, b: number, k: number): number
	return a + (b - a) * k
end

-- Mezcla dos fases por el camino más corto en la vuelta (0,9 y 0,1 están a
-- 0,2 de distancia, no a 0,8). Así, al cambiar de ritmo, ninguna pata salta.
function ReglasRitmoMulita.mezclarFase(a: number, b: number, k: number): number
	local d = (b - a + 0.5) % 1 - 0.5
	return (a + d * k) % 1
end

-- Cuánto va de "desde" a "hasta" (0 antes, 1 después).
local function avance(v: number, desde: number, hasta: number): number
	return limitar((v - desde) / (hasta - desde), 0, 1)
end

-- El ritmo para la velocidad v. "salida" es opcional: si se pasa, se llena
-- esa tabla en vez de crear otra (se llama en cada cuadro por mulita).
function ReglasRitmoMulita.ritmo(v: number, C: Config, salida: Mezcla?): Mezcla
	local r: Mezcla = salida or { fases = { 0, 0, 0, 0 }, apoyo = 0, giro = 0, dobla = 0, sube = 0, cabeceo = 0, cuello = 0, galope = 0, nombre = "" }
	local p = avance(v, C.TroteDesde, C.TroteHasta)
	local g = avance(v, C.GalopeDesde, C.GalopeHasta)
	local Pa, Tr, Ga = C.Ritmos.Paso, C.Ritmos.Trote, C.Ritmos.Galope
	r.apoyo = mezclar(mezclar(Pa.Apoyo, Tr.Apoyo, p), Ga.Apoyo, g)
	r.giro = mezclar(mezclar(Pa.Giro, Tr.Giro, p), Ga.Giro, g)
	r.dobla = mezclar(mezclar(Pa.Dobla, Tr.Dobla, p), Ga.Dobla, g)
	r.sube = mezclar(mezclar(Pa.Sube, Tr.Sube, p), Ga.Sube, g)
	r.cabeceo = mezclar(mezclar(Pa.Cabeceo, Tr.Cabeceo, p), Ga.Cabeceo, g)
	r.cuello = mezclar(mezclar(Pa.Cuello, Tr.Cuello, p), Ga.Cuello, g)
	r.galope = g
	for i = 1, 4 do
		local f = ReglasRitmoMulita.mezclarFase(Pa.Fases[i], Tr.Fases[i], p)
		r.fases[i] = ReglasRitmoMulita.mezclarFase(f, Ga.Fases[i], g)
	end
	-- El nombre cambia a mitad de cada mezcla.
	if v < C.VelocidadQuieta then
		r.nombre = "Quieta"
	elseif p < 0.5 then
		r.nombre = "Paso"
	elseif g < 0.5 then
		r.nombre = "Trote"
	else
		r.nombre = "Galope"
	end
	return r
end

-- Ciclos por segundo a la velocidad v (0 si está quieta).
function ReglasRitmoMulita.ciclosPorSegundo(v: number, C: Config): number
	if v < C.VelocidadQuieta then
		return 0
	end
	return math.min(C.CiclosMaximo, C.CiclosBase + v * C.CiclosPorStud)
end

-- En qué parte de SU paso va una pata (0 = recién pisa).
function ReglasRitmoMulita.parteDeLaPata(fase: number, fasePata: number): number
	return (fase - fasePata + 1) % 1
end

-- ¿La pata está en el piso?
function ReglasRitmoMulita.enElPiso(fase: number, fasePata: number, r: Mezcla): boolean
	return ReglasRitmoMulita.parteDeLaPata(fase, fasePata) < r.apoyo
end

-- Cuántas patas están en el piso en esta fase.
function ReglasRitmoMulita.patasEnPiso(fase: number, r: Mezcla): number
	local n = 0
	for i = 1, 4 do
		if ReglasRitmoMulita.enElPiso(fase, r.fases[i], r) then
			n += 1
		end
	end
	return n
end

-- Ángulos de una pata (grados, sin multiplicar por cuánto se mueve):
--   cadera: en el piso va hacia atrás parejo (de +giro a -giro); en el aire
--           vuelve adelante con una curva suave.
--   rodilla: en el aire se dobla y se estira (0 en el piso).
function ReglasRitmoMulita.pata(fase: number, fasePata: number, r: Mezcla): (number, number)
	local u = ReglasRitmoMulita.parteDeLaPata(fase, fasePata)
	if u < r.apoyo then
		return mezclar(r.giro, -r.giro, u / r.apoyo), 0
	end
	local s = (u - r.apoyo) / (1 - r.apoyo)
	local suave = s * s * (3 - 2 * s)
	local cadera = mezclar(-r.giro, r.giro, suave)
	local rodilla = r.dobla * math.sin(math.pi * math.min(1, s * 1.08))
	return cadera, rodilla
end

-- El cuerpo: cuánto sube (studs) y cabecea (grados) en esta fase. Sube más
-- en el momento de vuelo del galope (fase ~0,92).
function ReglasRitmoMulita.cuerpo(fase: number, r: Mezcla): (number, number)
	local w = 2 * math.pi * fase
	local sube = r.sube * (0.5 + 0.5 * math.cos(w - 2 * math.pi * 0.92))
	local cabeceo = r.cabeceo * math.sin(w + 0.7)
	return sube, cabeceo
end

-- Medidas de una pata (ConfiguracionMulitas.Piezas.Pata).
export type MedidasPata = {
	CaderaY: number,
	RodillaY: number,
	Casco: { DesdeRodilla: number, Tamano: Vector3 },
}

-- Altura del punto más bajo del casco de una pata, respecto del centro de la
-- mulita, con la cadera girada "cadera" grados, la rodilla "rodilla" grados y
-- el cuerpo cabeceando "cabeceo" grados (zCadera = dónde está la cadera a lo
-- largo, -Z adelante). Sirve para apoyar el cuerpo en el piso: así los cascos
-- ni flotan ni se hunden.
function ReglasRitmoMulita.alturaCasco(cadera: number, rodilla: number, zCadera: number, cabeceo: number, P: MedidasPata): number
	local g = math.rad(cadera)
	local total = math.rad(cadera + rodilla)
	-- Girar un punto (0, y, 0) sobre X deja: alto y·cos, largo y·sin.
	local rodillaY = P.CaderaY + P.RodillaY * math.cos(g)
	local rodillaZ = zCadera + P.RodillaY * math.sin(g)
	local cascoY = rodillaY + P.Casco.DesdeRodilla * math.cos(total)
	local cascoZ = rodillaZ + P.Casco.DesdeRodilla * math.sin(total)
	-- El cabeceo del cuerpo gira todo alrededor del centro.
	local b = math.rad(cabeceo)
	local y = cascoY * math.cos(b) - cascoZ * math.sin(b)
	-- La esquina más baja del casco (girado, una esquina baja más que el
	-- centro de la base).
	local a = total + b
	local alto, fondo = P.Casco.Tamano.Y, P.Casco.Tamano.Z
	return y - alto / 2 * math.abs(math.cos(a)) - fondo / 2 * math.abs(math.sin(a))
end

-- Cuánto se despega el cuerpo en el momento de vuelo: solo en el galope y
-- solo cerca de la fase 0,92, cuando no hay ninguna pata en el piso. (Al
-- paso y al trote el cuerpo sube y baja solo por cómo apoyan las patas.)
function ReglasRitmoMulita.vuelo(fase: number, r: Mezcla): number
	local c = math.cos(2 * math.pi * (fase - 0.92))
	return r.sube * r.galope * math.max(0, (c - 0.75) / 0.25)
end

-- Un resorte: "x" va hacia "objetivo" con esa rigidez y se frena con la
-- amortiguación. Se parte el paso en "pasos" pedacitos para que no se
-- desarme si un cuadro tarda mucho.
function ReglasRitmoMulita.resorte(x: number, velocidad: number, objetivo: number, rigidez: number, amortiguacion: number, dt: number, pasos: number): (number, number)
	local h = dt / pasos
	for _ = 1, pasos do
		velocidad += ((objetivo - x) * rigidez - velocidad * amortiguacion) * h
		x += velocidad * h
	end
	return x, velocidad
end

-- Un "lomo": 0 fuera de [a, b], sube y baja como medio seno adentro.
function ReglasRitmoMulita.pico(t: number, a: number, b: number): number
	if t < a or t > b then
		return 0
	end
	return math.sin((t - a) / (b - a) * math.pi)
end

return ReglasRitmoMulita
