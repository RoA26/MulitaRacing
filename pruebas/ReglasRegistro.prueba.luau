--!strict
-- Prueba de ReglasRegistro: la memoria corta y el informe de la validación de
-- velocidad, y el modo "solo registrar".

local Prueba = require("./Prueba")
local ReglasRegistro = require("../src/server/ReglasRegistro")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasRegistro")

-- El modo: solo "SoloRegistrar" deja de castigar; lo demás castiga.
prueba.comprobar(ReglasRegistro.debeCastigar("Castigar"), "Castigar castiga")
prueba.comprobar(not ReglasRegistro.debeCastigar("SoloRegistrar"), "SoloRegistrar no castiga")
prueba.comprobar(ReglasRegistro.debeCastigar("soloregistrar"), "un texto mal escrito castiga")
prueba.comprobar(ReglasRegistro.debeCastigar(""), "un texto vacío castiga")
local modo = ConfiguracionMulita.ValidacionVelocidad.Modo
prueba.comprobar(modo == "Castigar" or modo == "SoloRegistrar", "el modo de la configuración es uno de los dos")

-- La lista nunca pasa del máximo y olvida lo más viejo.
local lista: { ReglasRegistro.Evento } = {}
for i = 1, 20 do
	ReglasRegistro.anotar(lista, i, "evento " .. i, 12)
end
prueba.igual(#lista, 12, "se guardan como mucho 12")
prueba.igual(lista[1].texto, "evento 9", "se olvidan los más viejos")
prueba.igual(lista[12].texto, "evento 20", "el último queda al final")

-- Solo entran los de la ventana, en orden.
local recientes = ReglasRegistro.recientes(lista, 20, 3)
prueba.igual(#recientes, 4, "ventana de 3 s: del 17 al 20")
prueba.igual(recientes[1].texto, "evento 17", "del más viejo...")
prueba.igual(recientes[4].texto, "evento 20", "...al más nuevo")
prueba.igual(#ReglasRegistro.recientes({}, 5, 10), 0, "sin eventos, lista vacía")

-- El informe lleva todo lo que se pidió: pista, posición, velocidad, límite y
-- lo que pasó antes.
local sospecha: ReglasRegistro.Sospecha = {
	nombre = "Ana",
	pista = "Cañón",
	motivo = "golpe de velocidad",
	x = 10.4,
	y = 3,
	z = -250.6,
	rapidez = 173.2,
	vertical = -12,
	limite = 98,
	castigada = false,
	estado = { "turbo", "física del servidor" },
	omitidas = 0,
}
local eventos: { ReglasRegistro.Evento } = {
	{ tiempo = 98.8, texto = "golpe de 40 studs/s" },
	{ tiempo = 99.5, texto = "reaparición" },
}
local texto = ReglasRegistro.informe(sospecha, eventos, 100)
local function contiene(parte: string, mensaje: string)
	prueba.comprobar(string.find(texto, parte, 1, true) ~= nil, mensaje .. " (" .. texto .. ")")
end
contiene("SOSPECHA (solo registrar) Ana", "dice que no se castigó")
contiene("Cañón", "lleva la pista")
contiene("posición (10, 3, -251)", "lleva la posición")
contiene("velocidad 173 (vertical -12), límite 98", "lleva velocidad y límite")
contiene("estado: turbo, física del servidor", "lleva el estado")
contiene("-1.2 s golpe de 40 studs/s; -0.5 s reaparición", "lleva lo de antes, en orden")

prueba.comprobar(string.find(texto, "sin informe", 1, true) == nil, "sin omitidas no lo menciona")
sospecha.omitidas = 7
prueba.comprobar(
	string.find(ReglasRegistro.informe(sospecha, {}, 100), "y 7 sospechas más sin informe", 1, true) ~= nil,
	"cuenta las sospechas sin informe"
)
sospecha.omitidas = 0

-- Un informe cada "espera" segundos por jugador.
prueba.comprobar(ReglasRegistro.tocaInforme(nil, 5, 2), "el primero siempre se escribe")
prueba.comprobar(not ReglasRegistro.tocaInforme(5, 6.9, 2), "antes de la espera, no")
prueba.comprobar(ReglasRegistro.tocaInforme(5, 7, 2), "pasada la espera, sí")

sospecha.castigada = true
sospecha.estado = {}
local castigado = ReglasRegistro.informe(sospecha, {}, 100)
prueba.comprobar(string.find(castigado, "CASTIGADO Ana", 1, true) ~= nil, "dice que se castigó")
prueba.comprobar(string.find(castigado, "estado: normal", 1, true) ~= nil, "sin estado dice normal")
prueba.comprobar(string.find(castigado, "antes: nada anotado", 1, true) ~= nil, "sin eventos lo dice")

prueba.terminar()
