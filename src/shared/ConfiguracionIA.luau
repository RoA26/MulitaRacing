--!strict
-- ConfiguracionIA
-- Cómo manejan las mulitas de IA que llenan los lugares vacíos.
-- La dificultad cambia la HABILIDAD (qué tan bien siguen la pista y qué tan
-- seguido aciertan el galope), nunca la velocidad: corren con la misma física
-- que los jugadores (ManejoArcade).

-- Los números de cada dificultad. Mismo molde para las tres (--!strict avisa si
-- a una le falta un campo).
type Dificultad = {
	-- Studs: a esta distancia del punto de la pista al que apunta, pasa al
	-- siguiente. Más grande = anticipa antes las curvas (mejor línea).
	DistanciaCambioPunto: number,
	-- Qué tan fuerte gira hacia donde quiere ir. Bajo = volantazos tardíos.
	GananciaGiro: number,
	-- Studs: cuánto se aparta al azar del centro de la pista en cada tramo.
	-- Alto = zigzaguea y recorre más.
	DesvioLateral: number,
	-- Grados: si tiene que girar más que esto, suelta el acelerador (para no
	-- chocar en las curvas cerradas).
	AnguloSoltarAcelerador: number,
	-- Galopes que intenta por segundo cuando está en una recta y le alcanza la
	-- estamina (es una probabilidad: 0,3 = en promedio uno cada 3 segundos).
	GalopesPorSegundo: number,
	-- Segundos: qué tan desparejo es su segundo toque (desviación típica).
	-- Con 0,1 de ventana perfecta: 0,04 casi siempre acierta, 0,18 pocas veces.
	ErrorGalope: number,
	-- Probabilidad de equivocarse feo en un galope (apretar enseguida o
	-- olvidarse de confirmar): así hasta la difícil falla de vez en cuando.
	ProbabilidadFallo: number,
	-- Segundos que espera (al azar entre estos dos) antes de usar un poder.
	EsperaPoderMinima: number,
	EsperaPoderMaxima: number,
}

local Facil: Dificultad = {
	DistanciaCambioPunto = 20,
	GananciaGiro = 1.2,
	DesvioLateral = 10,
	AnguloSoltarAcelerador = 50,
	GalopesPorSegundo = 0.15,
	ErrorGalope = 0.18,
	ProbabilidadFallo = 0.3,
	EsperaPoderMinima = 3,
	EsperaPoderMaxima = 10,
}

local Normal: Dificultad = {
	DistanciaCambioPunto = 25,
	GananciaGiro = 1.6,
	DesvioLateral = 5,
	AnguloSoltarAcelerador = 60,
	GalopesPorSegundo = 0.3,
	ErrorGalope = 0.09,
	ProbabilidadFallo = 0.15,
	EsperaPoderMinima = 2,
	EsperaPoderMaxima = 6,
}

local Dificil: Dificultad = {
	DistanciaCambioPunto = 30,
	GananciaGiro = 2,
	DesvioLateral = 2,
	AnguloSoltarAcelerador = 70,
	GalopesPorSegundo = 0.5,
	ErrorGalope = 0.04,
	ProbabilidadFallo = 0.05,
	EsperaPoderMinima = 1,
	EsperaPoderMaxima = 3,
}

local ConfiguracionIA = {
	-- Se agregan IA hasta llegar a esta cantidad de corredores. 0 = sin IA.
	LlenarHasta = 8,

	-- Dificultad de cada IA, en orden: la primera IA es fácil, la segunda normal,
	-- la tercera difícil, la cuarta fácil otra vez… Para que todas sean iguales,
	-- dejar una sola, por ejemplo { "Normal" }.
	DificultadesRelleno = table.freeze({ "Facil", "Normal", "Dificil" }),

	Dificultades = table.freeze({
		Facil = table.freeze(Facil),
		Normal = table.freeze(Normal),
		Dificil = table.freeze(Dificil),
	}),

	-- Nombres de las mulitas de IA (se muestran en el podio).
	Nombres = table.freeze({ "Pocha", "Rulo", "Chispa", "Canela", "Tero", "Bataraz", "Ñata", "Pampa" }),

	-- Solo galopa si el próximo punto de la pista está al menos a esta distancia
	-- (studs) y casi derecho (grados): es decir, en una recta.
	DistanciaMinimaRecta = 60,
	AnguloMaximoRecta = 12,
}

return table.freeze(ConfiguracionIA)
