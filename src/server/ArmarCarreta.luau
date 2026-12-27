--!strict
-- ArmarCarreta
-- Arma la carreta del carromula con piezas simples, una carpeta por parte
-- (Carroceria, Ruedas, Varas, Arnes, Asiento, Toldo, Adornos, Estela), y sienta
-- al conductor. Cada parte se arma en su propia función: para cambiar el
-- diseño de una parte se toca solo esa función (o su estilo), nunca el manejo.
--
-- Todo cuelga de "Raiz", una pieza invisible unida a la caja de la mulita con
-- una soldadura (Weld) llamada "AnimacionCarreta". Cada computadora mueve esa
-- soldadura solo en su pantalla para el vaivén (ver VaivenCarreta), y cada
-- rueda tiene su soldadura "Giro" para girar. Las piezas no pesan (Massless),
-- no chocan y los rayos no las ven: la física sigue siendo la de la caja.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCarreta = require(ReplicatedStorage.Compartido.ConfiguracionCarreta)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)

type Estilo = ConfiguracionCarreta.Estilo

local C = ConfiguracionCarreta

local ArmarCarreta = {}

local NOMBRE_CARPETA = "Carreta"

local function material(nombre: string): Enum.Material
	-- pcall: si el nombre está mal escrito, madera en vez de un error.
	local ok, valor = pcall(function()
		return (Enum.Material :: any)[nombre]
	end)
	return if ok and valor ~= nil then valor else Enum.Material.Wood
end

