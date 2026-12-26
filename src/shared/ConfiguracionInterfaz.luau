--!strict
-- ConfiguracionInterfaz
-- Medidas, colores y tiempos de la pantalla de carrera, el velocímetro y la
-- pantalla final. Tamaños en píxeles.
-- (Los números del anillo del galope siguen en ConfiguracionMulita.Interfaz.)

local ConfiguracionInterfaz = {
	-- Color de los textos que no tienen uno propio (blanco).
	ColorTextoComun = Color3.fromRGB(255, 255, 255),

	-- Orden de las capas de pantalla: la de número más alto se dibuja encima.
	Capas = table.freeze({
		Velocimetro = 1,
		Galope = 2,
		Carrera = 3,
		Poder = 3,
		PantallaFinal = 4,
	}),

	-- Velocímetro circular, abajo al centro, con la barra de estamina adentro.
	Velocimetro = table.freeze({
		-- Distancia del borde de abajo de la pantalla al centro del velocímetro.
		CentroDesdeAbajo = 110,
		-- Radio del arco de rayitas.
		Radio = 85,
		-- Cantidad de rayitas y cuánto del círculo ocupan (270° = deja un hueco
		-- abajo, como los velocímetros de verdad).
		Segmentos = 28,
		AnguloTotal = 270,
		AnchoSegmento = 6,
		LargoSegmento = 16,
		-- Disco oscuro de fondo, para que se lea sobre cualquier pista.
		DiametroFondo = 210,
		TransparenciaFondo = 0.4,
		-- Número de velocidad, un poco arriba del centro.
		TamanoTextoVelocidad = 30,
		AltoTextoVelocidad = 34,
		DesplazamientoTexto = -26,
		-- La barra de estamina va un poco abajo del centro.
		DesplazamientoBarra = 14,
		ColorFondo = Color3.fromRGB(20, 20, 20),
		ColorApagado = Color3.fromRGB(70, 70, 70),
		-- Hasta la velocidad máxima normal, verde; lo que da el turbo, naranja.
		ColorNormal = Color3.fromRGB(90, 200, 90),
		ColorTurbo = Color3.fromRGB(255, 150, 40),
	}),

	-- Pantalla durante la carrera.
	Carrera = table.freeze({
		-- Panel arriba a la izquierda: posición, vuelta y tiempo.
		MargenPanel = 20,
		AnchoPanel = 280,
		AltoLinea = 38,
		TamanoTextoPanel = 28,
		TransparenciaPanel = 0.4,
		-- Número grande de la cuenta regresiva (3, 2, 1, ¡YA!).
		TamanoTextoCuenta = 120,
		AnchoCuenta = 500,
		-- Altura en la pantalla: 0 = arriba, 1 = abajo. Algo arriba del centro
		-- para no tapar la mulita.
		AlturaCuenta = 0.4,
		-- Aviso arriba al centro ("La carrera empieza en 10").
		TamanoTextoAviso = 28,
		AnchoAviso = 700,
		AltoAviso = 40,
		MargenAviso = 20,
		ColorPanel = Color3.fromRGB(20, 20, 20),
		ColorCuenta = Color3.fromRGB(255, 220, 80),
	}),

	-- Recuadro del poder, abajo a la derecha, y avisos de efectos.
	Poder = table.freeze({
		Ancho = 220,
		Alto = 70,
		Margen = 20,
		TamanoTextoNombre = 24,
		TamanoTextoTecla = 16,
		TransparenciaFondo = 0.4,
		ColorFondo = Color3.fromRGB(20, 20, 20),
		-- Aviso grande en el centro ("¡Pulgas! Volante invertido").
		TamanoTextoAviso = 34,
		AnchoAviso = 600,
		AltoAviso = 44,
		AlturaAviso = 0.25,
		ColorAvisoPulgas = Color3.fromRGB(255, 170, 90),
		ColorAvisoAlfalfa = Color3.fromRGB(150, 255, 120),
	}),

	-- Pantalla final con el podio y la tabla de tiempos.
	PantallaFinal = table.freeze({
		-- Fondo oscuro que cubre toda la pantalla, para que se lea bien.
		TransparenciaFondo = 0.35,
		ColorFondo = Color3.fromRGB(0, 0, 0),
		AnchoPanel = 600,
		AltoPanel = 600,
		-- Título "Resultados".
		TamanoTitulo = 48,
		AltoTitulo = 60,
		-- Podio: tres columnas (2º, 1º, 3º) con distinta altura.
		AnchoColumna = 150,
		SeparacionColumnas = 12,
		AlturasPodio = table.freeze({ 160, 120, 90 }), -- 1º, 2º, 3º
		ColoresPodio = table.freeze({
			Color3.fromRGB(240, 200, 60), -- oro
			Color3.fromRGB(190, 190, 200), -- plata
			Color3.fromRGB(200, 130, 70), -- bronce
		}),
		AltoNombre = 30,
		TamanoTextoNombre = 22,
		TamanoTextoPodio = 26,
		-- Tabla con todos los tiempos, debajo del podio.
		SeparacionTabla = 24,
		AltoFila = 30,
		TamanoTextoTabla = 22,
	}),
}

return table.freeze(ConfiguracionInterfaz)
