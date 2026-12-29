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
		-- Botones táctiles: debajo de los avisos, encima del velocímetro.
		Controles = 2,
		-- El duelo de flechas: encima de todo (en el celular, su capa
		-- transparente para deslizar tapa los botones, así no se aprietan).
		Duelo = 5,
		-- El menú, encima del duelo y de Opciones (cuando está abierto no se
		-- corre), y la mancha de la transición, encima de todo.
		Menu = 7,
		-- La tienda y las misiones cuando se abren desde el menú: encima de él.
		SobreMenu = 8,
		Transicion = 9,
	}),

	-- Escala para pantallas bajas (celular): ver EscalaInterfaz. La interfaz está
	-- diseñada para una pantalla de AltoReferencia puntos de alto o más; en una
	-- más baja se achica en proporción, sin bajar de Minima (más chica no se
	-- leería) ni pasar de Maxima (no se agranda).
	-- Por eso ninguna letra de la interfaz es menor que 20: al 60 % queda en 12,
	-- lo mínimo que se lee bien en un celular.
	Escala = table.freeze({
		AltoReferencia = 650,
		Minima = 0.6,
		Maxima = 1,
	}),

	-- Velocímetro: un anillo de rayitas en el suelo, alrededor de tu mulita
	-- (en el mundo, no en la pantalla), y abajo a la derecha el velocímetro
	-- de recortes, con dos estilos a elegir en Opciones (Herradura o Tajada),
	-- la barra de estamina y el poder guardado.
	Velocimetro = table.freeze({
		-- Dónde iba el cartel viejo (abajo al centro). Ya no se dibuja, pero
		-- el anillo del galope (GalopeCliente) se ubica con estos números y
		-- queda donde estaba.
		CentroDesdeAbajo = 52,
		AltoFondo = 76,

		-- ── El conjunto de abajo a la derecha (en puntos de diseño) ──
		-- Mide AnchoConjunto × AltoConjunto; si eso pasa de AnchoMaximo de
		-- la pantalla (una tableta angosta), se achica entero.
		AnchoConjunto = 330,
		AltoConjunto = 200,
		Margen = 24,
		AnchoMaximo = 0.28,
		-- La barra de estamina (torcida) y cuándo se pone roja.
		AnchoEstamina = 190,
		AltoEstamina = 16,
		GiroEstamina = -4,
		EstaminaBaja = 0.3,
		-- El medidor del pique: 4 segmentos torcidos a la izquierda de la
		-- barra de estamina. Blancos mientras se carga (uno cada 25); rojos
		-- mientras está activo, y se van apagando hasta que termina.
		SegmentosPique = 4,
		AnchoSegmentoPique = 20,
		AltoSegmentoPique = 18,
		SeparacionPique = 4,
		GiroSegmentoPique = 12,
		-- La insignia del poder guardado, a la izquierda.
		AnchoPoder = 130,
		AltoPoder = 58,
		GiroPoder = 4,
		-- La casilla de reserva: más chica y apagada, encima de la insignia,
		-- con la tecla para cambiar. Al cambiar, las dos se cruzan en
		-- CruceReserva segundos. (Sencilla a propósito: el diseño final de
		-- esta zona va en otro prompt.)
		AnchoReserva = 96,
		AltoReserva = 40,
		SeparacionReserva = 8,
		TransparenciaReserva = 0.35,
		CruceReserva = 0.15,
		-- Con turbo, la cifra crece así y sale la estrella roja detrás.
		EscalaTurbo = 1.15,

		-- Colores de las rayitas del anillo del suelo: apagadas; hasta la
		-- velocidad máxima normal, verde; lo que da el turbo, naranja.
		ColorApagado = Color3.fromRGB(70, 70, 70),
		ColorNormal = Color3.fromRGB(90, 200, 90),
		ColorTurbo = Color3.fromRGB(255, 150, 40),

		-- ── Herradura: abierta hacia abajo, 16 segmentos ──
		Herradura = table.freeze({
			Diametro = 170,
			Grosor = 22,
			-- Cuánto del círculo ocupa (el resto, abajo, queda abierto).
			Angulo = 260,
			-- 8 blancos, 4 rojos, 4 amarillos.
			Blancos = 8,
			Rojos = 4,
			Amarillos = 4,
			AnchoSegmento = 9,
			LargoSegmento = 16,
			TamanoCifra = 54,
		}),

		-- ── Tajada: un recorte torcido con la cifra y 14 barras encima ──
		Tajada = table.freeze({
			Ancho = 190,
			Alto = 92,
			Giro = -6,
			-- 7 blancas, 3 rojas, 4 amarillas, cada una más alta.
			Blancas = 7,
			Rojas = 3,
			Amarillas = 4,
			AnchoBarra = 10,
			AltoBarraMinimo = 10,
			AltoBarraMaximo = 46,
			TamanoCifra = 70,
		}),

		-- El anillo alrededor de la mulita (medidas en studs). Es una herradura
		-- abierta hacia adelante: así nunca dibuja sobre el camino que viene.
		Anillo = table.freeze({
			-- Rodea todo el carromula (mulita y carreta): su centro está este
			-- número de studs detrás del centro de la mulita, a mitad de camino
			-- entre la cabeza y la cola de la carreta.
			CentroAtras = 2.7,
			Radio = 7.5,
			-- Con turbo se agranda, despacio (TiempoTransicion), y con súper
			-- turbo, más.
			RadioTurbo = 8.3,
			RadioSuperTurbo = 9.1,
			TiempoTransicion = 0.3,
			Segmentos = 26,
			-- Cuánto del círculo ocupa: 250° deja abiertos 110° adelante.
			AnguloTotal = 250,
			AnchoSegmento = 0.3,
			LargoSegmento = 1,
			-- Nitidez del dibujo (puntos por stud).
			PixelesPorStud = 30,
			-- Altura sobre el suelo, para que no parpadee contra él.
			AlturaSobreSuelo = 0.2,
			-- Hasta dónde se busca el suelo debajo de la mulita. En el aire
			-- (un salto, un golpe) el anillo sigue a la mulita.
			LargoRayo = 10,
			-- Las rayitas apagadas, casi transparentes: se ve solo lo encendido.
			TransparenciaApagado = 0.75,
			-- Súper turbo: los colores del arcoíris dan una vuelta por el anillo
			-- en este tiempo (lento a propósito: nada de destellos). Con efectos
			-- reducidos el arcoíris queda quieto.
			PeriodoArcoiris = 4,
		}),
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
		TamanoTextoTecla = 20,
		TransparenciaFondo = 0.4,
		ColorFondo = Color3.fromRGB(20, 20, 20),
		-- Aviso grande en el centro ("¡Pulgas! Volante invertido").
		TamanoTextoAviso = 34,
		AnchoAviso = 700,
		AltoAviso = 44,
		AlturaAviso = 0.25,
		ColorAvisoPulgas = Color3.fromRGB(255, 170, 90),
		ColorAvisoSueno = Color3.fromRGB(190, 160, 255),
		ColorAvisoRebufo = Color3.fromRGB(170, 225, 255),
		ColorAvisoPenon = Color3.fromRGB(255, 120, 90),
		ColorAvisoGorra = Color3.fromRGB(130, 200, 255),
	}),

	-- El aviso del batazo cuando el muñeco te alcanza: grande, arriba al
	-- centro, con tres puntos que se encienden con cada golpe.
	Batazo = table.freeze({
		Altura = 0.33,
		Ancho = 420,
		Alto = 70,
		TamanoTexto = 30,
		TamanoPuntos = 26,
		ColorTexto = Color3.fromRGB(255, 220, 120),
		ColorAhora = Color3.fromRGB(120, 230, 255),
		ColorFondo = Color3.fromRGB(40, 25, 10),
		TransparenciaFondo = 0.3,
	}),

	-- El dial del poder "MaxSpeed": a la derecha, a media altura, chico
	-- (no tapa la pista). Redondo y violeta: no se confunde con el anillo
	-- verde del galope (alrededor del carromula) ni con el arcoíris del
	-- súper turbo. Los colores del poder están en ConfiguracionPoderes.
	TripleAcierto = table.freeze({
		Tamano = 150,
		Margen = 30,
		-- Altura del centro del dial (0 = arriba, 1 = abajo).
		Altura = 0.42,
		GrosorAguja = 5,
		-- Puntos que dibujan la zona marcada (uno cada tantos grados).
		GradosPorPunto = 3,
		TamanoPunto = 9,
		TamanoTitulo = 20,
		TamanoTecla = 16,
		TamanoResultado = 26,
		TamanoFin = 30,
		ColorFondo = Color3.fromRGB(30, 15, 50),
		TransparenciaFondo = 0.25,
		ColorAcierto = Color3.fromRGB(90, 230, 110),
		ColorFallo = Color3.fromRGB(230, 70, 70),
		ColorPendiente = Color3.fromRGB(120, 110, 140),
		-- Segundos que queda el cartel del resultado final.
		DuracionFin = 1.6,
	}),

	-- Botón "Opciones" (arriba a la derecha) y su panel: efectos completos o
	-- reducidos, volumen de los sonidos y de la música.
	-- El contador de cuadros por segundo (ContadorFps): chico, arriba a la
	-- derecha, también en carrera. Se prende en el menú → OPCIONES.
	ContadorFps = table.freeze({
		Ancho = 64,
		Alto = 22,
		Margen = 6,
		TamanoTexto = 14,
		ColorFondo = Color3.fromRGB(20, 20, 20),
		Transparencia = 0.5,
	}),

	-- El menú de recortes (MenuPrincipal): una mancha negra a la izquierda
	-- con las opciones y un dibujo 3D por opción a la derecha. Se abre con
	-- el botón MENÚ del lobby, la tecla M o el botón Select del mando.
	Menu = table.freeze({
		Tecla = "M",
		-- El botón MENÚ (arriba a la izquierda, debajo de la barra de Roblox).
		AnchoBoton = 120,
		AltoBoton = 48,
		GiroBoton = -4,
		-- La mancha: cuánto del ancho tapa y cuánto está torcida.
		AnchoMancha = 0.47,
		GiroMancha = 4,
		Dientes = 9,
		-- Las opciones: alto de cada una (fracción de la pantalla; nunca
		-- menos de AltoMinimo puntos, para el dedo) y sus giros, uno por fila.
		AltoOpcion = 0.115,
		AltoMinimo = 52,
		-- En pantallas bajas (celular apaisado) el menú principal puede bajar
		-- hasta este alto para que entren todas: 44 es el mínimo para un dedo.
		AltoMinimoBajo = 44,
		-- Separación mínima entre opciones cuando no entran.
		SeparacionMinima = 4,
		Giros = table.freeze({ -4, 3, -2, 5, -3, 2, -5, 4, -1, 3 }),
		-- La opción elegida crece así.
		EscalaElegida = 1.15,
		-- En las pantallas de adentro (más filas), filas más bajas.
		AltoFila = 0.075,
		EntreFilas = 0.04,
		AltoTitulo = 90,
		-- El dibujo 3D: cuánto se corre al entrar/salir y cuánto gira por
		-- segundo (quieto con efectos reducidos).
		Corrimiento = 14,
		Giro3D = 25,
		Entrada3D = 0.35,
		-- Volver al menú estando apuntado te saca de la próxima carrera: este
		-- aviso corto lo dice (segundos que se ve).
		AvisoRetiro = "TE SALISTE DE LA PRÓXIMA CARRERA",
		DuracionAviso = 2.5,
	}),

	-- Misiones de hoy, récords y mejores tiempos (PanelProgreso). Usa los
	-- tamaños y colores de la tienda; aquí solo lo propio.
	Progreso = table.freeze({
		AltoFila = 28,
		AnchoBotonPista = 120,
		ColorCumplida = Color3.fromRGB(120, 220, 130),
		ColorMio = Color3.fromRGB(255, 215, 90),
		ColorPistaElegida = Color3.fromRGB(60, 110, 160),
		-- El aviso de "¡Nuevo récord!" o "Misión cumplida": arriba, en el centro.
		AlturaAviso = 0.14,
		TamanoTextoAviso = 28,
		DuracionAviso = 4,
	}),

	-- Duelo de flechas GO BEYOND, con el estilo de recortes (colores y letras
	-- en ConfiguracionRecortes). Lo dibuja DueloCliente. Se responde
	-- corriendo: las franjas entran directo a la banda de arriba y nunca
	-- tapan la pantalla.
	Duelo = table.freeze({
		-- ── Las franjas grandes (una por corredor) ──
		-- Columnas torcidas, una al lado de la otra, que caen de arriba y de
		-- abajo por turno dentro de la banda. Todas adentro en menos de 0,3 s:
		-- (franjas - 1) × EntreFranjas + EntradaFranja = 2 × 0,05 + 0,18.
		GiroFranja = -6,
		AltoFranja = 1.3,
		SobranteFranja = 0.06,
		EntreFranjas = 0.05,
		EntradaFranja = 0.18,
		-- Segundos que se ve el título debajo de la banda, antes de que entre
		-- la cinta de flechas (la primera flecha sale con el aviso, 1,5 s).
		DuracionTitulo = 1.2,
		Encoger = 0.2,
		-- La banda de arriba: en el medio (los costados son del panel de
		-- posición y de Opciones) y no más del 18 % del alto.
		BandaX = 0.22,
		BandaAncho = 0.56,
		-- (Las franjas son 1,3 veces más altas que la banda y van giradas:
		-- con 0,15 llegaban al 20 % de la pantalla; con 0,12, al ~15 %.)
		BandaAlto = 0.12,
		-- La franja de quien va ganando se ensancha (proporción).
		EnsancheLider = 1.35,
		-- ── El título ("GO BEYOND"), justo debajo de la banda ──
		AltoTitulo = 70,
		AlturaTitulo = 0.22,
		-- Tiene que terminar de caer antes de encogerse: si el título es
		-- largo, sus letras caen más seguido (nunca se atrasa la flecha).
		TituloMaximo = 0.45,
		-- En el evento se ve al jugador y a los que van más cerca.
		CercanosEvento = 2,
		-- La cámara del avatar en cada franja (studs desde la mulita: X a la
		-- izquierda, Y arriba, Z adelante es negativo) y su campo visual.
		CamaraAvatar = Vector3.new(-7, 3, -10.5),
		MiraAvatar = Vector3.new(0, 1.8, 2),
		CampoVisual = 38,
		-- ── La cinta de flechas, abajo en el centro ──
		-- Entre el anillo del galope (más arriba) y el borde de abajo; los
		-- costados son de los botones del celular y del velocímetro.
		CintaDesdeAbajo = 64,
		GiroCinta = -3,
		AltoCinta = 66,
		TamanoActual = 84,
		TamanoSiguiente = 38,
		SeparacionFlechas = 10,
		-- Lo que sale al acertar (uno al azar) y al fallar.
		Gritos = table.freeze({ "¡ESO!", "¡DALE!", "¡UEPA!", "¡BRAVO!" }),
		GritoFallo = "¡UY!",
		DuracionGrito = 0.55,
		TamanoGrito = 44,
		-- La ayuda ("Responde cada flecha: …"), encima de la cinta.
		TamanoAyuda = 24,
		-- Donde va el cartel del tutorial durante el duelo: debajo de la banda.
		AlturaAyudaTutorial = 0.19,
		-- ── El letrero del final (como mucho un tercio de la pantalla) ──
		AnchoLetrero = 0.42,
		AltoLetrero = 0.3,
		AlturaLetrero = 0.2,
		DuracionLetrero = 1.5,
		AltoTituloLetrero = 52,
	}),

	-- Tarjetas del borde para los que NO están en el duelo ("GO BEYOND"
	-- cuando ya terminaste la carrera). A la derecha, entre
	-- Opciones (arriba) y los botones del celular (abajo): no tapan el centro
	-- de la pista, las posiciones ni el velocímetro. Tamaño en proporción de
	-- la pantalla (Ancho × Alto < 15 %).
	Tarjetas = table.freeze({
		Ancho = 0.27,
		Alto = 0.13,
		Arriba = 0.27,
		Giro = -4,
		Duracion = 1.5,
		-- Entrada y salida (s).
		Entrada = 0.2,
		Salida = 0.15,
		-- La raya roja que la cruza de golpe, al entrar.
		Raya = 0.12,
		-- Una tarjeta que esperó más que esto se descarta; como mucho
		-- Maximo esperando.
		Vejez = 3,
		Maximo = 3,
	}),

	-- El "¡PIQUE!" chico sobre la mula de otro que mete el pique (en el
	-- mundo, lo dibuja PiqueCliente).
	MarcaCabeza = table.freeze({
		Ancho = 4.5,
		Alto = 1.6,
		Altura = 7,
		DistanciaMaxima = 260,
	}),

	-- Lo que se ve cuando alguien mete el pique (lo dibuja PiqueCliente).
	Pique = table.freeze({
		-- ── En tu pantalla, al activarse ──
		-- El cartel recortado, en el tercio de arriba (debajo de la banda
		-- de GO BEYOND, si justo hay uno).
		TextoCartel = "¡METIÓ EL PIQUE!",
		TextoPelero = "¡DEJÓ EL PELERO!",
		DuracionCartel = 1.2,
		AltoCartel = 72,
		AlturaCartel = 0.24,
		-- El envión de la cámara: se acerca esto (studs) y vuelve.
		Empujon = 2.5,
		DuracionEmpujon = 0.35,
		-- "¡DEJÓ EL PELERO!": pelos que salen volando del cartel.
		Pelos = 18,
		ColorPelo = Color3.fromRGB(120, 85, 55),
		-- ── En el mundo, mientras dura (lo ven todos) ──
		-- Chispas rojas de los cascos: un solo emisor por mula. Con efectos
		-- reducidos, muchas menos. Se apagan de a poco los últimos segundos.
		ColorChispa = Color3.fromRGB(255, 45, 30),
		ChispasPorSegundo = 60,
		ChispasReducidas = 8,
		ApagarUltimos = 2,
		-- La crin echada para atrás, como con viento (grados) y cuánto
		-- flamea (grados, veces por segundo).
		CrinAtras = 35,
		FlameoCrin = 6,
		RitmoFlameo = 9,
		-- El "¡PIQUE!" chico sobre la mula de otro (no sobre la tuya).
		DuracionMarca = 1.2,
	}),

	-- Efectos del súper turbo (solo en la pantalla de quien lo tiene).
	-- Sin destellos: el color cambia de tono despacio (una vuelta entera de
	-- colores cada PeriodoColor segundos) y nunca cambia el brillo.
	SuperTurbo = table.freeze({
		-- Segundos para recorrer todos los colores. Lento a propósito (4 o más:
		-- lo comprueba la prueba) para no molestar ni marear.
		PeriodoColor = 6,
		-- Cuánto tiñe la pantalla (0 = nada, 1 = color puro). Suave.
		Saturacion = 0.3,
		-- Segundos que tarda el tinte en aparecer y en irse.
		TiempoTransicion = 0.8,
		-- Colores más vivos y algo más de contraste mientras dura (se suman
		-- de a poco, con el mismo TiempoTransicion).
		SaturacionExtra = 0.6,
		ContrasteExtra = 0.15,
		-- Bordes arcoíris: cuatro franjas en los bordes de la pantalla (el
		-- centro queda libre para ver la pista). Cada franja tiene una parte de
		-- afuera más fuerte y una de adentro más suave. Medidas en fracción de
		-- la pantalla (0,05 = 5 %).
		GrosorBorde = 0.05,
		GrosorBordeSuave = 0.11,
		TransparenciaBorde = 0.45,
		TransparenciaBordeSuave = 0.8,
		-- Segundos que tarda el arcoíris en dar una vuelta por los bordes
		-- (4 o más, como PeriodoColor).
		PeriodoBorde = 4,
		-- Aviso en el centro mientras dura ("¡SÚPER TURBO!") y la cadena (2/3).
		TamanoTextoAviso = 40,
		AnchoAviso = 600,
		-- Altura en la pantalla (0 = arriba, 1 = abajo): debajo del aviso de poderes.
		AlturaAviso = 0.33,
		ColorAviso = Color3.fromRGB(255, 240, 150),
	}),

	-- La sala de espera en el corral (SalaEspera), con el estilo de recortes.
	-- Medidas en puntos de diseño: la pantalla se achica entera en el
	-- celular (EscalaInterfaz, hasta 0,6), así que un botón de 74 queda en
	-- unos 44 puntos reales, lo mínimo para el dedo.
	-- Nada tapa el centro: el título arriba, las pistas a la izquierda, los
	-- corredores y los botones grandes a la derecha.
	Sala = table.freeze({
		Margen = 16,
		-- Título según el momento ("¿QUIÉN SE APUNTA?", "ARRANCA EN 12"…).
		AltoTitulo = 60,
		-- Lo más ancho que puede ser el título (fracción de la pantalla).
		AnchoMaximoTitulo = 0.42,
		-- Columna de las pistas: tarjetas en 2 columnas.
		ArribaColumnas = 120,
		AnchoIzquierda = 380,
		AltoEncabezado = 74,
		AltoTarjeta = 100,
		EntreTarjetas = 10,
		-- Fotos de quienes votaron cada pista (las que entran; el resto, "+N").
		FotosPorTarjeta = 4,
		LadoFoto = 30,
		-- La que va ganando crece un poco.
		EscalaLider = 1.06,
		-- Modo CARRERA / COPA: más chico que las pistas.
		AltoModo = 74,
		-- Columna de la derecha: quién corre y los botones grandes. Empieza
		-- debajo del contador de monedas.
		ArribaDerecha = 150,
		AnchoDerecha = 340,
		AltoFilaCorredor = 36,
		MaximoCorredores = 8,
		AltoInvitar = 74,
		AltoBotonGrande = 92,
		-- El botón para ver la carrera de otros (y volver).
		AnchoVer = 260,
		AltoVer = 74,
		-- Tabla de la copa (en lugar de las pistas).
		AltoFilaCopa = 40,
		-- Atajos de teclado y de mando (los nombres de Enum.KeyCode).
		Teclas = table.freeze({
			Apuntarse = "F",
			NoVa = "G",
			Modo = "C",
			Ocultar = "H",
			Ver = "V",
		}),
		Mando = table.freeze({
			Apuntarse = "DPadUp",
			NoVa = "DPadDown",
			Pista = "DPadRight",
			Modo = "DPadLeft",
			Ocultar = "ButtonR3",
			Ver = "ButtonL3",
		}),
	}),

	-- Monedas (arriba a la derecha, debajo del botón de efectos) y tienda.
	Tienda = table.freeze({
		-- Distancia desde arriba del contador de monedas y del botón "Tienda".
		ArribaMonedas = 60,
		AnchoMonedas = 200,
		AltoMonedas = 30,
		TamanoTextoMonedas = 20,
		ColorMonedas = Color3.fromRGB(255, 215, 90),
		ColorAvisoNoGuarda = Color3.fromRGB(255, 140, 120),
		-- Panel de la tienda, en el centro.
		AnchoPanel = 460,
		AltoFila = 42,
		-- Filas de skins que se ven a la vez (las demás, desplazando).
		FilasVisibles = 7,
		TamanoTitulo = 30,
		TamanoTexto = 20,
		TamanoMuestra = 30,
		AnchoBotonFila = 140,
		ColorPanel = Color3.fromRGB(25, 28, 40),
		TransparenciaPanel = 0.1,
		ColorBordePanel = Color3.fromRGB(255, 215, 90),
		-- Altura del centro del panel (0 = arriba, 1 = abajo). Algo abajo del
		-- centro: en un celular, más arriba tapaba el aviso de la cuenta del lobby.
		AlturaPanel = 0.55,
		-- Espacio entre el borde del panel y lo de adentro.
		Relleno = 12,
		ColorFila = Color3.fromRGB(255, 255, 255),
		TransparenciaFila = 0.93,
		ColorBoton = Color3.fromRGB(60, 60, 60),
		ColorBotonComprar = Color3.fromRGB(60, 140, 70),
		ColorBotonPuesta = Color3.fromRGB(150, 120, 40),
		-- Segundos que se ve el mensaje de la tienda ("¡Compraste Menta!").
		DuracionMensaje = 3,
	}),

	-- Tutorial de la primera carrera: consejos cortos arriba al centro, debajo
	-- del aviso de la carrera, uno a la vez.
	Tutorial = table.freeze({
		-- Angosto para que en un celular no pise el panel de la izquierda ni el
		-- botón de efectos de la derecha; los textos entran en dos líneas.
		Arriba = 56,
		-- Mientras corres un duelo, el consejo baja hasta quedar debajo de la
		-- flecha y su barra (allá arriba se pisaban), con este espacio (px).
		MargenBajoFlecha = 12,
		Ancho = 460,
		Alto = 64,
		TamanoTexto = 22,
		ColorTexto = Color3.fromRGB(255, 255, 255),
		ColorFondo = Color3.fromRGB(20, 20, 20),
		TransparenciaFondo = 0.35,
		-- Segundos que se ve cada consejo.
		Duracion = 7,
		-- Segundos después del "¡YA!" en que aparece el consejo del galope (antes
		-- se deja manejar tranquilo).
		EsperaGalope = 4,
		-- Segundos después del "¡YA!" en que aparece el de reaparecer.
		EsperaReaparecer = 45,
	}),

	-- Pantalla final con el podio y la tabla de tiempos, en una tarjeta.
	-- Alto total: entra en un celular con la escala mínima (600 × 0,6 = 360).
	PantallaFinal = table.freeze({
		-- Fondo oscuro que cubre toda la pantalla, para que se lea bien.
		TransparenciaFondo = 0.45,
		ColorFondo = Color3.fromRGB(0, 0, 0),
		AnchoPanel = 600,
		-- Alto máximo: la tarjeta se ajusta a la cantidad de corredores.
		AltoPanel = 600,
		-- Botón "Revancha" debajo de la tabla (solo en carreras sueltas).
		AnchoBotonRevancha = 300,
		AltoBotonRevancha = 44,
		ColorBotonRevancha = Color3.fromRGB(40, 140, 70),
		ColorPanel = Color3.fromRGB(25, 28, 40),
		TransparenciaPanel = 0.1,
		ColorBorde = Color3.fromRGB(255, 215, 90),
		-- Espacio entre el borde de la tarjeta y lo de adentro.
		Relleno = 14,
		-- Título "Resultados" y, debajo, el nombre de la pista.
		TamanoTitulo = 44,
		AltoTitulo = 50,
		TamanoSubtitulo = 20,
		AltoSubtitulo = 26,
		ColorSubtitulo = Color3.fromRGB(200, 205, 220),
		-- Podio: tres columnas (2º, 1º, 3º) con distinta altura.
		AnchoColumna = 150,
		SeparacionColumnas = 12,
		AlturasPodio = table.freeze({ 130, 100, 76 }), -- 1º, 2º, 3º
		ColoresPodio = table.freeze({
			Color3.fromRGB(240, 200, 60), -- oro
			Color3.fromRGB(190, 190, 200), -- plata
			Color3.fromRGB(200, 130, 70), -- bronce
		}),
		AltoNombre = 30,
		TamanoTextoNombre = 22,
		TamanoTextoPodio = 26,
		-- Tabla con todos los tiempos, debajo del podio.
		SeparacionTabla = 14,
		AltoFila = 30,
		TamanoTextoTabla = 20,
		ColorFila = Color3.fromRGB(255, 255, 255),
		TransparenciaFila = 0.94,
		-- Tu fila se marca con el color del borde, bastante transparente.
		TransparenciaFilaMia = 0.6,
		ColorMonedas = Color3.fromRGB(255, 215, 90),
		-- Ancho de cada columna de la tabla (el nombre ocupa lo que sobra).
		Columnas = table.freeze({ Puesto = 50, Tiempo = 120, Monedas = 100, Margen = 8 }),
	}),
}

return table.freeze(ConfiguracionInterfaz)
