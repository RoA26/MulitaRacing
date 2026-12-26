--!strict
-- ReglasIA
-- Las decisiones de una mulita de IA, como cuentas puras (sin Roblox), para
-- probarlas en pruebas/ReglasIA.prueba.luau. Las usa ControladorIA.
-- El azar llega como una función "aleatorio" que devuelve un número entre 0 y 1:
-- en el juego es Random de Roblox; en la prueba, una semilla fija (así la
-- prueba da siempre lo mismo).

local ReglasIA = {}

export type Dificultad = {
	DistanciaCambioPunto: number,
	GananciaGiro: number,
	DesvioLateral: number,
	AnguloSoltarAcelerador: number,
	GalopesPorSegundo: number,
	ErrorGalope: number,
	ProbabilidadFallo: number,
	EsperaPoderMinima: number,
	EsperaPoderMaxima: number,
}

-- Lleva un ángulo (radianes) al rango de -π a π. Así "girar 350° a la
-- izquierda" se entiende como "10° a la derecha".
function ReglasIA.normalizarAngulo(angulo: number): number
	return (angulo + math.pi) % (2 * math.pi) - math.pi
end

-- Ángulo de una dirección (dx, dz) con la misma convención que el rumbo de
-- ManejoArcade: 0 = hacia -Z ("adelante" en Roblox), positivo = a la izquierda.
function ReglasIA.anguloDe(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- Cuánto girar (de -1 a 1) para pasar del rumbo actual al deseado.
function ReglasIA.giroHacia(rumbo: number, deseado: number, ganancia: number): number
	local diferencia = ReglasIA.normalizarAngulo(deseado - rumbo)
	return math.clamp(diferencia * ganancia, -1, 1)
end

-- ¿Acelera? Suelta el acelerador si tiene que girar mucho (curva cerrada),
-- pero solo si ya va rápido. Una mulita casi quieta no puede girar (ver
-- ManejoArcade: gira según su velocidad), así que si soltara el acelerador para
-- girar se quedaría trabada para siempre (visto en Studio: IA detenidas de
-- costado después de un choque, hasta que reaparecían a los 5 s).
-- "rapidez" es su velocidad (studs/s) y "rapidezParaGirar", la velocidad a la
-- que ya gira del todo (ConfiguracionMulita.Manejo.VelocidadParaGiroCompleto).
function ReglasIA.acelera(rumbo: number, deseado: number, dificultad: Dificultad, rapidez: number, rapidezParaGirar: number): boolean
	if rapidez < rapidezParaGirar then
		return true
	end
	local diferencia = math.abs(ReglasIA.normalizarAngulo(deseado - rumbo))
	return diferencia <= math.rad(dificultad.AnguloSoltarAcelerador)
end

-- ¿Intenta un galope en este cuadro? Es una probabilidad por segundo: con "dt"
-- de un cuadro, la chance de este cuadro es GalopesPorSegundo × dt.
function ReglasIA.quiereGalopar(enRecta: boolean, alcanza: boolean, dt: number, dificultad: Dificultad, aleatorio: () -> number): boolean
	if not (enRecta and alcanza) then
		return false
	end
	return aleatorio() < dificultad.GalopesPorSegundo * dt
end

-- Número al azar con forma de campana (normal), centrado en 0 y con
-- desviación típica 1 (método de Box-Muller).
local function campana(aleatorio: () -> number): number
	local u1 = math.max(aleatorio(), 1e-9) -- nunca 0: log(0) es infinito
	local u2 = aleatorio()
	return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
end

-- Cuántos segundos espera la IA entre el primer y el segundo toque del galope.
-- math.huge = se olvida de confirmar (el servidor lo dará por perdido).
-- "duracionAnillo" y "minimo" son ConfiguracionMulita.Galope.DuracionAnillo y
-- TiempoMinimoConfirmacion.
function ReglasIA.esperaConfirmacion(dificultad: Dificultad, duracionAnillo: number, minimo: number, aleatorio: () -> number): number
	if aleatorio() < dificultad.ProbabilidadFallo then
		-- Fallo feo: la mitad de las veces aprieta enseguida (doble toque),
		-- la otra mitad se olvida.
		return if aleatorio() < 0.5 then minimo / 2 else math.huge
	end
	return math.max(duracionAnillo + campana(aleatorio) * dificultad.ErrorGalope, 0)
end

-- Desvío lateral (studs, con signo) para el próximo tramo.
function ReglasIA.desvioLateral(dificultad: Dificultad, aleatorio: () -> number): number
	return (aleatorio() * 2 - 1) * dificultad.DesvioLateral
end

-- Segundos que espera antes de usar un poder recién recogido.
function ReglasIA.esperaPoder(dificultad: Dificultad, aleatorio: () -> number): number
	local minima, maxima = dificultad.EsperaPoderMinima, dificultad.EsperaPoderMaxima
	return minima + aleatorio() * math.max(maxima - minima, 0)
end

return ReglasIA
