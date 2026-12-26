--!strict
-- ConstruirPista
-- Arma la pista de prueba con bloques, a partir de los datos de ConfiguracionPista:
-- camino, muros, línea de salida, checkpoints y lobby.
-- ¿Por qué por código y no a mano en Studio? Porque así la pista vive en Git
-- como texto, y cambiar su forma es cambiar unos números.
-- Además devuelve los lugares importantes (checkpoints, parrilla, lobby) para
-- que la carrera los use.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Pista = require(ReplicatedStorage.Compartido.ConfiguracionPista)

local ConstruirPista = {}

-- "export type" deja que otros scripts usen este tipo (ConstruirPista.DatosPista).
export type DatosPista = {
	-- Cada checkpoint: posición sobre el camino, mirando en el sentido de carrera.
	-- El primero es la línea de meta.
	checkpoints: { CFrame },
	-- Lugares de la parrilla de salida y del lobby, ya listos para aparecer.
	parrilla: { CFrame },
	lobby: { CFrame },
	-- Por debajo de esta altura, una mulita se cayó.
	alturaCaida: number,
	-- La línea central del camino, punto por punto, en orden de carrera (el
	-- último se une con el primero). La IA la sigue.
	centro: { Vector3 },
	-- Dónde va cada caja de poderes (centro de la caja).
	cajas: { Vector3 },
}

-- ── Ayudas de geometría ─────────────────────────────────────────────────────

-- Posición en el mundo del punto número i. Acepta números fuera de rango y los
-- "da la vuelta": el punto 0 es el último y el punto n+1 es el primero. Así el
-- circuito queda cerrado sin casos especiales.
local function punto(i: number): Vector3
	local cantidad = #Pista.Puntos
	local indice = ((i - 1) % cantidad) + 1
	return Pista.Origen + Pista.Puntos[indice]
end

-- La misma dirección pero sin subir ni bajar, y con largo 1.
local function aplanar(direccion: Vector3): Vector3
	return Vector3.new(direccion.X, 0, direccion.Z).Unit
end

-- Flecha hacia la derecha de quien mira en "direccion" (en el plano).
local function derechaDe(direccion: Vector3): Vector3
	return Vector3.new(-direccion.Z, 0, direccion.X)
end

-- Posición sobre el camino en un lugar (segmento + fracción), mirando hacia
-- adelante en el plano.
local function cframeEnPista(segmento: number, fraccion: number): CFrame
	local a = punto(segmento)
	local b = punto(segmento + 1)
	local posicion = a:Lerp(b, fraccion)
	return CFrame.lookAt(posicion, posicion + aplanar(b - a))
end

-- Crea un bloque anclado. Casi todas las piezas de la pista son así.
local function crearBloque(nombre: string, tamano: Vector3, ubicacion: CFrame, color: Color3, padre: Instance): Part
	local bloque = Instance.new("Part")
	bloque.Name = nombre
	bloque.Size = tamano
	bloque.CFrame = ubicacion
	bloque.Color = color
	bloque.Material = Enum.Material.SmoothPlastic
	-- Anclado: la pista no se cae ni se mueve si la chocan.
	bloque.Anchored = true
	bloque.Parent = padre
	return bloque
end

-- Medidas de un muro: va desde debajo del camino hasta AlturaMuro por encima.
-- Devuelve su alto total y cuánto subir su centro desde el nivel del camino.
-- (La usan los muros de la pista y los del lobby.)
local function medidasMuro(): (number, number)
	local altoTotal = Pista.AlturaMuro + Pista.Grosor
	local subida = (Pista.AlturaMuro - Pista.Grosor) / 2
	return altoTotal, subida
end

-- Pieza que se ve pero no se choca ni se detecta (línea, checkpoints).
local function hacerFantasma(bloque: BasePart)
	bloque.CanCollide = false
	bloque.CanTouch = false
	bloque.CanQuery = false
end

-- ── Partes de la pista ──────────────────────────────────────────────────────

