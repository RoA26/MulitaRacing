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

-- La personalidad de cada IA (por su nombre): multiplica algunos números de
-- su dificultad. Cada una tiene una ventaja y una contra, para que se sienta
-- distinta sin que ninguna sea mejor en todo: la que galopa mucho falla más,
-- la que dobla bien galopa poco… Así cada una brilla en otra pista (la
-- Pradera y el Volcán tienen rectas largas; el Glaciar y el Cañón, curvas).
-- Un campo que no está = 1 (sin cambio). "EsperaPoder" multiplica las dos
-- esperas de poder. Los números se eligieron midiendo carreras con todas en
-- la misma dificultad (ver docs/decisiones.md, decisión 114).
type Personalidad = {
	-- Para leer en el código y en las pruebas; no se muestra en el juego.
	Estilo: string,
	DistanciaCambioPunto: number?,
	GananciaGiro: number?,
	DesvioLateral: number?,
	AnguloSoltarAcelerador: number?,
	GalopesPorSegundo: number?,
	ErrorGalope: number?,
	ProbabilidadFallo: number?,
	EsperaPoder: number?,
}

local Personalidades: { [string]: Personalidad } = {
	-- Precisa pero galopa poco.
	Pocha = { Estilo = "tranquila", ErrorGalope = 0.75, ProbabilidadFallo = 0.6, GalopesPorSegundo = 0.8 },
	-- Galopa mucho, pero zigzaguea.
	Rulo = { Estilo = "zigzagueante", GalopesPorSegundo = 1.25, DesvioLateral = 1.5 },
	-- Galopa todo el tiempo y se equivoca seguido.
	Chispa = { Estilo = "atropellada", GalopesPorSegundo = 1.3, ProbabilidadFallo = 1.6, ErrorGalope = 1.2 },
	-- Dobla muy bien, pero galopa poco.
	Canela = { Estilo = "curvera", DistanciaCambioPunto = 1.15, GananciaGiro = 1.15, GalopesPorSegundo = 0.8 },
	-- Usa los poderes enseguida; galopa un poco peor.
	Tero = { Estilo = "picante", EsperaPoder = 0.5, ErrorGalope = 1.25 },
	-- Gira tarde, pero casi nunca falla un galope.
	Bataraz = { Estilo = "terca", GananciaGiro = 0.85, ProbabilidadFallo = 0.5 },
	-- Va por el medio y frena antes en las curvas.
	["Ñata"] = { Estilo = "prudente", DesvioLateral = 0.5, AnguloSoltarAcelerador = 0.85 },
	-- Sin cambios: la vara para comparar.
	Pampa = { Estilo = "pareja" },
}

local Facil: Dificultad = {
	DistanciaCambioPunto = 20,
	GananciaGiro = 1.2,
	DesvioLateral = 10,
	AnguloSoltarAcelerador = 50,
	GalopesPorSegundo = 0.2,
	ErrorGalope = 0.15,
	ProbabilidadFallo = 0.25,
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
	GalopesPorSegundo = 0.4,
	ErrorGalope = 0.06,
	ProbabilidadFallo = 0.08,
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

	-- Óvalo del Pelero: al entrar en cada curva con peralte, la IA elige una
	-- de las líneas del tema (ConfiguracionPista, LineasIA). Si tiene un rival
	-- justo adelante (a menos de DistanciaRival studs y AnchoRival de costado),
	-- con esta probabilidad se va por arriba para pasarlo. En cada punto de la
	-- curva se corre al azar hasta Azar studs (para que no vayan en fila).
	LineasOvalo = table.freeze({
		DistanciaRival = 18,
		AnchoRival = 5,
		ProbabilidadPasar = 0.75,
		Azar = 2,
	}),

	-- La varilla trae 3 cargas: la IA suelta cada una cuando tiene un rival
	-- detrás a menos de DistanciaRival studs (así le sirve), pero nunca dos
	-- seguidas antes de EsperaMinima segundos, y si nadie la sigue, igual la
	-- suelta pasados EsperaMaxima (para no guardarla toda la carrera).
	Varilla = table.freeze({
		DistanciaRival = 45,
		EsperaMinima = 0.8,
		EsperaMaxima = 5,
	}),

	Dificultades = table.freeze({
		Facil = table.freeze(Facil),
		Normal = table.freeze(Normal),
		Dificil = table.freeze(Dificil),
	}),

	-- Personalidad de cada nombre (ver arriba). Un nombre sin personalidad
	-- maneja tal cual su dificultad.
	Personalidades = table.freeze(Personalidades),

	-- Nombres de las mulitas de IA (se muestran en el podio). Se reparten en
	-- otro orden en cada carrera (ver ReglasIA.mezclar).
	Nombres = table.freeze({ "Pocha", "Rulo", "Chispa", "Canela", "Tero", "Bataraz", "Ñata", "Pampa" }),

	-- Solo galopa si el próximo punto de la pista está al menos a esta distancia
	-- (studs) y casi derecho (grados): es decir, en una recta.
	DistanciaMinimaRecta = 60,
	AnguloMaximoRecta = 12,
}

return table.freeze(ConfiguracionIA)
