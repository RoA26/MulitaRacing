--!strict
-- TransparenciaCamara
-- Lo que se esconde o se aclara para que la cámara vea bien. Todo es SOLO en
-- tu pantalla (LocalTransparencyModifier): los demás ven todo igual.
--   - Primera persona: tu cabeza, tu pelo, tu sombrero y lo que llevas en la
--     cara no se dibujan (taparían la vista desde los ojos). Las manos, las
--     riendas y el cuerpo sí, para que se sienta que vas manejando.
--     Mirando atrás no se dibuja nada del conductor: desde los ojos, el torso,
--     el collar o la mochila taparían todo (y las manos quedan del otro lado).
--     La cabeza, el cuello, la crin y las orejas de tu mulita se aclaran a
--     medias: si no, esconden a los rivales que van justo adelante.
--   - Un carromula que queda casi pegado a la cámara (por ejemplo, el de la
--     fila de atrás en la parrilla) se vuelve transparente.
-- Corre justo después de la cámara (CamaraMulita), en cada cuadro.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local PreferenciasVista = require(script.Parent.PreferenciasVista)

local Cercano = ConfiguracionMulita.Camara.TransparenciaCercano
local Primera = ConfiguracionMulita.Camara.PrimeraPersona
local ACLARADAS: { [string]: boolean } = {}
for _, nombre in Primera.PiezasAclaradas do
	ACLARADAS[nombre] = true
end
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local carpetaMulitas = Workspace:WaitForChild(Mulitas.NombreCarpeta)
local jugador = Players.LocalPlayer

-- Piezas del conductor simple (el de las IA, y el que llevas mientras carga
-- tu avatar) que van en la cabeza.
local CABEZA_SIMPLE: { [string]: boolean } = { Head = true, Ala = true, Copa = true }

-- Cada pieza que tocamos y el valor que tenía antes, para devolverlo igual
-- (otro script, DetalleCarromulas, también usa LocalTransparencyModifier).
local tocadas: { [BasePart]: number } = {}

-- Los accesorios del cuello (collares, bufandas) quedan justo alrededor de los
-- ojos: también se esconden. Su punto de enganche está en el torso, no en la
-- cabeza, así que se reconocen por el nombre.
local ENGANCHE_CUELLO: { [string]: boolean } = { NeckAttachment = true }

-- Las piezas de la cabeza de un conductor: la cabeza y cada accesorio que va
-- pegado a ella (pelo, sombrero, anteojos, máscara) o al cuello. Un accesorio
-- va en la cabeza si su punto de enganche tiene el mismo nombre que uno de la
-- cabeza.
local function piezasDeCabeza(conductor: Model): { BasePart }
	local lista: { BasePart } = {}
	local cabeza = conductor:FindFirstChild("Head", true)
	if conductor:GetAttribute("Avatar") ~= true then
		for _, p in conductor:GetDescendants() do
			if p:IsA("BasePart") and CABEZA_SIMPLE[p.Name] then
				table.insert(lista, p)
			end
		end
		return lista
	end
	if cabeza == nil or not cabeza:IsA("BasePart") then
		return lista
	end
	table.insert(lista, cabeza)
	for _, accesorio in conductor:GetDescendants() do
		if accesorio:IsA("Accessory") then
			local mango = accesorio:FindFirstChild("Handle")
			local enganche = if mango ~= nil then mango:FindFirstChildOfClass("Attachment") else nil
			if mango ~= nil and mango:IsA("BasePart") and enganche ~= nil
				and (cabeza:FindFirstChild(enganche.Name) ~= nil or ENGANCHE_CUELLO[enganche.Name])
			then
				table.insert(lista, mango)
			end
		end
	end
	return lista
end

