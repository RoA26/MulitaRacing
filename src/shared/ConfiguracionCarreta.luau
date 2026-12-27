--!strict
-- ConfiguracionCarreta
-- El "carromula": la mulita tira de una carreta de madera con llantas de
-- carro, con el conductor sentado adelante y las riendas en la mano.
--
-- La carreta es SOLO ASPECTO: no pesa, no choca y los rayos no la ven. Quien
-- choca y corre sigue siendo la caja de la mulita (ConfiguracionMulita.
-- Apariencia), así que el manejo, la velocidad y el control de trampas no
-- cambian. Por eso tampoco se puede atorar en un puente o en un muro.
--
-- Se arma por PARTES con nombre (Carroceria, Ruedas, Varas, Arnes, Asiento,
-- Toldo, Adornos, Estela). Cada parte tiene "estilos" (colores, material, si
-- se ve): las skins eligen un estilo por parte, sin tocar el manejo.
--
-- Medidas en studs. Las posiciones de la carreta se miden desde el
-- ENGANCHE (el punto donde la carreta se une a la mulita, atrás de la caja):
-- +Z es hacia atrás, Y = 0 es la altura del centro de la caja.

export type Estilo = {
	Nombre: string,
	-- Color principal (madera, goma de la llanta, tela del toldo…).
	Color: Color3,
	-- Color de los detalles (bordes, llanta de metal, flecos…).
	ColorDetalle: Color3,
	-- Material por nombre (como en Enum.Material): "WoodPlanks", "Fabric"…
	Material: string,
	-- false = la parte no se arma (por ejemplo, sin toldo).
	Visible: boolean,
}

local rgb = Color3.fromRGB

local function estilo(nombre: string, color: Color3, detalle: Color3, material: string, visible: boolean?): Estilo
	return table.freeze({
		Nombre = nombre,
		Color = color,
		ColorDetalle = detalle,
		Material = material,
		Visible = visible ~= false,
	})
end

local MADERA = rgb(150, 100, 60)
local MADERA_OSCURA = rgb(95, 62, 38)

-- Los estilos de cada parte. El primero de "PorDefecto" es el que lleva todo
-- el mundo; las skins (ConfiguracionTienda, campo Partes) pueden elegir otros.
local Estilos: { [string]: { [string]: Estilo } } = {
	Carroceria = {
		Madera = estilo("Madera", MADERA, MADERA_OSCURA, "WoodPlanks"),
		Pintada = estilo("Pintada", rgb(200, 60, 50), rgb(245, 225, 180), "SmoothPlastic"),
	},
	Ruedas = {
		-- Llanta de carro: goma negra con el centro de metal.
		Carro = estilo("Carro", rgb(30, 30, 32), rgb(175, 178, 185), "SmoothPlastic"),
		Dorada = estilo("Dorada", rgb(30, 30, 32), rgb(240, 190, 60), "SmoothPlastic"),
	},
	Varas = {
		Madera = estilo("Madera", MADERA_OSCURA, MADERA, "Wood"),
	},
	Arnes = {
		Cuero = estilo("Cuero", rgb(70, 45, 30), rgb(200, 170, 60), "SmoothPlastic"),
	},
	Asiento = {
		Madera = estilo("Madera", MADERA, rgb(180, 50, 45), "Wood"),
	},
	Toldo = {
		-- Sin toldo por defecto: tapa la vista de la cámara de atrás.
		Sin = estilo("Sin toldo", rgb(240, 235, 220), MADERA_OSCURA, "Fabric", false),
		Lona = estilo("Lona", rgb(240, 235, 220), MADERA_OSCURA, "Fabric"),
	},
	Adornos = {
		Banderines = estilo("Banderines", rgb(250, 190, 30), rgb(215, 45, 45), "SmoothPlastic"),
		Sin = estilo("Sin adornos", rgb(250, 190, 30), rgb(215, 45, 45), "SmoothPlastic", false),
	},
	-- La estela no tiene piezas: solo marca de dónde sale la estela arcoíris
	-- del súper turbo (atrás de la carreta).
	Estela = {
		Normal = estilo("Normal", rgb(255, 255, 255), rgb(255, 255, 255), "SmoothPlastic"),
	},
}
for _, porEstilo in Estilos do
	table.freeze(porEstilo)
end

