--!strict
-- ConstruirPeralte
-- Arma las curvas inclinadas (peraltes) del Óvalo del Pelero: el camino y los
-- dos muros de cada arco. Lo llama ConstruirPista, que en esos tramos no pone
-- camino plano, discos ni muros.
--
-- ¿Cómo se hace un camino que se inclina de a poco? Con triángulos. Se marca
-- una grilla de puntos sobre la curva (a lo largo y a lo ancho) con la altura
-- que da PeraltePista, y cada cuadradito de la grilla se tapa con dos
-- triángulos. Roblox no tiene triángulos, pero una cuña (WedgePart) es medio
-- bloque cortado en diagonal: dos cuñas pegadas forman cualquier triángulo.
-- Como los triángulos vecinos comparten sus lados exactos, no quedan escalones
-- (una mulita sin roce frenaría en seco contra uno de 0,1 studs).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local PeraltePista = require(ReplicatedStorage.Compartido.PeraltePista)

local ConstruirPeralte = {}

type Tema = typeof(Pista.Pistas[1])

-- Las medidas que piden las cuentas de PeraltePista, a partir del tema.
function ConstruirPeralte.medidas(tema: Tema): PeraltePista.Medidas?
	local p = tema.Peralte
	if p == nil then
		return nil
	end
	return {
		Ancho = Pista.Ancho,
		AlturaMaxima = p.AlturaMaxima,
		PendienteAbajo = p.PendienteAbajo,
		Transicion = p.Transicion,
	}
end

-- Altura del camino en una posición del mundo (sobre la altura del Origen de
-- la pista): 0 en las rectas, más en los peraltes.
function ConstruirPeralte.alturaEn(tema: Tema, posicion: Vector3): number
	local p = tema.Peralte
	local m = ConstruirPeralte.medidas(tema)
	if p == nil or m == nil then
		return 0
	end
	return PeraltePista.alturaEn(p.Curvas, m, posicion.X - tema.Origen.X, posicion.Z - tema.Origen.Z)
end

-- Un triángulo con grosor, hecho con dos cuñas. La cara de arriba pasa
-- justo por a, b y c; el grosor va hacia abajo.
-- (Es la receta conocida de "triángulos con WedgePart": se busca el lado más
-- largo, se baja la altura desde el vértice de enfrente y cada mitad es una
-- cuña con su ángulo recto en el pie de esa altura.)
local function triangulo(a: Vector3, b: Vector3, c: Vector3, grosor: number, molde: WedgePart, padre: Instance)
	-- Que "a" quede enfrente del lado más largo (bc).
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local derecha = ac:Cross(ab)
	if derecha.Magnitude < 1e-6 then
		return -- tres puntos en fila: no hay triángulo
	end
	derecha = derecha.Unit
	local arriba = bc:Cross(derecha).Unit
	local atras = bc.Unit
	local alto = math.abs(ab:Dot(arriba))
	-- La normal de la cara (hacia el cielo): el grosor va al revés.
	local normal = if derecha.Y >= 0 then derecha else -derecha
	local bajar = -normal * (grosor / 2)

	local c1 = molde:Clone()
	c1.Size = Vector3.new(grosor, alto, math.abs(ab:Dot(atras)))
	c1.CFrame = CFrame.fromMatrix((a + b) / 2 + bajar, derecha, arriba, atras)
	c1.Parent = padre
	local c2 = molde:Clone()
	c2.Size = Vector3.new(grosor, alto, math.abs(ac:Dot(atras)))
	c2.CFrame = CFrame.fromMatrix((a + c) / 2 + bajar, -derecha, arriba, -atras)
	c2.Parent = padre
end

