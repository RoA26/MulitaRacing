--!strict
-- ConfiguracionEstadio
-- Los números del ambiente del Óvalo del Pelero que anima cada cliente
-- (EstadioCliente): el público que salta, las banderas, la pantalla gigante,
-- las puertas del atajo, el humo y los fuegos artificiales al ganar.
-- Las medidas de las tribunas y la pantalla están en ConfiguracionPista
-- (Estadio), porque las arma el servidor.

local ConfiguracionEstadio = {
	-- El público: cada persona salta (sube y baja) a su ritmo.
	Publico = table.freeze({
		-- Saltos por segundo (a cada persona le toca algo entre estos dos).
		RitmoMinimo = 1.2,
		RitmoMaximo = 2.2,
		-- Alto del salto (studs): en el lobby, durante la carrera y festejando
		-- (los segundos de Festejo después de que llega el primero).
		SaltoTranquilo = 0.3,
		SaltoCarrera = 0.8,
		SaltoFestejo = 1.8,
		Festejo = 12,
		-- Se anima solo si la cámara está a menos de esto del centro del
		-- óvalo, y como mucho tantas veces por segundo (son cientos de piezas:
		-- 30 alcanza para que se vea suave y cuesta la mitad que 60).
		DistanciaAnimar = 650,
		VecesPorSegundo = 30,
	}),

	-- Las banderas giran un poco alrededor de su palo, de un lado a otro.
	Banderas = table.freeze({
		Angulo = 18, -- grados
		Ritmo = 1.4, -- vaivenes por segundo
	}),

	-- La pantalla gigante: las posiciones de la carrera, en las dos caras.
	Pantalla = table.freeze({
		Titulo = "POSICIONES",
		TituloLobby = "ÓVALO DEL PELERO",
		SubtituloLobby = "Próxima carrera: salida lanzada",
		-- Cuántos renglones de corredores entran.
		Renglones = 8,
		PixelesPorStud = 12,
		ColorFondo = Color3.fromRGB(10, 12, 20),
		ColorTitulo = Color3.fromRGB(255, 210, 60),
		ColorTexto = Color3.fromRGB(235, 240, 255),
		-- Tu nombre, resaltado.
		ColorTuyo = Color3.fromRGB(110, 230, 120),
	}),

	-- Aviso en pantalla cuando empieza tu última vuelta en el Óvalo.
	TextoAtajo = "¡Atajo abierto en la curva 1!",
	SegundosAvisoAtajo = 3.5,
	ColorAvisoAtajo = Color3.fromRGB(110, 230, 120),

	-- Humo de colores a los dos lados de la meta, al llegar el primero.
	Humo = table.freeze({
		Segundos = 6,
		PorSegundo = 25,
		Colores = table.freeze({ Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 120, 120), Color3.fromRGB(130, 170, 255) }),
	}),

	-- Fuegos artificiales sobre la pantalla gigante, al llegar el primero.
	Fuegos = table.freeze({
		Cantidad = 14,
		Segundos = 8,
		-- Cuánto suben (studs) y cuánto tardan en subir.
		AlturaMinima = 45,
		AlturaMaxima = 75,
		TiempoSubida = 0.9,
		-- De dónde salen: hasta tantos studs del punto de los fuegos.
		Dispersion = 45,
		Chispas = 70,
		Colores = table.freeze({
			Color3.fromRGB(255, 80, 80),
			Color3.fromRGB(255, 210, 60),
			Color3.fromRGB(90, 200, 255),
			Color3.fromRGB(120, 255, 120),
			Color3.fromRGB(240, 120, 255),
		}),
	}),

	-- "¡YA!" de la salida lanzada.
	TextoBanderaVerde = "¡BANDERA VERDE!",
	ColorBanderaVerde = Color3.fromRGB(90, 230, 110),
}

return table.freeze(ConfiguracionEstadio)

