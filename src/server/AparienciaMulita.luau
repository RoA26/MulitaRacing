--!strict
-- AparienciaMulita
-- Arma el aspecto de una mulita con piezas simples pegadas a su caja de choque.
-- Las piezas no pesan (Massless), no chocan y los rayos no las ven: la física
-- sigue siendo la de la caja, igual para todos los modelos.
-- Se puede volver a vestir una mulita (cambiar de modelo o de colores): se
-- borran las piezas viejas y se arman las nuevas. Al vestirla también se arma
-- su carreta (ArmarCarreta): la mulita es un carromula.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCarreta = require(ReplicatedStorage.Compartido.ConfiguracionCarreta)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local EstilosCarreta = require(ReplicatedStorage.Compartido.EstilosCarreta)
local ArmarCarreta = require(script.Parent.ArmarCarreta)

local Piezas = ConfiguracionMulitas.Piezas

local AparienciaMulita = {}

-- Nombre de la carpeta con las piezas, dentro de la mulita.
local NOMBRE_CARPETA = "Aspecto"

type Colores = ConfiguracionMulitas.Colores

-- Una pieza pegada a "mulita" (la caja o el cuerpo de la animación) en
-- "relativa" (posición y giro respecto de su centro).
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
	-- Las piezas chicas no hacen sombra: de lejos no se nota y ahorra trabajo a
	-- la placa de video (con 8 mulitas son cientos de piezas).
	p.CastShadow = tamano.Magnitude > 1.5
	p.CFrame = mulita.CFrame * relativa
	-- WeldConstraint pega la pieza a la caja tal como está ahora.
	local union = Instance.new("WeldConstraint")
	union.Part0 = mulita
	union.Part1 = p
	union.Parent = p
	p.Parent = padre
end

-- Una bola de diámetro d.
local function bola(d: number): Vector3
	return Vector3.new(d, d, d)
end

