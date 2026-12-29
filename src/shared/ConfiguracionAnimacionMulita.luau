--!strict
-- ConfiguracionAnimacionMulita
-- Todos los números de cómo se mueve la mulita en cada pantalla: ritmos (paso,
-- trote y galope), resortes de orejas y cola, reacciones (salto, turbo, golpe,
-- susto, ganar), la mulita quieta, el conductor y el costo.
-- Salen de la muestra mula.js (RITMOS y posar), con las velocidades llevadas
-- a las del juego: allá el galope normal llegaba a ~65 y aquí la velocidad
-- máxima es 45 (75 con turbo). Por eso los cortes van multiplicados por ~0,7.
-- Ángulos en grados, tiempos en segundos, distancias en studs.
-- Nada de esto cambia la física: es solo aspecto, en cada computadora.

export type Ritmo = {
	-- En qué parte del ciclo pisa cada pata (atrás izquierda, atrás derecha,
	-- adelante izquierda, adelante derecha), de 0 a 1.
	Fases: { number },
	-- Parte del ciclo con la pata en el piso.
	Apoyo: number,
	-- Cuánto va y viene la cadera, cuánto se dobla la rodilla en el aire.
	Giro: number,
	Dobla: number,
	-- Cuánto sube el cuerpo en el momento de vuelo y cuánto cabecea.
	Sube: number,
	Cabeceo: number,
	-- Cuánto acompaña el cuello.
	Cuello: number,
}

local function ritmo(r: Ritmo): Ritmo
	table.freeze(r.Fases)
	return table.freeze(r)
end

