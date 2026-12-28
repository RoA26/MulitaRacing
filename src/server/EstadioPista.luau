--!strict
-- EstadioPista
-- Arma lo que rodea al Óvalo del Pelero (ver ConfiguracionPista, Estadio):
--   - tribunas escalonadas del lado de afuera de las rectas, con público
--     (una persona = un cuerpo y una cabeza);
--   - banderas arriba de las tribunas;
--   - torres de luz con focos que apuntan a la pista;
--   - la pantalla gigante en el medio del óvalo;
--   - dos puntos para el humo de la meta y uno para los fuegos artificiales.
-- Todo es adorno: no choca, no lo ven los rayos y no tiene sombra (son
-- cientos de piezas: sin sombras se dibujan mucho más rápido).
-- Lo que se mueve (el público que salta, las banderas, la pantalla, el humo
-- y los fuegos) lo hace cada cliente en EstadioCliente: así el servidor no
-- manda por internet cientos de piezas moviéndose.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pista = require(ReplicatedStorage.Compartido.ConfiguracionPista)

local EstadioPista = {}

type Tema = typeof(Pista.Pistas[1])

local function adorno(nombre: string, tamano: Vector3, ubicacion: CFrame, color: Color3, padre: Instance, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tamano
	p.CFrame = ubicacion
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = padre
	return p
end

local function plano(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z).Unit
end

-- "punto(i)" da el punto i de la pista en el mundo (como en ConstruirPista);
-- "linea" es la línea de salida, mirando en el sentido de carrera.
function EstadioPista.construir(tema: Tema, punto: (number) -> Vector3, cantidad: number, linea: CFrame, carpeta: Instance)
	local E = tema.Estadio
	if E == nil then
		return
	end
	local azar = Random.new(tema.Semilla)
	local estadio = Instance.new("Folder")
	estadio.Name = "Estadio"
	local publico = Instance.new("Folder")
	publico.Name = "Publico"
	publico.Parent = estadio
	local banderas = Instance.new("Folder")
	banderas.Name = "Banderas"
	banderas.Parent = estadio

	-- Tribunas: en cada tramo, escalones a lo largo, del lado de afuera.
	local desdeMuro = Pista.Ancho / 2 + Pista.GrosorMuro + E.Separacion
	local fondoTotal = E.Escalones * E.FondoEscalon
	for _, tramo in E.TramosTribuna do
		local a, b = punto(tramo), punto(tramo % cantidad + 1)
		local adelante = plano(b - a)
		local derecha = Vector3.new(-adelante.Z, 0, adelante.X)
		local largo = (b - a).Magnitude
		local medio = (a + b) / 2
		-- Mirando hacia la pista (hacia la izquierda del sentido de carrera).
		local haciaPista = -derecha
		for e = 1, E.Escalones do
			local alto = e * E.AltoEscalon
			-- Cada escalón baja hasta 6 studs bajo el camino (se ve macizo).
			local altoBloque = alto + 6
			local afuera = desdeMuro + (e - 0.5) * E.FondoEscalon
			local centro = medio + derecha * afuera + Vector3.new(0, alto - altoBloque / 2, 0)
			adorno("Tribuna", Vector3.new(E.FondoEscalon, altoBloque, largo), CFrame.lookAt(centro, centro + adelante), E.ColorTribuna, estadio, Enum.Material.Concrete)

			-- El público de este escalón, mirando a la pista.
			local personas = math.floor(largo / E.SeparacionPublico)
			for k = 1, personas do
				local donde = a + adelante * ((k - 0.5) * E.SeparacionPublico + azar:NextNumber(-0.6, 0.6))
					+ derecha * (afuera + azar:NextNumber(-0.5, 0.5))
				local pie = Vector3.new(donde.X, medio.Y + alto, donde.Z)
				local color = E.ColoresPublico[azar:NextInteger(1, #E.ColoresPublico)]
				local cuerpo = adorno("Persona", Vector3.new(1.5, 2.2, 1), CFrame.lookAt(pie + Vector3.new(0, 1.1, 0), pie + Vector3.new(0, 1.1, 0) + haciaPista), color, publico)
				local cabeza = adorno("Cabeza", Vector3.new(1.2, 1.2, 1.2), CFrame.new(pie + Vector3.new(0, 2.8, 0)), Color3.fromRGB(240, 200, 160), cuerpo)
				cabeza.Shape = Enum.PartType.Ball
			end
		end
		-- Pared de atrás, y banderas arriba de ella.
		local altoPared = E.Escalones * E.AltoEscalon + 10
		local centroPared = medio + derecha * (desdeMuro + fondoTotal + 1) + Vector3.new(0, altoPared / 2 - 6, 0)
		adorno("ParedTribuna", Vector3.new(2, altoPared, largo), CFrame.lookAt(centroPared, centroPared + adelante), E.ColorTribuna, estadio, Enum.Material.Concrete)
		local mastiles = math.floor(largo / 26)
		for k = 1, mastiles do
			local base = a + adelante * ((k - 0.5) * largo / mastiles) + derecha * (desdeMuro + fondoTotal + 1)
			base = Vector3.new(base.X, medio.Y + altoPared - 6, base.Z)
			adorno("Mastil", Vector3.new(0.5, 10, 0.5), CFrame.new(base + Vector3.new(0, 5, 0)), Color3.fromRGB(230, 230, 235), estadio)
			local color = E.ColoresBanderas[(k - 1) % #E.ColoresBanderas + 1]
			-- La bandera cuelga del palo hacia adelante; el cliente la hace
			-- flamear girándola un poco alrededor del palo.
			local bandera = adorno("Bandera", Vector3.new(0.2, 3, 5), CFrame.lookAt(base + Vector3.new(0, 8.5, 0), base + Vector3.new(0, 8.5, 0) + adelante) * CFrame.new(0, 0, -2.7), color, banderas, Enum.Material.Fabric)
			bandera:SetAttribute("Palo", base + Vector3.new(0, 8.5, 0))
		end
	end

	-- Torres de luz: un poste alto con un panel que brilla y un foco que
	-- apunta al centro del óvalo.
	for numero, lugar in E.Torres do
		local base = tema.Origen + lugar
		local arriba = base + Vector3.new(0, E.AltoTorre, 0)
		local altoPoste = E.AltoTorre - Pista.Paisaje.AlturaSuelo
		adorno("Torre" .. numero, Vector3.new(2, altoPoste, 2), CFrame.new(base + Vector3.new(0, E.AltoTorre - altoPoste / 2, 0)), Color3.fromRGB(90, 95, 105), estadio, Enum.Material.Metal)
		local haciaCentro = plano(tema.Origen - base)
		local panel = adorno("Foco" .. numero, Vector3.new(14, 7, 1.5), CFrame.lookAt(arriba, arriba + haciaCentro - Vector3.new(0, 0.6, 0)), E.ColorLuz, estadio, Enum.Material.Neon)
		local luz = Instance.new("SpotLight")
		luz.Face = Enum.NormalId.Front
		luz.Angle = 80
		luz.Range = 60
		luz.Brightness = 4
		luz.Color = E.ColorLuz
		luz.Shadows = false
		luz.Parent = panel
	end

	-- Pantalla gigante: dos patas y la pantalla, de cara a las dos rectas
	-- (el cliente le pone las posiciones en las dos caras).
	local centroPantalla = tema.Origen + E.CentroPantalla
	local bajo = centroPantalla.Y - E.AltoPantalla / 2
	local suelo = tema.Origen.Y + Pista.Paisaje.AlturaSuelo
	for _, lado in { -1, 1 } do
		local x = centroPantalla + Vector3.new(0, 0, lado * (E.AnchoPantalla / 2 - 4))
		adorno("PataPantalla", Vector3.new(3, bajo - suelo, 3), CFrame.new(x.X, (bajo + suelo) / 2, x.Z), Color3.fromRGB(70, 72, 80), estadio, Enum.Material.Metal)
	end
	-- Mirando hacia +X: su cara de adelante da a la recta principal y la de
	-- atrás a la recta de enfrente.
	adorno("MarcoPantalla", Vector3.new(E.AnchoPantalla + 4, E.AltoPantalla + 4, 2), CFrame.lookAt(centroPantalla, centroPantalla + Vector3.xAxis), Color3.fromRGB(30, 30, 35), estadio, Enum.Material.Metal)
	local pantalla = adorno("PantallaGigante", Vector3.new(E.AnchoPantalla, E.AltoPantalla, 2.4), CFrame.lookAt(centroPantalla, centroPantalla + Vector3.xAxis), Color3.fromRGB(10, 10, 15), estadio)
	pantalla.Material = Enum.Material.SmoothPlastic

	-- Puntos para los efectos del cliente: humo a los dos lados de la meta y
	-- fuegos artificiales sobre la pantalla.
	for _, lado in { -1, 1 } do
		local humo = adorno("PuntoHumo", Vector3.new(1, 1, 1), linea * CFrame.new(lado * (Pista.Ancho / 2 + Pista.GrosorMuro + 3), 1, 0), Color3.new(1, 1, 1), estadio)
		humo.Transparency = 1
	end
	local fuegos = adorno("PuntoFuegos", Vector3.new(1, 1, 1), CFrame.new(centroPantalla + Vector3.new(0, E.AltoPantalla / 2 + 6, 0)), Color3.new(1, 1, 1), estadio)
	fuegos.Transparency = 1

	estadio.Parent = carpeta
end

return EstadioPista