-- Viste la mulita con el modelo dado. "colores" reemplaza los del modelo (las
-- skins); nil = los colores propios del modelo. "partes" elige el estilo de
-- cada parte de la carreta (las skins por partes); nil = todo por defecto.
function AparienciaMulita.vestir(mulita: BasePart, nombreModelo: string, colores: Colores?, partes: { [string]: string }?)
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

	-- Todas las piezas van pegadas a "Cuerpo", una pieza invisible unida a la
	-- caja con una soldadura (Weld) llamada "Animacion". Cada computadora puede
	-- mover esa soldadura solo en su pantalla para inclinar a la mulita en las
	-- curvas, en los saltos y cuando la golpean (ver ImpactoCarrera). La física
	-- no cambia: el cuerpo no pesa ni choca, y quien choca es la caja.
	local cuerpo = Instance.new("Part")
	cuerpo.Name = "Cuerpo"
	cuerpo.Size = Vector3.new(0.2, 0.2, 0.2)
	cuerpo.Transparency = 1
	cuerpo.CanCollide = false
	cuerpo.CanQuery = false
	cuerpo.CanTouch = false
	cuerpo.Massless = true
	cuerpo.CastShadow = false
	cuerpo.CFrame = mulita.CFrame
	local animacion = Instance.new("Weld")
	animacion.Name = "Animacion"
	animacion.Part0 = mulita
	animacion.Part1 = cuerpo
	animacion.Parent = cuerpo
	cuerpo.Parent = carpeta

	local function en(posicion: Vector3): CFrame
		return CFrame.new(posicion)
	end
	-- Giro sobre X en grados. Negativo inclina hacia adelante lo que apunta
	-- arriba; positivo lo inclina hacia atrás.
	local function girarX(grados: number): CFrame
		return CFrame.Angles(math.rad(grados), 0, 0)
	end
	-- Un cilindro de Roblox está acostado sobre X: girado 90° queda a lo largo.
	local aLoLargo = CFrame.Angles(0, math.rad(90), 0)

	-- Cuerpo: barril, pecho y anca.
	pieza(cuerpo, carpeta, "Barril", Vector3.new(Piezas.Barril.Largo, Piezas.Barril.Diametro, Piezas.Barril.Diametro),
		en(Piezas.Barril.Posicion) * aLoLargo, c.Cuerpo, Enum.PartType.Cylinder)
	pieza(cuerpo, carpeta, "Pecho", bola(Piezas.Pecho.Diametro), en(Piezas.Pecho.Posicion), c.Cuerpo, Enum.PartType.Ball)
	pieza(cuerpo, carpeta, "Anca", bola(Piezas.Anca.Diametro), en(Piezas.Anca.Posicion), c.Cuerpo, Enum.PartType.Ball)

	-- Cuello inclinado hacia adelante, con la crin por la nuca.
	local cuello = en(Piezas.Cuello.Posicion) * girarX(-Piezas.InclinacionCuello)
	pieza(cuerpo, carpeta, "Cuello", Piezas.Cuello.Tamano, cuello, c.Cuerpo)
	local Crin = Piezas.Crin
	local fondoCuello = Piezas.Cuello.Tamano.Z / 2
	pieza(cuerpo, carpeta, "Crin", Vector3.new(Crin.Ancho, Crin.Largo, modelo.AltoCrin),
		cuello * en(Vector3.new(0, 0.1, fondoCuello + modelo.AltoCrin / 2 - 0.1)), c.Crin)

	-- Cabeza larga, nariz abajo. Todo lo de la cabeza se ubica desde "cabeza".
	local cabeza = en(Piezas.Cabeza.Posicion) * girarX(-Piezas.InclinacionCabeza)
	pieza(cuerpo, carpeta, "Cabeza", Piezas.Cabeza.Tamano, cabeza, c.Cuerpo)
	pieza(cuerpo, carpeta, "Hocico", Piezas.Hocico.Tamano, cabeza * en(Piezas.Hocico.Posicion), c.Hocico)
	pieza(cuerpo, carpeta, "Mechon", Piezas.Mechon.Tamano, cabeza * en(Piezas.Mechon.Posicion), c.Crin)
	local Ojo = Piezas.Ojo
	local Oreja = Piezas.Oreja
	for _, lado in { -1, 1 } do
		pieza(cuerpo, carpeta, "Ojo", bola(Ojo.Diametro),
			cabeza * en(Vector3.new(Ojo.Posicion.X * lado, Ojo.Posicion.Y, Ojo.Posicion.Z)), Piezas.ColorOjo, Enum.PartType.Ball)
		-- Oreja: se abre hacia afuera y se echa hacia atrás; la base queda sobre la
		-- cabeza y la punta sube "LargoOrejas".
		local base = cabeza * en(Vector3.new(Oreja.Posicion.X * lado, Oreja.Posicion.Y, Oreja.Posicion.Z))
			* girarX(Oreja.Atras) * CFrame.Angles(0, 0, math.rad(-Oreja.Apertura * lado))
		pieza(cuerpo, carpeta, "Oreja", Vector3.new(Oreja.Ancho, modelo.LargoOrejas, Oreja.Grosor),
			base * en(Vector3.new(0, modelo.LargoOrejas / 2, 0)), c.Cuerpo)
		-- Por dentro, más clara (del color del hocico).
		pieza(cuerpo, carpeta, "OrejaAdentro", Vector3.new(Oreja.Ancho * 0.55, modelo.LargoOrejas * 0.75, 0.05),
			base * en(Vector3.new(0, modelo.LargoOrejas * 0.45, -Oreja.Grosor / 2)), c.Hocico)
	end
	if modelo.Lucero then
		pieza(cuerpo, carpeta, "Lucero", Piezas.Lucero.Tamano, cabeza * en(Piezas.Lucero.Posicion), c.Manchas)
	end

	-- Cuatro patas (espejadas adelante/atrás e izquierda/derecha): muslo del
	-- color del cuerpo, caña del color de las patas y casco oscuro.
	local Pata = Piezas.Pata
	for _, x in { -1, 1 } do
		for _, z in { Pata.ZAdelante, Pata.ZAtras } do
			local px = Pata.X * x
			pieza(cuerpo, carpeta, "Muslo", Pata.Muslo.Tamano, en(Vector3.new(px, Pata.Muslo.Y, z)), c.Cuerpo)
			pieza(cuerpo, carpeta, "Cana", Pata.Cana.Tamano, en(Vector3.new(px, Pata.Cana.Y, z)), c.Patas)
			pieza(cuerpo, carpeta, "Casco", Pata.Casco.Tamano, en(Vector3.new(px, Pata.Casco.Y, z)), Piezas.ColorCasco)
		end
	end

	-- Cola: sale de arriba del anca, inclinada hacia abajo, con el mechón al final.
	local Cola = Piezas.Cola
	-- La cola apunta hacia atrás (+Z): girar en positivo baja la punta.
	local cola = en(Cola.Posicion) * girarX(Piezas.InclinacionCola)
	pieza(cuerpo, carpeta, "Cola", Vector3.new(Cola.Grosor, Cola.Grosor, modelo.LargoCola),
		cola * en(Vector3.new(0, 0, modelo.LargoCola / 2)), c.Crin)
	pieza(cuerpo, carpeta, "PuntaCola", bola(Cola.DiametroPunta), cola * en(Vector3.new(0, 0, modelo.LargoCola)), c.Crin, Enum.PartType.Ball)

	-- Manchas: bolas hundidas en el cuerpo.
	for _, m in modelo.Manchas do
		pieza(cuerpo, carpeta, "Mancha", bola(m.Diametro), en(m.Posicion), c.Manchas, Enum.PartType.Ball)
	end

	-- Manta del color del modelo: arriba del lomo y cayendo por los costados.
	local Manta = Piezas.Manta
	local radio = Piezas.Barril.Diametro / 2
	local arriba = Piezas.Barril.Posicion.Y + radio
	pieza(cuerpo, carpeta, "Manta", Vector3.new(Manta.AnchoArriba, Manta.Grosor, Manta.Largo),
		en(Vector3.new(0, arriba + Manta.Grosor / 2, Manta.Z)), modelo.ColorManta)
	for _, lado in { -1, 1 } do
		local x = (radio + Manta.Grosor / 2) * lado
		local y = arriba - Manta.AltoCostado / 2
		pieza(cuerpo, carpeta, "Manta", Vector3.new(Manta.Grosor, Manta.AltoCostado, Manta.Largo),
			en(Vector3.new(x, y, Manta.Z)), modelo.ColorManta)
		pieza(cuerpo, carpeta, "Ribete", Vector3.new(Manta.Grosor + 0.02, 0.14, Manta.Largo + 0.02),
			en(Vector3.new(x, y - Manta.AltoCostado / 2 + 0.07, Manta.Z)), Piezas.ColorRibete)
	end
	pieza(cuerpo, carpeta, "Mono", bola(Piezas.Mono.Diametro), en(Piezas.Mono.Posicion), modelo.ColorManta, Enum.PartType.Ball)

	carpeta.Parent = mulita
	ArmarCarreta.armar(mulita, cuerpo, EstilosCarreta.resolver(ConfiguracionCarreta, partes))
	-- Para la pantalla (qué mulita tienes elegida).
	mulita:SetAttribute("Modelo", nombreModelo)
end

return AparienciaMulita