local ConfiguracionCarreta = {
	-- Orden en que se arman las partes (y nombre de la carpeta de cada una).
	Partes = table.freeze({ "Carroceria", "Ruedas", "Varas", "Arnes", "Asiento", "Toldo", "Adornos", "Estela" }),
	Estilos = table.freeze(Estilos),
	PorDefecto = table.freeze({
		Carroceria = "Madera",
		Ruedas = "Carro",
		Varas = "Madera",
		Arnes = "Cuero",
		Asiento = "Madera",
		Toldo = "Sin",
		Adornos = "Banderines",
		Estela = "Normal",
	}),

	-- Dónde se engancha, respecto del centro de la caja (atrás de la caja,
	-- que mide 6 de largo).
	Enganche = Vector3.new(0, 0, 3),

	-- Medidas (desde el enganche). La carreta es apenas más ancha que la caja
	-- (3): así casi nunca se mete en un muro en las curvas.
	Carroceria = table.freeze({
		Ancho = 2.5,
		Largo = 4.2,
		-- Desde el enganche hasta el frente de la caja de la carreta. Deja
		-- lugar para la cola de la mulita y las piernas del conductor.
		Inicio = 1.6,
		AlturaPiso = -0.45,
		GrosorPiso = 0.3,
		AltoBaranda = 0.9,
		GrosorBaranda = 0.18,
	}),
	Ruedas = table.freeze({
		-- Radio de la llanta: con este radio toca el suelo (la caja mide 4 de
		-- alto, el suelo está 2 debajo del centro).
		Radio = 1.25,
		Ancho = 0.5,
		-- Distancia del centro a cada rueda (por fuera de la caja de la carreta).
		X = 1.55,
		-- Eje, desde el enganche hacia atrás.
		Z = 4.1,
		-- Centro de metal y los dos rayos que dejan ver que gira.
		DiametroCentro = 1.2,
	}),
	Varas = table.freeze({
		-- Cada vara sale del frente de la carreta y llega al costado de la
		-- mulita, hasta esta distancia por delante del enganche.
		Largo = 5.4,
		X = 1.05,
		Altura = 0.1,
		Grosor = 0.2,
	}),
	Asiento = table.freeze({
		Ancho = 2.1,
		Fondo = 0.9,
		-- Desde el enganche hacia atrás, y altura de la tabla.
		Z = 2.25,
		Altura = 0.5,
		Grosor = 0.3,
		AltoRespaldo = 0.8,
	}),
	Toldo = table.freeze({
		Desde = 3.2,
		Altura = 2.6,
	}),

	-- El conductor sentado.
	Conductor = table.freeze({
		-- Alto del avatar parado. Cualquier avatar (chico, grande, ancho) se
		-- escala a este alto: así siempre cabe en el asiento y no tapa la vista.
		AltoAvatar = 4.4,
		-- Pose sentada, en grados: caderas hacia adelante, rodillas hacia
		-- abajo, brazos hacia adelante con las riendas.
		Caderas = 90,
		Rodillas = -90,
		Hombros = 55,
		Codos = 25,
		-- Riendas: una cuerda fina desde cada mano hasta la boca de la mulita.
		GrosorRiendas = 0.08,
		ColorRiendas = rgb(70, 45, 30),
		-- Las IA llevan un conductor simple (piezas). Colores de la camisa
		-- (uno por IA, en orden) y de la piel y el sombrero.
		CamisasIA = table.freeze({
			rgb(215, 70, 60), rgb(60, 120, 200), rgb(70, 160, 90), rgb(230, 170, 40),
			rgb(150, 80, 180), rgb(40, 160, 170), rgb(230, 120, 160), rgb(120, 120, 130),
		}),
		PielIA = rgb(225, 180, 140),
		SombreroIA = rgb(190, 150, 80),
	}),

	-- El vaivén de la carreta (lo calcula cada computadora, solo en pantalla).
	Vaiven = table.freeze({
		-- En una curva, la carreta va "atrasada": gira lo que la mulita giró
		-- en este tiempo (segundos), hasta GiroMaximo grados.
		Retraso = 0.14,
		GiroMaximo = 22,
		-- Cuánto de la inclinación de la mulita copia la carreta.
		ProporcionInclinacion = 0.6,
		-- Traqueteo al correr: sube y baja un poquito.
		AlturaTraqueteo = 0.07,
		TraqueteosPorStud = 0.35,
		-- En el aire, cabecea al revés que la mulita (cuelga atrás).
		ProporcionCabeceo = -0.5,
		-- Inclinación por la pendiente: se busca el suelo debajo del eje.
		LargoRayo = 8,
		PendienteMaxima = 25,
		-- Qué tan rápido sigue a la mulita (más alto = más pegada).
		Suavizado = 7,
		-- Al recibir un golpe, el tambaleo de la carreta es más grande que el
		-- de la mulita (la carreta es lo que "patina").
		ProporcionTambaleo = 1.4,
		-- Las carretas más lejos que esto de la cámara no se animan (de lejos
		-- no se nota y cada movimiento cuesta trabajo a la computadora).
		DistanciaAnimar = 140,
	}),
	-- Solo las piezas más grandes que esto (largo de la diagonal, en studs)
	-- hacen sombra: con 8 carromulas son cientos de piezas.
	TamanoSombra = 3,
}

return table.freeze(ConfiguracionCarreta)