-- Una pieza sin peso ni choque, pegada a "base" en "relativa".
local function pieza(
	base: BasePart,
	padre: Instance,
	nombre: string,
	tamano: Vector3,
	relativa: CFrame,
	color: Color3,
	mat: Enum.Material,
	forma: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tamano
	p.Shape = forma or Enum.PartType.Block
	p.Color = color
	p.Material = mat
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = tamano.Magnitude > C.TamanoSombra
	p.CFrame = base.CFrame * relativa
	local union = Instance.new("WeldConstraint")
	union.Part0 = base
	union.Part1 = p
	union.Parent = p
	p.Parent = padre
	return p
end

local function en(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

-- ── Las partes ───────────────────────────────────────────────────────────────

local function carroceria(raiz: BasePart, carpeta: Folder, e: Estilo)
	local Ca = C.Carroceria
	local mat = material(e.Material)
	local z = Ca.Inicio + Ca.Largo / 2
	local arribaPiso = Ca.AlturaPiso + Ca.GrosorPiso / 2
	local yBaranda = arribaPiso + Ca.AltoBaranda / 2
	local g = Ca.GrosorBaranda
	pieza(raiz, carpeta, "Piso", Vector3.new(Ca.Ancho, Ca.GrosorPiso, Ca.Largo), en(0, Ca.AlturaPiso, z), e.Color, mat)
	for _, lado in { -1, 1 } do
		local x = (Ca.Ancho / 2 - g / 2) * lado
		pieza(raiz, carpeta, "Baranda", Vector3.new(g, Ca.AltoBaranda, Ca.Largo), en(x, yBaranda, z), e.Color, mat)
	end
	pieza(raiz, carpeta, "Frente", Vector3.new(Ca.Ancho, Ca.AltoBaranda, g), en(0, yBaranda, Ca.Inicio + g / 2), e.Color, mat)
	local altoAtras = Ca.AltoBaranda * 0.75
	pieza(raiz, carpeta, "Atras", Vector3.new(Ca.Ancho, altoAtras, g),
		en(0, arribaPiso + altoAtras / 2, Ca.Inicio + Ca.Largo - g / 2), e.Color, mat)
end

local function ruedas(raiz: BasePart, carpeta: Folder, e: Estilo)
	local R = C.Ruedas
	-- El eje queda a la altura justa para que la llanta toque el suelo, a la
	-- altura de la base de los cascos. (Un cilindro de Roblox está acostado
	-- sobre X, como un eje de ruedas: no hay que girarlo.)
	local casco = ConfiguracionMulitas.Piezas.Pata.Casco
	local alturaSuelo = casco.Y - casco.Tamano.Y / 2
	local yEje = alturaSuelo + R.Radio
	local diametro = R.Radio * 2
	pieza(raiz, carpeta, "Eje", Vector3.new(R.X * 2, 0.25, 0.25), en(0, yEje, R.Z), e.ColorDetalle, Enum.Material.Metal, Enum.PartType.Cylinder)
	for _, lado in { -1, 1 } do
		-- La llanta va con una soldadura que se puede mover (Weld "Giro"): así
		-- cada computadora la hace girar. El centro y los rayos van pegados a ella.
		local llanta = Instance.new("Part")
		llanta.Name = if lado < 0 then "RuedaIzquierda" else "RuedaDerecha"
		llanta.Shape = Enum.PartType.Cylinder
		llanta.Size = Vector3.new(R.Ancho, diametro, diametro)
		llanta.Color = e.Color
		llanta.Material = material(e.Material)
		llanta.CanCollide = false
		llanta.CanQuery = false
		llanta.CanTouch = false
		llanta.Massless = true
		local lugar = en(R.X * lado, yEje, R.Z)
		llanta.CFrame = raiz.CFrame * lugar
		local giro = Instance.new("Weld")
		giro.Name = "Giro"
		giro.Part0 = raiz
		giro.Part1 = llanta
		giro.C0 = lugar
		giro.Parent = llanta
		llanta.Parent = carpeta
		-- Centro de metal un poco hacia afuera, y un rayo oscuro que deja ver
		-- el giro. (Pocas piezas a propósito: con 8 carromulas se nota.)
		local afuera = 0.04 * lado
		pieza(llanta, carpeta, "Centro", Vector3.new(R.Ancho + 0.08, R.DiametroCentro, R.DiametroCentro),
			en(afuera, 0, 0), e.ColorDetalle, Enum.Material.Metal, Enum.PartType.Cylinder)
		local colorRayo = e.ColorDetalle:Lerp(Color3.new(0, 0, 0), 0.45)
		pieza(llanta, carpeta, "Rayo", Vector3.new(R.Ancho + 0.12, 0.25, diametro * 0.85), en(afuera, 0, 0), colorRayo, Enum.Material.Metal)
	end
end

local function varas(raiz: BasePart, carpeta: Folder, e: Estilo)
	local V = C.Varas
	local Ca = C.Carroceria
	local mat = material(e.Material)
	for _, lado in { -1, 1 } do
		-- De la esquina de adelante de la carreta hasta el costado de la mulita,
		-- subiendo un poco (la punta queda a la altura de la panza).
		local atras = Vector3.new(V.X * lado, V.Altura, Ca.Inicio)
		local adelante = Vector3.new(V.X * lado, V.Altura + 0.35, Ca.Inicio - V.Largo)
		local centro = (atras + adelante) / 2
		-- lookAt: la vara (larga en Z) apunta de su centro hacia la punta.
		pieza(raiz, carpeta, "Vara", Vector3.new(V.Grosor, V.Grosor, V.Largo), CFrame.lookAt(centro, adelante), e.Color, mat)
	end
end

-- El arnés va sobre la mulita (pegado a su cuerpo animado, para que se mueva
-- con ella): una collera en el pecho y dos tirantes por los costados.
local function arnes(cuerpo: BasePart, carpeta: Folder, e: Estilo)
	local P = ConfiguracionMulitas.Piezas
	local mat = material(e.Material)
	local pecho = P.Pecho.Posicion
	local radio = P.Pecho.Diametro / 2
	local z = pecho.Z + 0.35
	pieza(cuerpo, carpeta, "Collera", Vector3.new(radio * 2 + 0.2, 0.32, 0.4), en(0, pecho.Y + radio, z), e.Color, mat)
	local radioBarril = P.Barril.Diametro / 2
	for _, lado in { -1, 1 } do
		pieza(cuerpo, carpeta, "Collera", Vector3.new(0.28, radio * 1.6, 0.4), en((radio + 0.08) * lado, pecho.Y + 0.15, z), e.ColorDetalle, mat)
		pieza(cuerpo, carpeta, "Tirante", Vector3.new(0.1, 0.24, 3.4),
			en((radioBarril + 0.06) * lado, P.Barril.Posicion.Y, P.Barril.Posicion.Z + 0.4), e.Color, mat)
	end
end

local function asiento(raiz: BasePart, carpeta: Folder, e: Estilo)
	local A = C.Asiento
	local Ca = C.Carroceria
	local mat = material(e.Material)
	pieza(raiz, carpeta, "Tabla", Vector3.new(A.Ancho, A.Grosor, A.Fondo), en(0, A.Altura, A.Z), e.Color, mat)
	pieza(raiz, carpeta, "Cojin", Vector3.new(A.Ancho - 0.2, 0.1, A.Fondo - 0.15),
		en(0, A.Altura + A.Grosor / 2 + 0.05, A.Z), e.ColorDetalle, Enum.Material.Fabric)
	pieza(raiz, carpeta, "Respaldo", Vector3.new(A.Ancho, A.AltoRespaldo, 0.2),
		en(0, A.Altura + A.Grosor / 2 + A.AltoRespaldo / 2, A.Z + A.Fondo / 2), e.Color, mat)
	-- La tabla baja hasta el piso de la carreta (sin patas: menos piezas).
	local piso = Ca.AlturaPiso + Ca.GrosorPiso / 2
	local alto = A.Altura + A.Grosor / 2 - piso
	pieza(raiz, carpeta, "Cajon", Vector3.new(A.Ancho - 0.3, alto - A.Grosor, A.Fondo - 0.2), en(0, piso + (alto - A.Grosor) / 2, A.Z), e.Color, mat)
end

local function toldo(raiz: BasePart, carpeta: Folder, e: Estilo)
	local T = C.Toldo
	local Ca = C.Carroceria
	local mat = material(e.Material)
	local fin = Ca.Inicio + Ca.Largo
	local largo = fin - T.Desde
	local z = T.Desde + largo / 2
	local arribaBaranda = Ca.AlturaPiso + Ca.GrosorPiso / 2 + Ca.AltoBaranda
	local alto = T.Altura - arribaBaranda
	pieza(raiz, carpeta, "Lona", Vector3.new(Ca.Ancho + 0.3, 0.12, largo), en(0, T.Altura, z), e.Color, mat)
	for _, lado in { -1, 1 } do
		pieza(raiz, carpeta, "Lona", Vector3.new(0.1, alto, largo), en((Ca.Ancho / 2 + 0.1) * lado, arribaBaranda + alto / 2, z), e.Color, mat)
		for _, zArco in { T.Desde + 0.1, fin - 0.1 } do
			pieza(raiz, carpeta, "Arco", Vector3.new(0.14, alto + 0.12, 0.14),
				en((Ca.Ancho / 2 + 0.17) * lado, arribaBaranda + alto / 2, zArco), e.ColorDetalle, Enum.Material.Wood)
		end
	end
end

local function adornos(raiz: BasePart, carpeta: Folder, e: Estilo)
	local Ca = C.Carroceria
	local arribaBaranda = Ca.AlturaPiso + Ca.GrosorPiso / 2 + Ca.AltoBaranda
	local fin = Ca.Inicio + Ca.Largo
	for _, lado in { -1, 1 } do
		-- Un banderín en cada esquina de atrás: palito y tela.
		local x = (Ca.Ancho / 2 - 0.1) * lado
		pieza(raiz, carpeta, "Palito", Vector3.new(0.1, 1.3, 0.1), en(x, arribaBaranda + 0.65, fin - 0.1), C.Estilos.Varas.Madera.Color, Enum.Material.Wood)
		pieza(raiz, carpeta, "Banderin", Vector3.new(0.05, 0.45, 0.7),
			en(x, arribaBaranda + 1.05, fin + 0.25), if lado < 0 then e.Color else e.ColorDetalle, Enum.Material.Fabric)
	end
end

local function estela(raiz: BasePart, carpeta: Folder, _e: Estilo)
	-- Solo un punto: de aquí sale la estela arcoíris del súper turbo (ver
	-- ControlGalope). Va en la Raiz para seguir el vaivén.
	local Ca = C.Carroceria
	local punto = Instance.new("Attachment")
	punto.Name = "PuntoEstela"
	punto.Position = Vector3.new(0, 0.2, Ca.Inicio + Ca.Largo + 0.2)
	punto.Parent = raiz
	-- La carpeta queda vacía a propósito: así la parte existe como las demás.
	carpeta:SetAttribute("Punto", "Raiz.PuntoEstela")
end

-- Riendas: dos puntos en la boca de la mulita, para atar las cuerdas.
local function puntosRiendas(mulita: BasePart)
	local aspecto = mulita:FindFirstChild("Aspecto")
	local cabeza = aspecto and aspecto:FindFirstChild("Cabeza")
	if cabeza == nil or not cabeza:IsA("BasePart") then
		return
	end
	local P = ConfiguracionMulitas.Piezas
	for _, lado in { -1, 1 } do
		local punto = Instance.new("Attachment")
		punto.Name = if lado < 0 then "RiendaIzquierda" else "RiendaDerecha"
		punto.Position = Vector3.new((P.Hocico.Tamano.X / 2 + 0.02) * lado, P.Hocico.Posicion.Y, P.Hocico.Posicion.Z + 0.1)
		punto.Parent = cabeza
	end
end

-- ── Sentar al conductor ──────────────────────────────────────────────────────

-- Une el conductor ("Conductor", un Model dentro de la mulita) al asiento y le
-- ata las riendas. Se llama al crear la carreta y al crear el conductor (lo que
-- pase último lo deja sentado). El conductor trae el atributo AlturaSentado:
-- cuánto sube su pieza principal desde la tabla del asiento.
function ArmarCarreta.sentar(mulita: BasePart)
	local conductor = mulita:FindFirstChild("Conductor")
	local carreta = mulita:FindFirstChild(NOMBRE_CARPETA)
	local raiz = carreta and carreta:FindFirstChild("Raiz")
	if conductor == nil or not conductor:IsA("Model") or raiz == nil or not raiz:IsA("BasePart") then
		return
	end
	local principal = conductor.PrimaryPart
	if principal == nil then
		return
	end
	local A = C.Asiento
	local alturaSentado = conductor:GetAttribute("AlturaSentado")
	local sube = if typeof(alturaSentado) == "number" then alturaSentado else 1
	local lugar = en(0, A.Altura + A.Grosor / 2 + 0.1 + sube, A.Z)

	local vieja = principal:FindFirstChild("Sentado")
	if vieja ~= nil then
		vieja:Destroy()
	end
	-- PivotTo mueve todo el modelo junto: su pieza principal queda en "lugar".
	conductor:PivotTo(raiz.CFrame * lugar * principal.PivotOffset)
	local sentado = Instance.new("Weld")
	sentado.Name = "Sentado"
	sentado.Part0 = raiz
	sentado.Part1 = principal
	sentado.C0 = lugar
	sentado.Parent = principal

	-- Riendas: una cuerda (Beam) de cada mano a la boca de la mulita.
	local aspecto = mulita:FindFirstChild("Aspecto")
	local cabeza = if aspecto ~= nil then aspecto:FindFirstChild("Cabeza") else nil
	for _, viejaRienda in conductor:GetChildren() do
		if viejaRienda:IsA("Beam") then
			viejaRienda:Destroy()
		end
	end
	if cabeza == nil then
		return
	end
	for _, lado in { "Left", "Right" } do
		local mano = conductor:FindFirstChild(lado .. "Hand", true)
		local boca = cabeza:FindFirstChild(if lado == "Left" then "RiendaIzquierda" else "RiendaDerecha")
		if mano == nil or not mano:IsA("BasePart") or boca == nil or not boca:IsA("Attachment") then
			continue
		end
		local agarre = mano:FindFirstChild("Agarre")
		if agarre == nil then
			local nuevo = Instance.new("Attachment")
			nuevo.Name = "Agarre"
			nuevo.Parent = mano
			agarre = nuevo
		end
		local rienda = Instance.new("Beam")
		rienda.Name = "Rienda"
		rienda.Attachment0 = agarre :: Attachment
		rienda.Attachment1 = boca
		rienda.Width0 = C.Conductor.GrosorRiendas
		rienda.Width1 = C.Conductor.GrosorRiendas
		rienda.Color = ColorSequence.new(C.Conductor.ColorRiendas)
		rienda.FaceCamera = true
		rienda.Segments = 1
		rienda.LightInfluence = 1
		rienda.Parent = conductor
	end
end

-- ── Armar ────────────────────────────────────────────────────────────────────

local ARMADORES: { [string]: (BasePart, Folder, Estilo) -> () } = {
	Carroceria = carroceria,
	Ruedas = ruedas,
	Varas = varas,
	Asiento = asiento,
	Toldo = toldo,
	Adornos = adornos,
	Estela = estela,
}

-- Arma (o vuelve a armar) la carreta. "cuerpo" es el cuerpo animado de la
-- mulita (para el arnés); "estilos" da el estilo de cada parte
-- (EstilosCarreta.resolver).
function ArmarCarreta.armar(mulita: BasePart, cuerpo: BasePart, estilos: { [string]: Estilo })
	local vieja = mulita:FindFirstChild(NOMBRE_CARPETA)
	if vieja ~= nil then
		vieja:Destroy()
	end
	local carpeta = Instance.new("Folder")
	carpeta.Name = NOMBRE_CARPETA

	local raiz = Instance.new("Part")
	raiz.Name = "Raiz"
	raiz.Size = Vector3.new(0.2, 0.2, 0.2)
	raiz.Transparency = 1
	raiz.CanCollide = false
	raiz.CanQuery = false
	raiz.CanTouch = false
	raiz.Massless = true
	raiz.CastShadow = false
	local enganche = CFrame.new(C.Enganche)
	raiz.CFrame = mulita.CFrame * enganche
	local animacion = Instance.new("Weld")
	animacion.Name = "AnimacionCarreta"
	animacion.Part0 = mulita
	animacion.Part1 = raiz
	animacion.C0 = enganche
	animacion.Parent = raiz
	raiz.Parent = carpeta

	for _, parte in C.Partes do
		local estilo = estilos[parte]
		local sub = Instance.new("Folder")
		sub.Name = parte
		sub.Parent = carpeta
		if estilo == nil or not estilo.Visible then
			continue
		end
		if parte == "Arnes" then
			arnes(cuerpo, sub, estilo)
		else
			local armador = ARMADORES[parte]
			if armador ~= nil then
				armador(raiz, sub, estilo)
			end
		end
	end

	puntosRiendas(mulita)
	carpeta.Parent = mulita
	ArmarCarreta.sentar(mulita)
end

return ArmarCarreta
