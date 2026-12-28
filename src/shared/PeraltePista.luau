--!strict
-- PeraltePista
-- Las cuentas de las curvas inclinadas ("peraltes") del Óvalo del Pelero, sin
-- nada de Roblox (solo números), para probarlas con luau
-- (pruebas/PeraltePista.prueba.luau).
--
-- Una curva con peralte es un arco de círculo: tiene un centro, un radio (el
-- del centro del camino), un ángulo donde empieza y cuánto gira. El camino va
-- de Radio - Ancho/2 (borde de adentro) a Radio + Ancho/2 (borde de afuera).
-- El borde de adentro queda siempre a la altura de las rectas; el de afuera
-- sube. ¿Por qué el de afuera? Así la curva "te sostiene" como una pared
-- inclinada, igual que en los óvalos de verdad.
--
-- El perfil (corte de lado a lado) no es una rampa recta: abajo es suave y
-- arriba empinado. Así hay dos líneas distintas:
--   - por abajo: más corta (radio chico) y casi plana;
--   - por arriba: más larga, pero tan inclinada que ahí se puede ir más rápido
--     (ver ManejoArcade: la inclinación de costado da velocidad extra).
-- Al entrar y salir del arco la inclinación crece y baja de a poco, para que
-- se una con las rectas sin escalón.

local PeraltePista = {}

-- Una curva con peralte. Las posiciones son relativas al Origen de la pista
-- (como los Puntos de ConfiguracionPista).
export type Curva = {
	-- Centro del círculo (X y Z).
	CentroX: number,
	CentroZ: number,
	-- Radio del centro del camino.
	Radio: number,
	-- Ángulo (radianes) del punto donde empieza el arco, medido como
	-- math.atan2(z - CentroZ, x - CentroX).
	Inicio: number,
	-- Cuánto gira el arco (radianes, con signo: positivo = el ángulo crece).
	Giro: number,
	-- Los tramos de ConfiguracionPista que forman el arco (cuerdas): de
	-- TramoDesde a TramoHasta, inclusive. ConstruirPista no les pone camino
	-- plano ni muros: los arma ConstruirPeralte.
	TramoDesde: number,
	TramoHasta: number,
}

export type Medidas = {
	-- Ancho del camino.
	Ancho: number,
	-- Altura del borde de afuera en el medio de la curva (studs).
	AlturaMaxima: number,
	-- Cuánto de la altura sube "en línea recta" (el resto sube como una
	-- parábola). 1 = rampa recta de lado a lado; menos = más suave abajo y
	-- más empinado arriba.
	PendienteAbajo: number,
	-- Fracción del arco que se usa para pasar de plano a inclinado (al entrar)
	-- y de inclinado a plano (al salir).
	Transicion: number,
}

-- Cuánto peralte hay a una fracción "t" del arco (0 = entrada, 1 = salida):
-- 0 en las puntas, 1 en el medio, y una curva suave entre los dos
-- (smoothstep: empieza y termina sin quiebre).
function PeraltePista.factor(t: number, transicion: number): number
	if transicion <= 0 then
		return 1
	end
	local borde = math.min(t, 1 - t) / transicion
	local x = math.clamp(borde, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Altura sobre las rectas de un punto del perfil: "u" va de 0 (borde de
-- adentro) a 1 (borde de afuera); "factor" es el de arriba.
function PeraltePista.altura(u: number, factor: number, m: Medidas): number
	local x = math.clamp(u, 0, 1)
	local a = m.PendienteAbajo
	return factor * m.AlturaMaxima * (a * x + (1 - a) * x * x)
end

-- Pendiente de costado (cuánto sube por stud hacia afuera) en "u", con el
-- peralte completo. Sirve para saber qué tan inclinada es cada línea.
function PeraltePista.pendiente(u: number, m: Medidas): number
	local x = math.clamp(u, 0, 1)
	local a = m.PendienteAbajo
	return m.AlturaMaxima * (a + 2 * (1 - a) * x) / m.Ancho
end

-- El punto del arco a fracción "t" (0 a 1) y "d" studs hacia afuera del centro
-- del camino (negativo = hacia adentro). Devuelve x y z.
function PeraltePista.punto(c: Curva, t: number, d: number): (number, number)
	local angulo = c.Inicio + c.Giro * t
	local r = c.Radio + d
	return c.CentroX + r * math.cos(angulo), c.CentroZ + r * math.sin(angulo)
end

-- Altura del camino (sobre las rectas) en un lugar (x, z) relativo al Origen.
-- 0 si el lugar no está sobre ninguna curva con peralte.
function PeraltePista.alturaEn(curvas: { Curva }, m: Medidas, x: number, z: number): number
	for _, c in curvas do
		local dx, dz = x - c.CentroX, z - c.CentroZ
		local r = math.sqrt(dx * dx + dz * dz)
		local u = (r - (c.Radio - m.Ancho / 2)) / m.Ancho
		if u >= -0.05 and u <= 1.05 then
			-- ¿En qué parte del arco? Fracción del giro desde el inicio.
			local angulo = math.atan2(dz, dx)
			local recorrido = (angulo - c.Inicio) * (if c.Giro >= 0 then 1 else -1)
			recorrido = recorrido % (2 * math.pi)
			local t = recorrido / math.abs(c.Giro)
			if t >= 0 and t <= 1 then
				return PeraltePista.altura(u, PeraltePista.factor(t, m.Transicion), m)
			end
		end
	end
	return 0
end

-- ¿El tramo "i" es parte de alguna curva con peralte?
function PeraltePista.tramoEnCurva(curvas: { Curva }, i: number): boolean
	for _, c in curvas do
		if i >= c.TramoDesde and i <= c.TramoHasta then
			return true
		end
	end
	return false
end

return PeraltePista

