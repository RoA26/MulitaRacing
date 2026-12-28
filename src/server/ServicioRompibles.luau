--!strict
-- ServicioRompibles
-- Los objetos que se rompen al pasarles por encima (fardos, vasijas, muñecos
-- de nieve, rocas; ver ConfiguracionRompibles).
--   - Los arma una sola vez, en las 4 pistas, al lado del camino.
--   - En cada cuadro de la carrera mide la distancia de cada mulita a cada
--     objeto de la pista donde se corre (no se usa Touched, igual que con las
--     cajas de poderes: el cliente dueño de la física podría falsearlo).
--   - Al romperse, el objeto se vuelve invisible y se avisa a los clientes
--     (AvisoEfecto "Rompible"), que dibujan los pedazos y hacen el ruido.
--   - Vuelve a aparecer un rato después, y todos al terminar la carrera.
-- No choca con nada ni da nada: es solo para divertirse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionRompibles = require(ReplicatedStorage.Compartido.ConfiguracionRompibles)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ConstruirPeralte = require(script.Parent.ConstruirPeralte)
local ConstruirPista = require(script.Parent.ConstruirPista)
local Pilotos = require(script.Parent.Pilotos)
local ReglasRompibles = require(script.Parent.ReglasRompibles)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida") :: Folder
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

local Config = ConfiguracionRompibles

local ServicioRompibles = {}

type Rompible = {
	pieza: Part,
	-- La mitad de lo más ancho del objeto (para la distancia).
	radio: number,
	-- Hora a la que vuelve a estar entero (0 = ya lo está).
	enteroDesde: number,
}

-- Los objetos de cada pista, por el nombre de la pista.
local porPista: { [string]: { Rompible } } = {}

local function material(nombre: string): Enum.Material
	local ok, valor = pcall(function()
		return (Enum.Material :: any)[nombre]
	end)
	if ok and typeof(valor) == "EnumItem" then
		return valor :: Enum.Material
	end
	warn("ConfiguracionRompibles: material desconocido " .. nombre)
	return Enum.Material.SmoothPlastic
end

local function forma(nombre: string): Enum.PartType
	if nombre == "Ball" then
		return Enum.PartType.Ball
	elseif nombre == "Cylinder" then
		return Enum.PartType.Cylinder
	end
	return Enum.PartType.Block
end

local function mostrar(rompible: Rompible, entero: boolean)
	rompible.pieza.Transparency = if entero then 0 else 1
end

-- Arma los objetos de una pista sobre su línea central.
local function armarPista(datos: ConstruirPista.DatosPista, carpeta: Folder)
	local tipo = Config.PorPista[datos.nombre]
	if tipo == nil then
		return
	end
	local lista: { Rompible } = {}
	local centro = datos.centro
	-- Las apariencias, por turno: la del tipo y las de Apariencias.
	local apariencias: { ConfiguracionRompibles.Apariencia } = { tipo }
	local otras = tipo.Apariencias
	if otras ~= nil then
		for _, otra in otras do
			table.insert(apariencias, otra)
		end
	end
	for n, tramo in tipo.Tramos do
		if tramo < 1 or tramo > #centro then
			warn(string.format("ConfiguracionRompibles: %s no tiene el tramo %d", datos.nombre, tramo))
			continue
		end
		local desde = centro[tramo]
		local hasta = centro[(tramo % #centro) + 1]
		local lateral = ReglasRompibles.lateralDe(n, tipo.Laterales, Config.Lateral)
		local x, z = ReglasRompibles.lugar(desde.X, desde.Z, hasta.X, hasta.Z, Config.Fraccion, math.abs(lateral), if lateral < 0 then -1 else 1)
		-- La altura del camino en ese punto (las rampas suben entre dos puntos,
		-- y en un peralte el camino está inclinado).
		local y = desde.Y + (hasta.Y - desde.Y) * Config.Fraccion
		local base = Vector3.new(x, y, z)
		base += Vector3.new(0, ConstruirPeralte.alturaEn(datos.tema, base), 0)
		local adelante = Vector3.new(hasta.X - desde.X, 0, hasta.Z - desde.Z)

		local aspecto = apariencias[(n - 1) % #apariencias + 1]
		local alto, radio = ReglasRompibles.medidas(aspecto.Forma, aspecto.Tamano.X, aspecto.Tamano.Y, aspecto.Tamano.Z)
		local pieza = Instance.new("Part")
		pieza.Name = aspecto.Nombre
		pieza.Shape = forma(aspecto.Forma)
		pieza.Size = aspecto.Tamano
		pieza.Color = aspecto.Color
		pieza.Material = material(aspecto.Material)
		-- Para el cliente: este sale volando entero (no en pedazos).
		if tipo.Vuela then
			pieza:SetAttribute("Vuela", true)
		end
		pieza.Anchored = true
		-- Ni choca, ni la tocan los rayos (la cámara, el anillo del
		-- velocímetro, la IA), ni dispara Touched.
		pieza.CanCollide = false
		pieza.CanQuery = false
		pieza.CanTouch = false
		-- Apoyado en el camino, mirando en el sentido de carrera.
		local ubicacion = CFrame.lookAt(base, base + adelante) + Vector3.new(0, alto / 2, 0)
		if pieza.Shape == Enum.PartType.Cylinder then
			-- Un cilindro de Roblox está acostado (su largo es el eje X):
			-- lo paramos girándolo 90° sobre Z.
			ubicacion *= CFrame.Angles(0, 0, math.rad(90))
		end
		pieza.CFrame = ubicacion
		pieza.Parent = carpeta

		table.insert(lista, { pieza = pieza, radio = radio, enteroDesde = 0 })
	end
	porPista[datos.nombre] = lista
end

local function revisar()
	if EstadoPartida:GetAttribute("Fase") ~= Nombres.Fases.Carrera then
		return
	end
	local pista = EstadoPartida:GetAttribute("Pista")
	local lista = if typeof(pista) == "string" then porPista[pista] else nil
	if lista == nil then
		return
	end
	local ahora = Reloj.ahora()
	for _, rompible in lista do
		if rompible.enteroDesde > 0 and ahora >= rompible.enteroDesde then
			rompible.enteroDesde = 0
			mostrar(rompible, true)
		end
	end
	for _, piloto in Pilotos.lista() do
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita == nil or mulita.Anchored then
			continue
		end
		local posicion = mulita.Position
		for _, rompible in lista do
			if rompible.enteroDesde == 0 then
				local d = posicion - rompible.pieza.Position
				if ReglasRompibles.rompe(d.X, d.Z, rompible.radio, Config.DistanciaRomper) then
					rompible.enteroDesde = ahora + Config.TiempoReaparicion
					mostrar(rompible, false)
					-- Va también la mulita: los que vuelan salen en su dirección.
					AvisoEfecto:FireAllClients("Rompible", rompible.pieza, mulita)
				end
			end
		end
	end
end

-- Fuera de la carrera, todos vuelven a estar enteros.
local function alCambiarFase()
	if EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera then
		return
	end
	for _, lista in porPista do
		for _, rompible in lista do
			rompible.enteroDesde = 0
			mostrar(rompible, true)
		end
	end
end

-- Arranca. Se llama una sola vez, desde Principal.
function ServicioRompibles.iniciar(mundo: ConstruirPista.Mundo)
	if not Config.Activados then
		return
	end
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Rompibles"
	carpeta.Parent = Workspace
	for _, datos in mundo.pistas do
		armarPista(datos, carpeta)
	end
	RunService.Heartbeat:Connect(revisar)
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
end

return ServicioRompibles
