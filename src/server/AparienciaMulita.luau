--!strict
-- AparienciaMulita
-- Arma el aspecto de una mulita con piezas simples pegadas a su caja de choque.
-- Las piezas no pesan (Massless), no chocan y los rayos no las ven: la física
-- sigue siendo la de la caja, igual para todos los modelos.
-- Se puede volver a vestir una mulita (cambiar de modelo o de colores): se
-- borran las piezas viejas y se arman las nuevas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)

local Piezas = ConfiguracionMulitas.Piezas

local AparienciaMulita = {}

-- Nombre de la carpeta con las piezas, dentro de la mulita.
local NOMBRE_CARPETA = "Aspecto"

type Colores = ConfiguracionMulitas.Colores

-- Una pieza pegada a la mulita en "relativa" (posición y giro respecto del
-- centro de la caja). "parte" dice qué color le toca (Cuerpo, Crin…): las skins
-- cambian los colores por parte.
local function pieza(
	mulita: BasePart,
	padre: Instance,
	nombre: string,
	tamano: Vector3,
	relativa: CFrame,
	color: Color3,
	forma: Enum.PartType?
)
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tamano
	p.Shape = forma or Enum.PartType.Block
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CFrame = mulita.CFrame * relativa
	-- WeldConstraint pega la pieza a la caja tal como está ahora.
	local union = Instance.new("WeldConstraint")
	union.Part0 = mulita
	union.Part1 = p
	union.Parent = p
	p.Parent = padre
end

-- Viste la mulita con el modelo dado. "colores" reemplaza los del modelo (las
-- skins); nil = los colores propios del modelo.
function AparienciaMulita.vestir(mulita: BasePart, nombreModelo: string, colores: Colores?)
	local modelo = ConfiguracionMulitas.Modelos[nombreModelo]
	if modelo == nil then
		modelo = ConfiguracionMulitas.Modelos[ConfiguracionMulitas.PorDefecto]
		nombreModelo = ConfiguracionMulitas.PorDefecto
	end
	local c = colores or modelo.Colores

	local vieja = mulita:FindFirstChild(NOMBRE_CARPETA)
	if vieja ~= nil then
		vieja:Destroy()
	end
	local carpeta = Instance.new("Folder")
	carpeta.Name = NOMBRE_CARPETA

	-- La caja de choque se vuelve invisible: se ven las piezas.
	mulita.Transparency = 1

	local function en(posicion: Vector3): CFrame
		return CFrame.new(posicion)
	end

	pieza(mulita, carpeta, "Cuerpo", Piezas.Cuerpo.Tamano, en(Piezas.Cuerpo.Posicion), c.Cuerpo)
	-- El cuello se inclina hacia adelante (giro sobre X).
	pieza(mulita, carpeta, "Cuello", Piezas.Cuello.Tamano,
		en(Piezas.Cuello.Posicion) * CFrame.Angles(math.rad(-Piezas.InclinacionCuello), 0, 0), c.Cuerpo)
	pieza(mulita, carpeta, "Cabeza", Piezas.Cabeza.Tamano, en(Piezas.Cabeza.Posicion), c.Cuerpo)
	pieza(mulita, carpeta, "Hocico", Piezas.Hocico.Tamano, en(Piezas.Hocico.Posicion), c.Hocico)

	-- Orejas: el largo cambia según el modelo; la base queda sobre la cabeza.
	local Oreja = Piezas.Oreja
	for _, lado in { -1, 1 } do
		local posicion = Vector3.new(Oreja.Posicion.X * lado, Oreja.Posicion.Y + modelo.LargoOrejas / 2, Oreja.Posicion.Z)
		pieza(mulita, carpeta, "Oreja", Vector3.new(Oreja.Ancho, modelo.LargoOrejas, Oreja.Ancho),
			en(posicion) * CFrame.Angles(0, 0, math.rad(-10 * lado)), c.Cuerpo)
	end

	-- Crin sobre el cuello, inclinada como él.
	local Crin = Piezas.Crin
	pieza(mulita, carpeta, "Crin", Vector3.new(Crin.Ancho, modelo.AltoCrin, Crin.Largo),
		en(Crin.Posicion) * CFrame.Angles(math.rad(-Piezas.InclinacionCuello), 0, 0), c.Crin)

	-- Cuatro patas (espejadas adelante/atrás e izquierda/derecha).
	local Pata = Piezas.Pata
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local posicion = Vector3.new(Pata.Posicion.X * x, Pata.Posicion.Y, Pata.Posicion.Z * z)
			pieza(mulita, carpeta, "Pata", Pata.Tamano, en(posicion), c.Patas)
		end
	end

	-- Cola: sale de atrás, inclinada hacia abajo.
	local Cola = Piezas.Cola
	local giroCola = CFrame.Angles(math.rad(Piezas.InclinacionCola), 0, 0)
	pieza(mulita, carpeta, "Cola", Vector3.new(Cola.Grosor, Cola.Grosor, modelo.LargoCola),
		en(Cola.Posicion) * giroCola * CFrame.new(0, 0, modelo.LargoCola / 2), c.Crin)

	for _, m in modelo.Manchas do
		pieza(mulita, carpeta, "Mancha", m.Tamano, en(m.Posicion), c.Manchas)
	end
	if modelo.Lucero then
		pieza(mulita, carpeta, "Lucero", Piezas.Lucero.Tamano, en(Piezas.Lucero.Posicion), c.Manchas)
	end

	carpeta.Parent = mulita
	-- Para la pantalla (qué mulita tienes elegida).
	mulita:SetAttribute("Modelo", nombreModelo)
end

return AparienciaMulita