-- La lista de cada conductor se busca una vez y se rehace si cambia algo.
local cacheCabeza: { [Model]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local function cabezaDe(conductor: Model): { BasePart }
	local lista = cacheCabeza[conductor]
	if lista == nil then
		lista = piezasDeCabeza(conductor)
		cacheCabeza[conductor] = lista
		conductor.DescendantAdded:Connect(function()
			cacheCabeza[conductor] = nil
		end)
	end
	return lista
end

-- Las piezas visibles de un carromula (mulita, carreta y conductor).
local cachePiezas: { [BasePart]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local function piezasDe(mulita: BasePart): { BasePart }
	local lista = cachePiezas[mulita]
	if lista == nil then
		local nueva: { BasePart } = {}
		for _, p in mulita:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				table.insert(nueva, p)
			end
		end
		cachePiezas[mulita] = nueva
		mulita.DescendantAdded:Connect(function()
			cachePiezas[mulita] = nil
		end)
		lista = nueva
	end
	return lista
end

-- Las piezas de la mulita que se aclaran en primera persona.
local cacheAclaradas: { [BasePart]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local function aclaradasDe(mulita: BasePart): { BasePart }
	local lista = cacheAclaradas[mulita]
	if lista == nil then
		local nueva: { BasePart } = {}
		local aspecto = mulita:FindFirstChild("Aspecto")
		if aspecto ~= nil then
			for _, p in aspecto:GetDescendants() do
				if p:IsA("BasePart") and ACLARADAS[p.Name] then
					table.insert(nueva, p)
				end
			end
		end
		cacheAclaradas[mulita] = nueva
		mulita.DescendantAdded:Connect(function()
			cacheAclaradas[mulita] = nil
		end)
		lista = nueva
	end
	return lista
end

-- La mulita que sigue la cámara: la tuya, o la que va primera si miras una
-- carrera sin correr (como en CamaraMulita).
local function mulitaSeguida(): BasePart?
	local fase = EstadoPartida:GetAttribute("Fase")
	local hayCarrera = fase == Nombres.Fases.CuentaRegresiva or fase == Nombres.Fases.Carrera
	-- (Quien practica en el corral sigue viendo su mulita.)
	if hayCarrera and jugador:GetAttribute("Corriendo") ~= true and jugador:GetAttribute("EnPractica") ~= true then
		local primero = EstadoPartida:GetAttribute("Primero")
		local otra = if typeof(primero) == "string" then carpetaMulitas:FindFirstChild(primero) else nil
		if otra ~= nil and otra:IsA("BasePart") then
			return otra
		end
	end
	local mia = carpetaMulitas:FindFirstChild(Mulitas.nombreDe(jugador))
	return if mia ~= nil and mia:IsA("BasePart") then mia else nil
end

RunService:BindToRenderStep("TransparenciaCamara", Enum.RenderPriority.Camera.Value + 2, function()
	local quiero: { [BasePart]: number } = {}

	local seguida = mulitaSeguida()
	if seguida ~= nil and PreferenciasVista.primeraPersona() then
		local conductor = seguida:FindFirstChild("Conductor")
		if conductor ~= nil and conductor:IsA("Model") then
			if PreferenciasVista.mirandoAtras() then
				for _, p in conductor:GetDescendants() do
					if p:IsA("BasePart") then
						quiero[p] = 1
					end
				end
			else
				for _, p in cabezaDe(conductor) do
					quiero[p] = 1
				end
			end
		end
		if not PreferenciasVista.mirandoAtras() then
			for _, p in aclaradasDe(seguida) do
				quiero[p] = Primera.TransparenciaPiezas
			end
		end
	end

	local camara = Workspace.CurrentCamera
	if camara ~= nil then
		local desde = camara.CFrame.Position
		for _, mulita in carpetaMulitas:GetChildren() do
			if mulita == seguida or not mulita:IsA("BasePart") then
				continue
			end
			-- La cámara puede quedar cerca de la mulita o de su carreta (que va
			-- unos 5 studs detrás): se mira la menor de las dos distancias.
			local carreta = mulita.CFrame:PointToWorldSpace(Vector3.new(0, 0, 5))
			local cerca = math.min((mulita.Position - desde).Magnitude, (carreta - desde).Magnitude)
			if cerca < Cercano.Distancia then
				for _, p in piezasDe(mulita) do
					if quiero[p] == nil then
						quiero[p] = Cercano.Transparencia
					end
				end
			end
		end
	end

	-- Devolver lo que ya no hace falta; poner lo nuevo.
	for p, antes in tocadas do
		if quiero[p] == nil then
			p.LocalTransparencyModifier = antes
			tocadas[p] = nil
		end
	end
	for p, valor in quiero do
		if tocadas[p] == nil then
			tocadas[p] = p.LocalTransparencyModifier
		end
		p.LocalTransparencyModifier = valor
	end
end)
