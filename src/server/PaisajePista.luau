--!strict
-- PaisajePista
-- El paisaje de abajo de cada pista: un suelo lejos debajo del camino y piezas
-- grandes alrededor (árboles en la Pradera, mesetas de roca en el Cañón, hielos
-- y pinos nevados en el Glaciar, islas flotantes y nubes en el Cielo). Es solo para que cada pista tenga su ambiente:
-- nada choca, nada lo ven los rayos y nada cambia el manejo.
-- ¿Por qué un suelo tan abajo? Las pistas flotan a 100 studs para que caerse sea
-- caer de verdad. El suelo queda por debajo de la altura de caída: una mulita que
-- se cae reaparece antes de llegar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pista = require(ReplicatedStorage.Compartido.ConfiguracionPista)

local PaisajePista = {}

type Tema = typeof(Pista.Pistas[1])

local Medidas = Pista.Paisaje

-- Material por nombre ("Sand" → Enum.Material.Sand); si no existe, liso.
local function material(nombre: string): Enum.Material
	local ok, valor = pcall(function()
		return (Enum.Material :: any)[nombre]
	end)
	if ok and typeof(valor) == "EnumItem" then
		return valor :: Enum.Material
	end
	return Enum.Material.SmoothPlastic
end

-- Una pieza de adorno anclada: no choca, no la tocan ni la ven los rayos.
local function adorno(
	nombre: string,
	tamano: Vector3,
	ubicacion: CFrame,
	color: Color3,
	mat: Enum.Material,
	padre: Instance,
	forma: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Shape = forma or Enum.PartType.Block
	p.Size = tamano
	p.CFrame = ubicacion
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = padre
	return p
end

-- Distancia en el plano (sin altura) del punto p al segmento a-b.
local function distanciaASegmento(p: Vector3, a: Vector3, b: Vector3): number
	local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local largo2 = ab:Dot(ab)
	local t = if largo2 > 0 then math.clamp(ap:Dot(ab) / largo2, 0, 1) else 0
	return (ap - ab * t).Magnitude
end

-- ¿Está lejos del camino y del lobby? (Las piezas grandes no pueden quedar
-- debajo del camino: se verían atravesándolo.)
local function lugarLibre(p: Vector3, centro: { Vector3 }, margen: number): boolean
	for i = 1, #centro do
		local a, b = centro[i], centro[(i % #centro) + 1]
		if distanciaASegmento(p, a, b) < Pista.Ancho / 2 + margen then
			return false
		end
	end
	local Lobby = Pista.Lobby
	local lobby = Pista.Origen + Lobby.Centro
	if math.abs(p.X - lobby.X) < Lobby.Ancho / 2 + margen and math.abs(p.Z - lobby.Z) < Lobby.Largo / 2 + margen then
		return false
	end
	return true
end

-- ── Las piezas de cada tipo ─────────────────────────────────────────────────
-- "base" es el punto del suelo donde va la pieza; "tam" escala la pieza.

-- Árbol: tronco y copa de tres bolas.
local function arbol(base: Vector3, tam: number, color: Color3, mat: Enum.Material, azar: Random, padre: Instance)
	local alto = 30 * tam
	adorno("Tronco", Vector3.new(alto, 4.5 * tam, 4.5 * tam), CFrame.new(base + Vector3.new(0, alto / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(105, 75, 50), Enum.Material.Wood, padre, Enum.PartType.Cylinder)
	local copa = base + Vector3.new(0, alto, 0)
	local d = 16 * tam
	adorno("Copa", Vector3.new(d, d, d), CFrame.new(copa), color, mat, padre, Enum.PartType.Ball)
	for _ = 1, 2 do
		local corrida = Vector3.new(azar:NextNumber(-0.4, 0.4) * d, azar:NextNumber(-0.3, 0.1) * d, azar:NextNumber(-0.4, 0.4) * d)
		local d2 = d * azar:NextNumber(0.6, 0.8)
		adorno("Copa", Vector3.new(d2, d2, d2), CFrame.new(copa + corrida), color, mat, padre, Enum.PartType.Ball)
	end
end

-- Colina: una bola enorme hundida en el suelo.
local function colina(base: Vector3, tam: number, color: Color3, mat: Enum.Material, padre: Instance)
	local d = 90 * tam
	adorno("Colina", Vector3.new(d, d, d), CFrame.new(base - Vector3.new(0, d * 0.3, 0)), color, mat, padre, Enum.PartType.Ball)
end

-- Meseta de roca: dos o tres bloques apilados, cada uno más angosto, con
-- franjas de colores (como las capas de roca de un cañón).
local function meseta(base: Vector3, tam: number, colores: { Color3 }, mat: Enum.Material, azar: Random, padre: Instance)
	local ancho = 30 * tam
	local y = 0
	local giro = CFrame.Angles(0, azar:NextNumber(0, math.pi), 0)
	for capa = 1, azar:NextInteger(2, 3) do
		local alto = azar:NextNumber(15, 30) * tam
		local color = colores[((capa - 1) % #colores) + 1]
		adorno("Meseta", Vector3.new(ancho, alto, ancho * azar:NextNumber(0.7, 1.2)),
			CFrame.new(base + Vector3.new(0, y + alto / 2, 0)) * giro, color, mat, padre)
		y += alto
		ancho *= azar:NextNumber(0.6, 0.85)
	end
end

-- Cactus: tronco y dos brazos.
local function cactus(base: Vector3, tam: number, padre: Instance)
	local verde = Color3.fromRGB(70, 125, 60)
	local alto = 14 * tam
	local grosor = 2.4 * tam
	adorno("Cactus", Vector3.new(grosor, alto, grosor), CFrame.new(base + Vector3.new(0, alto / 2, 0)), verde, Enum.Material.Grass, padre)
	for _, lado in { -1, 1 } do
		local codo = base + Vector3.new(lado * grosor * 1.4, alto * (if lado == 1 then 0.5 else 0.65), 0)
		adorno("Cactus", Vector3.new(grosor * 1.8, grosor * 0.8, grosor * 0.8), CFrame.new(codo - Vector3.new(lado * grosor * 0.5, 0, 0)), verde, Enum.Material.Grass, padre)
		adorno("Cactus", Vector3.new(grosor * 0.8, alto * 0.35, grosor * 0.8), CFrame.new(codo + Vector3.new(lado * grosor * 0.3, alto * 0.17, 0)), verde, Enum.Material.Grass, padre)
	end
end

-- Hielo: un pico alto y torcido, con dos más chicos al lado.
local function hielo(base: Vector3, tam: number, colores: { Color3 }, mat: Enum.Material, azar: Random, padre: Instance)
	for k = 1, 3 do
		local escala = if k == 1 then 1 else azar:NextNumber(0.4, 0.6)
		local alto = 40 * tam * escala
		local corrida = if k == 1 then Vector3.zero else Vector3.new(azar:NextNumber(-12, 12), 0, azar:NextNumber(-12, 12)) * tam
		local giro = CFrame.Angles(math.rad(azar:NextNumber(-12, 12)), azar:NextNumber(0, 2 * math.pi), math.rad(azar:NextNumber(-12, 12)))
		local pico = Instance.new("WedgePart")
		pico.Name = "Hielo"
		pico.Size = Vector3.new(12 * tam * escala, alto, 10 * tam * escala)
		pico.CFrame = CFrame.new(base + corrida + Vector3.new(0, alto / 2 - 2, 0)) * giro
		pico.Color = colores[azar:NextInteger(1, #colores)]
		pico.Material = mat
		pico.Anchored = true
		pico.CanCollide = false
		pico.CanTouch = false
		pico.CanQuery = false
		pico.Parent = padre
	end
end

-- Pino nevado: tronco y tres pisos de "copa" cada vez más angostos.
local function pino(base: Vector3, tam: number, padre: Instance)
	local alto = 10 * tam
	adorno("Tronco", Vector3.new(2 * tam, alto, 2 * tam), CFrame.new(base + Vector3.new(0, alto / 2, 0)), Color3.fromRGB(90, 65, 45), Enum.Material.Wood, padre)
	local verde = Color3.fromRGB(45, 95, 70)
	local nieve = Color3.fromRGB(245, 250, 255)
	local y = alto * 0.6
	local ancho = 14 * tam
	for _ = 1, 3 do
		local piso = 7 * tam
		-- Disco verde y encima un disco más chico de nieve.
		adorno("Copa", Vector3.new(piso, ancho, ancho), CFrame.new(base + Vector3.new(0, y + piso / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			verde, Enum.Material.Grass, padre, Enum.PartType.Cylinder)
		adorno("Nieve", Vector3.new(1.2 * tam, ancho * 0.8, ancho * 0.8), CFrame.new(base + Vector3.new(0, y + piso + 0.6 * tam, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			nieve, Enum.Material.Snow, padre, Enum.PartType.Cylinder)
		y += piso
		ancho *= 0.68
	end
end

-- Isla flotante: un disco de pasto con un cono de roca colgando abajo (una
-- bola aplastada) y, a veces, un arbolito encima. Flota cerca de la altura del
-- camino, para que se vea mientras se corre y se salta.
local function isla(base: Vector3, tam: number, color: Color3, mat: Enum.Material, azar: Random, padre: Instance)
	local ancho = 34 * tam
	adorno("Isla", Vector3.new(4, ancho, ancho), CFrame.new(base) * CFrame.Angles(0, 0, math.pi / 2),
		color, mat, padre, Enum.PartType.Cylinder)
	adorno("Roca", Vector3.new(ancho * 0.85, ancho * 0.9, ancho * 0.85), CFrame.new(base - Vector3.new(0, ancho * 0.3, 0)),
		Color3.fromRGB(125, 105, 90), Enum.Material.Rock, padre, Enum.PartType.Ball)
	if azar:NextNumber() < 0.5 then
		arbol(base + Vector3.new(0, 2, 0), tam * 0.45, color, mat, azar, padre)
	end
end

-- Nube: tres bolas blancas juntas, flotando.
local function nube(base: Vector3, tam: number, azar: Random, padre: Instance)
	local blanco = Color3.fromRGB(255, 255, 255)
	for k = 1, 3 do
		local d = 30 * tam * (if k == 1 then 1 else azar:NextNumber(0.55, 0.75))
		local corrida = if k == 1 then Vector3.zero else Vector3.new((k - 2.5) * 2 * d * 0.6, -d * 0.15, azar:NextNumber(-0.3, 0.3) * d)
		local bola = adorno("Nube", Vector3.new(d * 1.4, d, d), CFrame.new(base + corrida), blanco, Enum.Material.SmoothPlastic, padre, Enum.PartType.Ball)
		bola.CastShadow = false
	end
end

-- Arma el paisaje de una pista. "centro" es la línea central del camino (en el
-- mundo), para no poner nada debajo.
function PaisajePista.construir(tema: Tema, centro: { Vector3 }, padre: Instance)
	local Paisaje = tema.Paisaje
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Paisaje"

	local nivel = tema.Origen.Y + Medidas.AlturaSuelo
	local suelo = adorno(
		"Suelo",
		Vector3.new(Medidas.AnchoSuelo, 4, Medidas.LargoSuelo),
		CFrame.new(tema.Origen.X, nivel - 2, tema.Origen.Z),
		Paisaje.ColorSuelo,
		material(Paisaje.MaterialSuelo),
		carpeta
	)
	suelo.CastShadow = false

	-- Azar con semilla fija: el paisaje sale igual en cada servidor.
	local azar = Random.new(tema.Semilla * 1000)
	local mat = material(Paisaje.Material)
	for _ = 1, Paisaje.Cantidad do
		local base = Vector3.new(
			tema.Origen.X + azar:NextNumber(-Medidas.RadioPiezas, Medidas.RadioPiezas),
			nivel,
			tema.Origen.Z + azar:NextNumber(-Medidas.RadioPiezas, Medidas.RadioPiezas)
		)
		local tam = azar:NextNumber(0.8, 1.6)
		local color = Paisaje.Colores[azar:NextInteger(1, #Paisaje.Colores)]
		local cual = azar:NextNumber()
		if not lugarLibre(base, centro, Medidas.DistanciaCamino) then
			continue
		end
		if Paisaje.Tipo == "Arboles" then
			if cual < 0.15 then
				colina(base, tam, color, mat, carpeta)
			else
				arbol(base, tam, color, mat, azar, carpeta)
			end
		elseif Paisaje.Tipo == "Mesetas" then
			if cual < 0.25 then
				cactus(base, tam, carpeta)
			else
				meseta(base, tam, Paisaje.Colores, mat, azar, carpeta)
			end
		elseif Paisaje.Tipo == "Islas" then
			-- Las islas y nubes flotan a la altura del camino (de 30 abajo a
			-- 70 arriba), no en el suelo.
			local alto = Vector3.new(base.X, tema.Origen.Y + azar:NextNumber(-30, 70), base.Z)
			if cual < 0.4 then
				nube(alto, tam, azar, carpeta)
			else
				isla(alto, tam, color, mat, azar, carpeta)
			end
		else
			if cual < 0.45 then
				pino(base, tam, carpeta)
			else
				hielo(base, tam, Paisaje.Colores, mat, azar, carpeta)
			end
		end
	end

	carpeta.Parent = padre
end

return PaisajePista