local ConfiguracionAnimacionMulita = {
	Ritmos = table.freeze({
		-- Paso: cuatro tiempos parejos, siempre tres patas en el piso.
		Paso = ritmo({ Fases = { 0, 0.5, 0.25, 0.75 }, Apoyo = 0.62, Giro = 20, Dobla = 38, Sube = 0.05, Cabeceo = 1.5, Cuello = 4 }),
		-- Trote: las patas en diagonal van juntas.
		Trote = ritmo({ Fases = { 0, 0.5, 0.5, 0 }, Apoyo = 0.45, Giro = 28, Dobla = 62, Sube = 0.2, Cabeceo = 1.5, Cuello = 3 }),
		-- Galope: trasera, trasera, delantera, delantera, y un instante con las
		-- cuatro en el aire (de 0,82 a 1 del ciclo).
		Galope = ritmo({ Fases = { 0, 0.12, 0.42, 0.54 }, Apoyo = 0.28, Giro = 44, Dobla = 85, Sube = 0.42, Cabeceo = 7, Cuello = 11 }),
	}),
	-- Mezcla suave entre ritmos: de paso a trote entre estas velocidades, y de
	-- trote a galope entre las otras dos (studs por segundo).
	TroteDesde = 5.5,
	TroteHasta = 11,
	GalopeDesde = 18,
	GalopeHasta = 26,
	-- Ciclos por segundo: Base + PorStud × velocidad, sin pasar de Maximo
	-- (más rápido se ve como un temblor). A 45 da 2,8; con turbo, 3.
	CiclosBase = 0.9,
	CiclosPorStud = 0.042,
	CiclosMaximo = 3,
	-- Debajo de esto, quieta (respira y mueve una oreja).
	VelocidadQuieta = 1,
	-- A esta velocidad las patas ya se mueven del todo (de 0 a esto crecen).
	VelocidadMovimiento = 10,
	-- Velocidad a la que el cuello, las orejas y la cola llegan a su pose de
	-- carrera.
	VelocidadPlena = 42,

	-- Cuello (sobre su reposo de -30) y cabeza (sobre su reposo de -6).
	Cuello = table.freeze({ Turbo = -16, Velocidad = -8, Compensa = 0.9, Susto = 22, Fiesta = -0.3 }),
	Cabeza = table.freeze({ Turbo = 14, Compensa = 0.3, Fiesta = 14, Quieta = 3, Golpe = 16 }),

	-- Orejas y cola con resorte: llegan tarde y se pasan un poco.
	Resorte = table.freeze({ Pasos = 4, Amortiguacion = 9, RigidezOrejas = 160, RigidezCola = 90 }),
	Orejas = table.freeze({
		-- Hacia atrás: en reposo, cuánto más con la velocidad, y en el susto
		-- (negativo = paradas hacia adelante). En la fiesta van hacia adelante.
		Reposo = 28,
		Velocidad = 46,
		Susto = -14,
		Fiesta = -35,
		-- Hacia afuera (sobre la apertura del modelo) en el susto.
		AperturaSusto = -12,
		-- La punta acompaña el cabeceo.
		Cabeceo = 2,
		-- Quieta: cada "Cada" s mueve una oreja (dura "Dura" s).
		TicCada = 3.2,
		TicDesde = 1.2,
		TicHasta = 1.5,
		Tic = 28,
	}),
	Cola = table.freeze({
		Reposo = 70,
		Rapida = 46,
		Susto = -25,
		-- Nunca menos que esto: así no sube hasta el conductor (la prueba
		-- revisa que la punta quede lejos de sus pies).
		Minimo = 44,
		Vaiven = 16,
		VaivenPunta = 20,
		VaivenQuieta = 22,
		VaivenFiesta = 30,
	}),

	-- Cara: párpado (0 abierto, 1 cerrado), inclinación de ceja y boca.
	Cara = table.freeze({
		-- Galope rápido: ojos entrecerrados y boca un poco abierta.
		Rapida = 28,
		ParpadoRapida = 0.3,
		CejaRapida = 16,
		BocaRapida = 7,
		-- Turbo: más entrecerrados y con los dientes.
		ParpadoTurbo = 0.42,
		CejaTurbo = 24,
		BocaTurbo = 20,
		BocaReposo = 3,
		-- Parpadeo: cada "ParpadeoCada" s cierra los ojos "ParpadeoDura" s.
		ParpadeoCada = 3.4,
		ParpadeoDura = 0.13,
		-- Cuánto baja el párpado cerrado y cuánto sube con los ojos grandes.
		BajaParpado = 0.42,
		SubeAsustada = 0.12,
		-- Ojos mareados: la pupila da vueltas en un círculo de este radio.
		RadioMareo = 0.13,
		VueltasMareo = 13,
	}),

	-- Reacciones: cuánto dura cada una.
	Duracion = table.freeze({ Golpe = 1.1, Susto = 1.2, Fiesta = 2.4, Aterrizaje = 0.35 }),
	-- Salto: en el aire recoge las patas (cadera y rodilla) y al caer se
	-- agacha (las rodillas se doblan un momento).
	Aire = table.freeze({ Suavizado = 10, CaderaDelante = 48, CaderaAtras = -42, RodillaDelante = 70, RodillaAtras = 22, Agacha = 40 }),
	-- Turbo: llega y se va suave (por segundo).
	SuavizadoTurbo = 6,
	-- Ganar: se para en dos patas (grados) apoyada en las patas de atrás, y
	-- mueve las de adelante.
	Fiesta = table.freeze({ Pararse = 34, Desde = 0.05, Hasta = 1.7, Patas = 50, VaivenPatas = 18 }),

	-- Quieta: respira, rasca el piso cada "RascaCada" s con la pata de adelante.
	Quieta = table.freeze({ Respira = 0.04, RitmoRespira = 2.2, RascaCada = 5, RascaDesde = 3.6, RascaHasta = 4.5 }),

	-- El conductor acompaña un poco tarde: rebota, se inclina con la
	-- velocidad y el turbo, y el sombrero salta.
	Conductor = table.freeze({
		Rebote = 0.12,
		Retraso = 1.6,
		InclinacionVelocidad = -12,
		InclinacionTurbo = -10,
		Cabeceo = 0.8,
		SubeEnAire = 0.5,
		InclinacionAire = 14,
		SaltoSombrero = 0.1,
		SombreroEnAire = 0.45,
		RetrasoSombrero = 2.4,
	}),

	-- Costo: de esta parte de DistanciaAnimar en adelante ("media distancia"),
	-- las patas se actualizan un cuadro sí y otro no, y la cara, las orejas,
	-- la cola y el conductor no se animan. Tu mulita, siempre completa.
	ProporcionMedia = 0.4,
}

return table.freeze(ConfiguracionAnimacionMulita)
