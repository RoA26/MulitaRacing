--!strict
-- ReglasMomento
-- Las curvas del "momento" de un galope perfecto con Vive200 (solo en la
-- pantalla de quien lo hace). Sin nada de Roblox: se prueban con
-- pruebas/ReglasMomento.prueba.luau.
--
-- Dos tiempos:
--   1. TENSIÓN (Tension s): el mundo parece detenerse. La cámara se acerca,
--      el campo de visión se cierra, los colores se apagan y el sonido baja
--      de tono.
--   2. DISPARO: en Ida s la cámara se queda atrás, el campo se abre de
--      golpe y la imagen se estira hacia el frente; en Vuelta s vuelve
--      todo, con un rebote chico.
-- Tipos: "Normal", "Estiron" (cada tres perfectos: lo mismo, más grande y
-- con líneas de velocidad) y "Pique" (el pique activo sin Vive200: una
-- versión chica, sin deformación).
--
-- Nada de esto frena el juego: es una ilusión de la cámara.

local ReglasMomento = {}

export type Valores = {
	-- Studs que se suman a la distancia de la cámara (negativo = más cerca).
	distancia: number,
	-- Grados que se suman al campo de visión.
	campo: number,
	-- Cuánto se apagan los colores (0 = nada).
	color: number,
	-- Tono del sonido (1 = normal).
	tono: number,
	-- Cuánto se estira la imagen (0,12 = 12 %).
	estirar: number,
	-- Líneas de velocidad (0 a 1).
	lineas: number,
}

export type Config = {
	Tension: number,
	Ida: number,
	Vuelta: number,
	DistanciaTension: number,
	DistanciaDisparo: number,
	CampoTension: number,
	CampoDisparo: number,
	ColorTension: number,
	TonoTension: number,
	Estirar: number,
	Rebote: number,
	VueltaEstiron: number,
	DistanciaEstiron: number,
	CampoEstiron: number,
	EstirarEstiron: number,
	FactorPique: number,
}

local NADA: Valores = table.freeze({ distancia = 0, campo = 0, color = 0, tono = 1, estirar = 0, lineas = 0 })

local function suave(x: number): number
	-- Sale rápido y llega despacio (cuadrática "hacia afuera").
	local c = math.clamp(x, 0, 1)
	return 1 - (1 - c) * (1 - c)
end

local function mezclar(a: number, b: number, f: number): number
	return a + (b - a) * f
end

-- La vuelta: empieza en 1, baja a 0, se pasa un poco para el otro lado
-- (el rebote, -Rebote como mucho) y termina en 0.
function ReglasMomento.vuelta(w: number, rebote: number): number
	local c = math.clamp(w, 0, 1)
	local r = (1 - c) * (1 - c) * math.cos(1.25 * math.pi * c)
	if r < 0 then
		-- (1-w)² · cos(1,25πw) baja hasta -0,1146: lo llevamos a -rebote.
		r = r / 0.1146 * rebote
	end
	return r
end

-- Cuánto dura un momento entero.
function ReglasMomento.duracion(tipo: string, M: Config): number
	local vuelta = if tipo == "Estiron" then M.VueltaEstiron else M.Vuelta
	return M.Tension + M.Ida + vuelta
end

-- Los valores "t" segundos después de empezar.
function ReglasMomento.valores(t: number, tipo: string, M: Config): Valores
	if t < 0 or t >= ReglasMomento.duracion(tipo, M) then
		return NADA
	end
	local estiron = tipo == "Estiron"
	local factor = if tipo == "Pique" then M.FactorPique else 1
	local distanciaPico = if estiron then M.DistanciaEstiron else M.DistanciaDisparo
	local campoPico = if estiron then M.CampoEstiron else M.CampoDisparo
	-- El pique no deforma la imagen.
	local estirarPico = if tipo == "Pique" then 0 elseif estiron then M.EstirarEstiron else M.Estirar
	local vuelta = if estiron then M.VueltaEstiron else M.Vuelta

	local distancia, campo, color, tono, estirar, lineas
	if t < M.Tension then
		local k = suave(t / M.Tension)
		distancia = M.DistanciaTension * k
		campo = M.CampoTension * k
		color = M.ColorTension * k
		tono = mezclar(1, M.TonoTension, k)
		estirar = 0
		lineas = 0
	elseif t < M.Tension + M.Ida then
		local u = suave((t - M.Tension) / M.Ida)
		distancia = mezclar(M.DistanciaTension, distanciaPico, u)
		campo = mezclar(M.CampoTension, campoPico, u)
		color = M.ColorTension * (1 - u)
		tono = mezclar(M.TonoTension, 1, u)
		estirar = estirarPico * u
		lineas = if estiron then u else 0
	else
		local w = (t - M.Tension - M.Ida) / vuelta
		local r = ReglasMomento.vuelta(w, M.Rebote)
		distancia = distanciaPico * r
		campo = campoPico * r
		color = 0
		tono = 1
		estirar = estirarPico * r
		lineas = if estiron then math.max(1 - w * 1.5, 0) else 0
	end
	return {
		distancia = distancia * factor,
		campo = campo * factor,
		color = color * factor,
		tono = 1 + (tono - 1) * factor,
		estirar = estirar,
		lineas = lineas,
	}
end

return ReglasMomento
