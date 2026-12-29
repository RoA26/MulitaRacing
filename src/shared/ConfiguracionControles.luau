--!strict
-- ConfiguracionControles
-- Los números de los controles: teclas de la cámara y de reaparecer, mando
-- (gamepad) y pantalla táctil (celular).

local ConfiguracionControles = {
	-- ── Teclas ──
	-- Por su nombre en Enum.KeyCode (texto, para que las pruebas fuera de
	-- Roblox puedan leer este módulo). Manejar, galope (Espacio) y poder (E)
	-- están en sus scripts.
	--   CambiarVista: tercera ↔ primera persona.
	--   MirarAtras: mientras se mantiene apretada.
	--   Reaparecer: volver al último punto de control. Era la R; pasó a
	--   Retroceso (Backspace) cuando la R quedó para mirar atrás. Está lejos
	--   de WASD y de las flechas: no se aprieta sin querer.
	--   CambiarPoder: intercambia el poder activo y el de reserva (al lado
	--   de la E, que usa el activo).
	Teclas = table.freeze({
		CambiarVista = "T",
		MirarAtras = "R",
		Reaparecer = "Backspace",
		CambiarPoder = "Q",
	}),

	-- ── Mando ──
	Mando = table.freeze({
		-- La palanca izquierda casi nunca vuelve exactamente al centro: por debajo
		-- de esta inclinación (0 a 1) se toma como "suelta". Si no, la mulita
		-- giraría sola un poquito.
		ZonaMuerta = 0.2,
		-- Gatillos: cuánto hay que apretar (0 a 1) para que cuenten.
		UmbralGatillo = 0.3,
		-- Intercambiar los poderes: B (en el menú, B es volver; el menú la
		-- toma con más prioridad mientras está abierto y ahí no se corre).
		CambiarPoder = "ButtonB",
	}),

	-- ── Ayuda suave durante un duelo de flechas ──
	-- (ver ManejoMulita): si no tocas la dirección, la mulita gira hacia la
	-- línea central. A qué distancia adelante mira (studs), cuánto gira por
	-- cada radián de diferencia y el tope del giro (1 = el giro entero de un
	-- jugador: con menos, la ayuda nunca dobla mejor que manejar bien).
	AyudaDuelo = table.freeze({
		DistanciaAdelante = 20,
		GananciaGiro = 1.2,
		GiroMaximo = 0.5,
	}),

	-- ── Pantalla táctil ──
	Tactil = table.freeze({
		-- En el celular la mulita acelera sola mientras no frenes: con dos dedos
		-- no se puede girar, mantener el acelerador y tocar el galope a la vez.
		-- No es una ventaja: el teclado también puede dejar W apretada siempre.
		AceleraSola = true,
		-- Tamaño de los botones grandes (girar, galope) y chicos (frenar, poder,
		-- reaparecer), en puntos de pantalla (antes de la escala del celular).
		TamanoGrande = 130,
		TamanoChico = 96,
		-- Distancia a los bordes de la pantalla y entre botones.
		Margen = 24,
		Separacion = 16,
		TamanoTexto = 30,
		TamanoTextoChico = 20,
		ColorBoton = Color3.fromRGB(20, 20, 20),
		TransparenciaBoton = 0.45,
		-- Mientras se mantiene apretado, el botón se aclara para que se note.
		ColorApretado = Color3.fromRGB(90, 90, 90),
		ColorGalope = Color3.fromRGB(40, 110, 60),
	}),
}

return table.freeze(ConfiguracionControles)
