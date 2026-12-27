--!strict
-- VientosPista
-- Los vientos que empujan hacia arriba (por ahora, solo en el Cielo: ver
-- Vientos en ConfiguracionPista). Cada viento es una caja invisible sobre un
-- pedazo de un tramo, del ancho del camino.
--   - empujar(mulita, dt): si la mulita está dentro de un viento, sube su
--     velocidad vertical de a poco (hasta VelocidadSubida). Lo llama el manejo
--     (ManejoArcade) en cada cuadro, así vale igual para jugadores e IA.
--   - dentro(posicion, margenArriba): ¿esa posición está en un viento (o hasta
--     margenArriba studs por encima)? Lo usa el servidor para no confundir un
--     salto largo con alguien flotando por trampa. El margen hace falta porque
--     las mulitas flotan justo en el techo del viento: entran y salen de la
--     caja todo el tiempo.
-- Además lleva suave hacia el centro del camino (quien sale de la rampa un
-- poco torcido no se va de costado en un vuelo tan largo) y empuja hacia
-- adelante a quien va lento, hasta una velocidad menor que la máxima normal.
-- Así el viento no puede causar un castigo de velocidad.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)

local VientosPista = {}

export type Zona = {
	-- Centro de la caja, mirando a lo largo del tramo.
	ubicacion: CFrame,
	-- La mitad del tamaño de la caja en cada eje.
	mitad: Vector3,
	empuje: number,
	velocidadSubida: number,
}

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")

-- Las zonas de cada pista, calculadas una sola vez.
local cache: { [string]: { Zona } } = {}

local function aplanar(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Las zonas de viento de una pista (lista vacía si no tiene).
function VientosPista.dePista(nombre: string): { Zona }
	local listas = cache[nombre]
	if listas ~= nil then
		return listas
	end
	local zonas: { Zona } = {}
	for _, tema in ConfiguracionPista.Pistas do
		if tema.Nombre ~= nombre then
			continue
		end
		local vientos = tema.Vientos
		if vientos == nil then
			continue
		end
		local puntos = tema.Puntos
		local n = #puntos
		for _, viento in vientos do
			local a = tema.Origen + puntos[((viento.Tramo - 1) % n) + 1]
			local b = tema.Origen + puntos[(viento.Tramo % n) + 1]
			local desde = a:Lerp(b, viento.Desde)
			local hasta = a:Lerp(b, viento.Hasta)
			local largo = aplanar(hasta - desde).Magnitude
			-- La caja va de "Abajo" studs debajo del camino a "Alto" encima.
			local alto = viento.Abajo + viento.Alto
			local centro = (desde + hasta) / 2 + Vector3.new(0, (viento.Alto - viento.Abajo) / 2, 0)
			table.insert(zonas, {
				ubicacion = CFrame.lookAt(centro, centro + aplanar(b - a)),
				-- Un poco más ancho que el camino: perdona al que salta algo torcido.
				mitad = Vector3.new(ConfiguracionPista.Ancho / 2 + ConfiguracionPista.MargenLadoViento, alto / 2, largo / 2),
				empuje = viento.Empuje,
				velocidadSubida = viento.VelocidadSubida,
			})
		end
	end
	cache[nombre] = zonas
	return zonas
end

-- Las zonas de la pista donde se corre ahora.
function VientosPista.actuales(): { Zona }
	local nombre = EstadoPartida:GetAttribute("Pista")
	if typeof(nombre) ~= "string" then
		return {}
	end
	return VientosPista.dePista(nombre)
end

local function zonaEn(posicion: Vector3, margenArriba: number?): Zona?
	local arriba = margenArriba or 0
	for _, zona in VientosPista.actuales() do
		local enLaCaja = zona.ubicacion:PointToObjectSpace(posicion)
		local dentroAlto = enLaCaja.Y >= -zona.mitad.Y and enLaCaja.Y <= zona.mitad.Y + arriba
		if math.abs(enLaCaja.X) <= zona.mitad.X and dentroAlto and math.abs(enLaCaja.Z) <= zona.mitad.Z then
			return zona
		end
	end
	return nil
end

function VientosPista.dentro(posicion: Vector3, margenArriba: number?): boolean
	return zonaEn(posicion, margenArriba) ~= nil
end

-- Empuja hacia arriba (y hacia el centro) si está en un viento. Devuelve
-- true si estaba en un viento.
function VientosPista.empujar(mulita: BasePart, dt: number): boolean
	local zona = zonaEn(mulita.Position)
	if zona == nil then
		return false
	end
	local v = mulita.AssemblyLinearVelocity
	local nuevaY = v.Y
	if v.Y < zona.velocidadSubida then
		nuevaY = math.min(v.Y + zona.empuje * dt, zona.velocidadSubida)
	end

	-- Centrado: en el espacio de la caja, X es el costado y Z el largo.
	local Centrado = ConfiguracionPista.CentradoViento
	local desvio = zona.ubicacion:PointToObjectSpace(mulita.Position).X
	local velocidadEnCaja = zona.ubicacion:VectorToObjectSpace(Vector3.new(v.X, 0, v.Z))
	local lateralDeseado = -desvio * Centrado.Fuerza
	local mezcla = math.min(Centrado.Rapidez * dt, 1)
	local lateral = velocidadEnCaja.X + (lateralDeseado - velocidadEnCaja.X) * mezcla

	-- Impulso: en el espacio de la caja, adelante es -Z.
	local Impulso = ConfiguracionPista.ImpulsoViento
	local adelante = -velocidadEnCaja.Z
	if adelante < Impulso.VelocidadMinima then
		adelante = math.min(adelante + Impulso.Aceleracion * dt, Impulso.VelocidadMinima)
	end

	local horizontal = zona.ubicacion:VectorToWorldSpace(Vector3.new(lateral, 0, -adelante))
	horizontal = Vector3.new(horizontal.X, 0, horizontal.Z)
	-- Nunca más rápido que antes (o que la velocidad mínima del impulso): si
	-- el centrado sumó, se recorta.
	local tope = math.max(Vector3.new(v.X, 0, v.Z).Magnitude, Impulso.VelocidadMinima)
	if horizontal.Magnitude > tope then
		horizontal = horizontal.Unit * tope
	end

	mulita.AssemblyLinearVelocity = Vector3.new(horizontal.X, nuevaY, horizontal.Z)
	return true
end

return VientosPista