local function construirCamino(carpeta: Folder)
	for i = 1, #Pista.Puntos do
		local a = punto(i)
		local b = punto(i + 1)
		local largo = (b - a).Magnitude + Pista.Solape
		-- lookAt inclina el tramo si a y b están a distinta altura: así salen
		-- solas la rampa y la bajada. Lo bajamos medio grosor para que la cara
		-- de arriba pase justo por los puntos.
		local ubicacion = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -Pista.Grosor / 2, 0)
		crearBloque("Tramo" .. i, Vector3.new(Pista.Ancho, Pista.Grosor, largo), ubicacion, Pista.ColorCamino, carpeta)

		-- En una curva plana, un disco tapa el hueco que dejan los dos tramos.
		-- En los cambios de pendiente no lo ponemos: sobresaldría como un escalón.
		local anterior = punto(i - 1)
		if anterior.Y == a.Y and b.Y == a.Y then
			local diametro = Pista.Ancho * Pista.FactorDiscoCurva
			-- Un cilindro de Roblox está "acostado" sobre el eje X: lo giramos 90°
			-- para que quede como un disco plano.
			local ubicacionDisco = CFrame.new(a - Vector3.new(0, Pista.Grosor / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			local disco = crearBloque("Curva" .. i, Vector3.new(Pista.Grosor, diametro, diametro), ubicacionDisco, Pista.ColorCamino, carpeta)
			disco.Shape = Enum.PartType.Cylinder
		end
	end
end

-- Punto del borde (izquierdo o derecho) a la altura del punto i.
-- En una curva, el borde se corre en diagonal ("inglete") para que los muros de
-- los dos tramos se junten justo en la esquina, sin hueco y sin cruzarse.
local function puntoDelBorde(i: number, lado: number, distancia: number): Vector3
	local entrada = aplanar(punto(i) - punto(i - 1))
	local salida = aplanar(punto(i + 1) - punto(i))
	local normalEntrada = derechaDe(entrada)
	local normalSalida = derechaDe(salida)
	local diagonal = (normalEntrada + normalSalida).Unit
	-- Cuanto más cerrada la curva, más hay que alargar la diagonal.
	local alargue = 1 / diagonal:Dot(normalSalida)
	return punto(i) + diagonal * (lado * distancia * alargue)
end

local function construirMuros(carpeta: Folder)
	local distancia = Pista.Ancho / 2 + Pista.GrosorMuro / 2
	for i = 1, #Pista.Puntos do
		for _, lado in { -1, 1 } do
			local a = puntoDelBorde(i, lado, distancia)
			local b = puntoDelBorde(i + 1, lado, distancia)
			local altoTotal, subida = medidasMuro()
			local ubicacion = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, subida, 0)
			local tamano = Vector3.new(Pista.GrosorMuro, altoTotal, (b - a).Magnitude)
			crearBloque("Muro" .. i, tamano, ubicacion, Pista.ColorMuro, carpeta)
		end
	end
end

local function construirCheckpoints(carpeta: Folder): { CFrame }
	local lista: { CFrame } = {}
	for indice, lugar in Pista.Checkpoints do
		local ubicacion = cframeEnPista(lugar.Segmento, lugar.Fraccion)
		table.insert(lista, ubicacion)

		if Pista.MostrarCheckpoints then
			local tamano = Vector3.new(Pista.Ancho + 2 * Pista.MargenCheckpoint, Pista.AlturaCheckpoint, 1)
			local pared = crearBloque(
				"Checkpoint" .. indice,
				tamano,
				ubicacion * CFrame.new(0, Pista.AlturaCheckpoint / 2, 0),
				Pista.ColorCheckpoint,
				carpeta
			)
			pared.Transparency = Pista.TransparenciaCheckpoint
			hacerFantasma(pared)
		end
	end

	-- Franja blanca en la línea de salida (el primer checkpoint).
	local linea = crearBloque(
		"LineaSalida",
		Vector3.new(Pista.Ancho, Pista.AltoLinea, Pista.GrosorLinea),
		-- Subida media altura: así queda apoyada justo sobre el camino.
		lista[1] * CFrame.new(0, Pista.AltoLinea / 2, 0),
		Pista.ColorLinea,
		carpeta
	)
	hacerFantasma(linea)

	return lista
end

-- Lugares de la parrilla: dos columnas detrás de la línea de salida.
local function calcularParrilla(linea: CFrame): { CFrame }
	local Parrilla = Pista.Parrilla
	local lugares: { CFrame } = {}
	for i = 1, Parrilla.Lugares do
		local fila = math.ceil(i / 2) - 1 -- 0, 0, 1, 1, 2, 2…
		local lado = if i % 2 == 1 then -1 else 1 -- izquierda, derecha, izquierda…
		-- En el espacio de la línea, +Z es "detrás".
		local desplazamiento = Vector3.new(
			lado * Parrilla.SeparacionLateral,
			Parrilla.AlturaAparicion,
			Parrilla.DistanciaPrimeraFila + fila * Parrilla.SeparacionFilas
		)
		table.insert(lugares, linea * CFrame.new(desplazamiento))
	end
	return lugares
end

local function construirLobby(carpeta: Folder): { CFrame }
	local Lobby = Pista.Lobby
	local centro = Pista.Origen + Lobby.Centro

	crearBloque(
		"PisoLobby",
		Vector3.new(Lobby.Ancho, Pista.Grosor, Lobby.Largo),
		CFrame.new(centro - Vector3.new(0, Pista.Grosor / 2, 0)),
		Pista.ColorLobby,
		carpeta
	)

	-- Cuatro muros alrededor: {desplazamiento del centro, tamaño}.
	local altoTotal, subida = medidasMuro()
	local muros = {
		{ Vector3.new(0, subida, -Lobby.Largo / 2), Vector3.new(Lobby.Ancho, altoTotal, Pista.GrosorMuro) },
		{ Vector3.new(0, subida, Lobby.Largo / 2), Vector3.new(Lobby.Ancho, altoTotal, Pista.GrosorMuro) },
		{ Vector3.new(-Lobby.Ancho / 2, subida, 0), Vector3.new(Pista.GrosorMuro, altoTotal, Lobby.Largo) },
		{ Vector3.new(Lobby.Ancho / 2, subida, 0), Vector3.new(Pista.GrosorMuro, altoTotal, Lobby.Largo) },
	}
	for _, muro in muros do
		crearBloque("MuroLobby", muro[2], CFrame.new(centro + muro[1]), Pista.ColorMuro, carpeta)
	end

	-- Lugares en filas, centrados en la plataforma, mirando hacia -Z.
	local lugares: { CFrame } = {}
	local filas = math.ceil(Lobby.Lugares / Lobby.Columnas)
	for i = 1, Lobby.Lugares do
		local columna = (i - 1) % Lobby.Columnas
		local fila = math.floor((i - 1) / Lobby.Columnas)
		local x = (columna - (Lobby.Columnas - 1) / 2) * Lobby.Separacion
		local z = (fila - (filas - 1) / 2) * Lobby.Separacion
		table.insert(lugares, CFrame.new(centro + Vector3.new(x, Lobby.AlturaAparicion, z)))
	end
	return lugares
end

-- Construye todo y devuelve los datos de la pista. Se llama una sola vez.
function ConstruirPista.construir(): DatosPista
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Pista"

	construirCamino(carpeta)
	construirMuros(carpeta)
	local checkpoints = construirCheckpoints(carpeta)
	local lobby = construirLobby(carpeta)

	-- La ponemos en el mundo al final, de una sola vez: así los jugadores no ven
	-- la pista armándose pieza por pieza.
	carpeta.Parent = Workspace

	local centro: { Vector3 } = {}
	for i = 1, #Pista.Puntos do
		table.insert(centro, punto(i))
	end

	-- Cajas de poderes: en cada fila, varias cajas a lo ancho del camino.
	-- "derecha" es la dirección perpendicular al tramo, sobre el suelo.
	local Cajas = ConfiguracionPoderes.Cajas
	local cajas: { Vector3 } = {}
	for _, fila in Cajas.Filas do
		local desde, hasta = punto(fila.Tramo), punto(fila.Tramo + 1)
		local adelante = aplanar(hasta - desde)
		local derecha = Vector3.new(-adelante.Z, 0, adelante.X)
		local base = desde:Lerp(hasta, fila.Fraccion)
		for _, lateral in Cajas.Laterales do
			table.insert(cajas, base + derecha * lateral + Vector3.new(0, Cajas.Altura, 0))
		end
	end

	return {
		checkpoints = checkpoints,
		parrilla = calcularParrilla(checkpoints[1]),
		lobby = lobby,
		alturaCaida = Pista.Origen.Y - Pista.AlturaCaida,
		centro = centro,
		cajas = cajas,
	}
end

return ConstruirPista