-- Un muro recto de "a" a "b" (puntos al nivel del camino, en el centro del
-- muro), con la barrera invisible encima. Igual que los de ConstruirPista.
local function muro(nombre: string, a: Vector3, b: Vector3, tema: Tema, materialMuro: Enum.Material, padre: Instance)
	local largo = (b - a).Magnitude + Pista.Solape
	local altoTotal = Pista.AlturaMuro + Pista.Grosor
	local subida = (Pista.AlturaMuro - Pista.Grosor) / 2
	local medio = CFrame.lookAt((a + b) / 2, b)
	local pieza = Instance.new("Part")
	pieza.Name = nombre
	pieza.Size = Vector3.new(Pista.GrosorMuro, altoTotal, largo)
	pieza.CFrame = medio * CFrame.new(0, subida, 0)
	pieza.Color = tema.ColorMuro
	pieza.Material = materialMuro
	pieza.Anchored = true
	pieza.Parent = padre

	local altoBarrera = Pista.AlturaBarrera - Pista.AlturaMuro
	local barrera = Instance.new("Part")
	barrera.Name = "Barrera" .. nombre
	barrera.Size = Vector3.new(Pista.GrosorMuro, altoBarrera, largo)
	barrera.CFrame = medio * CFrame.new(0, (Pista.AlturaMuro + Pista.AlturaBarrera) / 2, 0)
	barrera.Transparency = 1
	barrera.Anchored = true
	barrera.CanTouch = false
	-- Como en las otras pistas: no la ven los rayos (no tapa la cámara).
	barrera.CanQuery = false
	barrera.Parent = padre
end

-- Arma todas las curvas con peralte del tema dentro de "carpeta".
function ConstruirPeralte.construir(tema: Tema, carpeta: Instance, materialCamino: Enum.Material, materialMuro: Enum.Material, fisica: PhysicalProperties)
	local p = tema.Peralte
	local m = ConstruirPeralte.medidas(tema)
	if p == nil or m == nil then
		return
	end
	local origen = tema.Origen

	-- Una cuña de molde: se clona para cada mitad de triángulo.
	local molde = Instance.new("WedgePart")
	molde.Name = "Peralte"
	molde.Color = tema.ColorCamino
	molde.Material = materialCamino
	molde.CustomPhysicalProperties = fisica
	molde.Anchored = true
	molde.TopSurface = Enum.SurfaceType.Smooth
	molde.BottomSurface = Enum.SurfaceType.Smooth

	for numero, curva in p.Curvas do
		local grupo = Instance.new("Model")
		grupo.Name = "Peralte" .. numero

		-- La grilla: fila k (a lo largo), columna j (de adentro hacia afuera).
		local grilla: { { Vector3 } } = {}
		for k = 0, p.PasosArco do
			local t = k / p.PasosArco
			local factor = PeraltePista.factor(t, m.Transicion)
			local fila = {}
			for j = 0, p.ColumnasPerfil do
				local u = j / p.ColumnasPerfil
				local d = -m.Ancho / 2 + u * m.Ancho
				local x, z = PeraltePista.punto(curva, t, d)
				fila[j + 1] = origen + Vector3.new(x, PeraltePista.altura(u, factor, m), z)
			end
			grilla[k + 1] = fila
		end
		for k = 1, p.PasosArco do
			for j = 1, p.ColumnasPerfil do
				local a, b = grilla[k][j], grilla[k][j + 1]
				local c, d = grilla[k + 1][j], grilla[k + 1][j + 1]
				triangulo(a, c, b, Pista.Grosor, molde, grupo)
				triangulo(c, d, b, Pista.Grosor, molde, grupo)
			end
		end

		-- Muros: adentro siempre a la altura de las rectas; afuera, sobre el
		-- borde que sube. Un pedazo recto por cada paso del arco.
		local distanciaMuro = m.Ancho / 2 + Pista.GrosorMuro / 2
		for k = 0, p.PasosArco - 1 do
			for _, lado in { -1, 1 } do
				local puntas: { Vector3 } = {}
				for _, t in { k / p.PasosArco, (k + 1) / p.PasosArco } do
					local x, z = PeraltePista.punto(curva, t, lado * distanciaMuro)
					local altura = if lado > 0 then PeraltePista.altura(1, PeraltePista.factor(t, m.Transicion), m) else 0
					table.insert(puntas, origen + Vector3.new(x, altura, z))
				end
				muro(if lado > 0 then "MuroAfuera" else "MuroAdentro", puntas[1], puntas[2], tema, materialMuro, grupo)
			end
		end

		grupo.Parent = carpeta
	end
	molde:Destroy()
end

return ConstruirPeralte

