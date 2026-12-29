--!strict
-- ConfiguracionRed
-- Límites de mensajes que el servidor acepta de cada jugador (ver LimiteMensajes).
-- Rafaga = mensajes seguidos permitidos; PorSegundo = ritmo sostenido.

local ConfiguracionRed = {
	-- Para cualquier RemoteEvent que no esté en la lista de abajo.
	LimitePorDefecto = table.freeze({ Rafaga = 5, PorSegundo = 2 }),

	-- Límites propios, por nombre del RemoteEvent.
	LimitePorRemoto = table.freeze({
		-- Cada galope son dos mensajes (iniciar y confirmar) y hay al menos
		-- 1,5 s de espera entre galopes: 4 por segundo sobra.
		IniciarGalope = table.freeze({ Rafaga = 6, PorSegundo = 4 }),
		ConfirmarGalope = table.freeze({ Rafaga = 6, PorSegundo = 4 }),
		-- R tiene 5 s de espera en el servidor: 1 por segundo sobra.
		PedirReaparecer = table.freeze({ Rafaga = 3, PorSegundo = 1 }),
		-- Un poder por caja: 2 por segundo sobra.
		UsarPoder = table.freeze({ Rafaga = 3, PorSegundo = 2 }),
		-- Intercambiar el activo y la reserva (Q): un toque rápido doble no
		-- se pierde, pero nadie lo usa para inundar el servidor.
		CambiarPoder = table.freeze({ Rafaga = 4, PorSegundo = 3 }),
		-- Elegir mulita: cada elección rearma la mulita; 2 por segundo sobra.
		ElegirMulita = table.freeze({ Rafaga = 4, PorSegundo = 2 }),
		-- Tienda: nadie compra o equipa más de un par de veces por segundo.
		ComprarSkin = table.freeze({ Rafaga = 3, PorSegundo = 1 }),
		EquiparSkin = table.freeze({ Rafaga = 4, PorSegundo = 2 }),
		-- Duelo de flechas: una respuesta por flecha (8 en unos 5 s), con lugar
		-- para quien aprieta varias veces la misma.
		TeclaDuelo = table.freeze({ Rafaga = 8, PorSegundo = 10 }),
		-- Ayudas vistas: una por poder nuevo, muy de vez en cuando.
		MarcarAyuda = table.freeze({ Rafaga = 4, PorSegundo = 1 }),
		-- Opción "Manejo": se cambia tocando un botón, unas pocas veces.
		ElegirManejo = table.freeze({ Rafaga = 4, PorSegundo = 2 }),
		ElegirVelocimetro = table.freeze({ Rafaga = 4, PorSegundo = 2 }),
		-- Práctica: un pedido por paso (empezar, caja, duelo, triple, terminar).
		Practica = table.freeze({ Rafaga = 4, PorSegundo = 1 }),
	}),
}

return table.freeze(ConfiguracionRed)
