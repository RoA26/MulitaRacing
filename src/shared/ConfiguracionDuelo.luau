--!strict
-- ConfiguracionDuelo
-- Los números del duelo de flechas "GO BEYOND": una vez por carrera, en un
-- momento al azar de la mitad de la carrera. Entran todos los que siguen
-- corriendo. Premio para los 3 mejores puestos en aciertos: súper turbo
-- demencial, fuerte y medio. (El viejo poder "¡Pique!", que retaba a 3
-- rivales, ya no existe: el pique es una pasiva del galope.)
--
-- Cómo es:
--   1. Aviso con la frase en grande (se sigue corriendo a velocidad normal).
--   2. Salen flechas de a una, las mismas para todos. Cada una tiene su
--      propio tiempo, cada vez más corto. Se responde con flechas, WASD, la
--      cruz del mando o deslizando el dedo en el celular.
--   3. Fallar o no responder no corta: sigue la próxima. Gana el que tiene
--      más aciertos; la velocidad no desempata (los empatados reciben el
--      mismo premio). Con cero aciertos no hay premio.
-- El servidor juzga todo con su reloj: el cliente solo dice qué flecha
-- apretó y para cuál.

-- Cómo juega una dificultad de IA: la probabilidad de acertar va de
-- AciertoPrimera (la primera flecha, la más lenta) a AciertoUltima (la última,
-- la más rápida); tarda en reaccionar entre ReaccionMinima y ReaccionMaxima
-- segundos. Si tarda más que el tiempo de la flecha, no llega.
export type DueloIA = {
	AciertoPrimera: number,
	AciertoUltima: number,
	ReaccionMinima: number,
	ReaccionMaxima: number,
}

-- Un premio de súper turbo: velocidad extra y cuánto dura.
export type Premio = {
	Nombre: string,
	VelocidadExtra: number,
	Duracion: number,
}

local ConfiguracionDuelo = {
	-- ── Las flechas ──
	Simbolos = table.freeze({ "Arriba", "Derecha", "Abajo", "Izquierda" }),
	Flechas = 8,
	-- Segundos para responder la primera y la última; las del medio van
	-- bajando parejo (cada una, el mismo porcentaje menos que la anterior).
	TiempoPrimera = 0.7,
	TiempoUltima = 0.35,
	-- Pausa entre una flecha y la siguiente (se ve si acertaste).
	PausaEntreFlechas = 0.3,
	-- Contra trampas: una respuesta que llega antes de esto desde que salió
	-- la flecha no vale (nadie reacciona tan rápido; un programa sí). No
	-- cuenta como error: se ignora.
	ReaccionMinima = 0.12,
	-- Compensación del lag: una respuesta que llega tarde vale si el atraso
	-- no pasa del ping de ese jugador, con estos topes (segundos). Así, quien
	-- tiene mal internet no pierde flechas que apretó a tiempo, y nadie puede
	-- pedir más margen que MargenLagMaximo.
	MargenLagMinimo = 0.05,
	MargenLagMaximo = 0.15,

	-- ── Cámara lenta (durante el aviso y las flechas, para todos) ──
	-- Todas las mulitas van como mucho a esta proporción de la velocidad
	-- máxima. Con 1 no hay cámara lenta: se responde corriendo. (Era 0,35;
	-- se deja el número para poder volver atrás.)
	FactorLento = 1,

	-- ── Evento "GO BEYOND" ──
	Evento = table.freeze({
		Activado = true,
		Frase = "GO BEYOND",
		-- Segundos del aviso (pantalla oscurecida y la frase en grande).
		Aviso = 1.5,
		-- Ocurre cuando el que va primero pasa un punto al azar entre estas
		-- fracciones de la carrera (0 = largada, 1 = meta): nunca en la
		-- salida ni en la recta final.
		DesdeFraccion = 0.3,
		HastaFraccion = 0.7,
		-- Si en ese momento alguien toma un MaxSpeed, el evento espera a que
		-- termine; pero si el primero ya pasó esta fracción, se suspende (así
		-- nunca cae cerca de la meta).
		LimiteFraccion = 0.85,
		-- Premios del 1º, 2º y 3º puesto en aciertos (más que el súper turbo
		-- del galope, que da +60 por 4 s, solo el demencial).
		Premios = table.freeze({
			table.freeze({ Nombre = "SÚPER TURBO DEMENCIAL", VelocidadExtra = 75, Duracion = 4 } :: Premio),
			table.freeze({ Nombre = "SÚPER TURBO FUERTE", VelocidadExtra = 60, Duracion = 3.5 } :: Premio),
			table.freeze({ Nombre = "SÚPER TURBO MEDIO", VelocidadExtra = 45, Duracion = 3 } :: Premio),
		}),
		-- Hace falta al menos esta cantidad de corredores para el evento.
		MinimoParticipantes = 2,
		-- Segundos que las franjas tapan la pantalla de los participantes
		-- (mientras, maneja la ayuda y nadie recibe golpes). Con 0 no tapan:
		-- entran directo a la banda de arriba y se sigue manejando.
		SegundosTapado = 0,
	}),

	-- Segundos después de un duelo en los que no puede empezar otro (hoy hay
	-- uno solo por carrera; queda por si vuelven a ser más).
	EsperaEntreDuelos = 15,

	-- ── IA ──
	IA = table.freeze({
		Facil = table.freeze({
			AciertoPrimera = 0.8,
			AciertoUltima = 0.25,
			ReaccionMinima = 0.3,
			ReaccionMaxima = 0.55,
		} :: DueloIA),
		Normal = table.freeze({
			AciertoPrimera = 0.9,
			AciertoUltima = 0.45,
			ReaccionMinima = 0.25,
			ReaccionMaxima = 0.45,
		} :: DueloIA),
		Dificil = table.freeze({
			AciertoPrimera = 0.97,
			AciertoUltima = 0.65,
			ReaccionMinima = 0.2,
			ReaccionMaxima = 0.36,
		} :: DueloIA),
	} :: { [string]: DueloIA }),

	-- ── Pantalla ──
	-- Cuánto se oscurece la pantalla en el aviso (0 = nada, 1 = negro) y en
	-- cuánto tiempo entra y sale (despacio: sin destellos). Con "efectos
	-- reducidos" se oscurece menos y la pantalla no pierde color.
	Oscuridad = 0.55,
	OscuridadReducida = 0.3,
	TiempoOscurecer = 0.35,
	Desaturacion = -0.45,
	TiempoTransicion = 0.25,
	-- Segundos que se muestra el resultado.
	TiempoMensaje = 2.5,
	-- Celular: cuántos puntos tiene que deslizar el dedo para contar.
	DeslizarMinimo = 30,
}

return table.freeze(ConfiguracionDuelo)
