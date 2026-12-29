--!strict
-- ConductorMulita
-- Pone un conductor sentado en la carreta de cada carromula:
--   - jugadores: SU avatar de Roblox (ropa, accesorios, cara), escalado a un
--     mismo alto para que cualquier avatar (chico, grande, ancho) quepa en el
--     asiento y no tape la vista;
--   - IA: un personaje R15 propio de cada una (ConfiguracionPersonajesIA),
--     armado una sola vez de fondo al arrancar el servidor y copiado en cada
--     carrera;
--   - mientras algo carga, o si falla: un conductor simple hecho de piezas,
--     con sombrero.
-- El conductor no pesa, no choca y los rayos no lo ven: la física sigue
-- siendo la de la caja de la mulita. La pose sentada la pone cada computadora
-- (ver ConductoresSentados), porque las poses de las articulaciones no viajan
-- por la red.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCarreta = require(ReplicatedStorage.Compartido.ConfiguracionCarreta)
local ConfiguracionPersonajesIA = require(ReplicatedStorage.Compartido.ConfiguracionPersonajesIA)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local ArmarCarreta = require(script.Parent.ArmarCarreta)
local Pilotos = require(script.Parent.Pilotos)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local Conductor = ConfiguracionCarreta.Conductor

local ConductorMulita = {}

-- Un avatar armado por jugador (UserId), listo para copiar: pedirlo a Roblox
-- tarda, y la mulita se vuelve a crear al caerse del mapa.
local avataresListos: { [number]: Model? } = {}
-- Pedidos en curso, para no pedir dos veces el mismo avatar a la vez.
local pidiendo: { [number]: boolean } = {}
-- Los personajes de la IA ya armados, por nombre (se copian en cada carrera).
local personajesListos: { [string]: Model } = {}

-- Deja una pieza sin peso, sin choque y sin que la vean los rayos.
local function soloAspecto(p: BasePart)
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	-- El Humanoid de un avatar vuelve a prender CanCollide en el torso (visto
	-- en Studio: UpperTorso y LowerTorso chocaban detrás de la caja). El grupo
	-- Adornos no choca con nada, lo prenda quien lo prenda.
	p.CollisionGroup = Nombres.GruposChoque.Adornos
	-- La caja de la mulita debe seguir siendo la pieza principal del conjunto.
	p.RootPriority = -127
end

-- ── Avatares (jugadores e IA) ────────────────────────────────────────────────

-- Deja listo para sentarse un modelo R15 recién armado: sin que el Humanoid
-- haga nada, escalado al alto de todos, sin peso ni choque. Devuelve nil (y
-- lo borra) si le falta alguna pieza que hace falta para sentarlo.
local function prepararAvatar(avatar: Model): Model?
	local humanoide = avatar:FindFirstChildOfClass("Humanoid")
	local raiz = avatar:FindFirstChild("HumanoidRootPart")
	local cabeza = avatar:FindFirstChild("Head")
	local pie = avatar:FindFirstChild("LeftFoot")
	local torso = avatar:FindFirstChild("LowerTorso")
	local muslo = avatar:FindFirstChild("LeftUpperLeg")
	if humanoide == nil or raiz == nil or not raiz:IsA("BasePart") or cabeza == nil or not cabeza:IsA("BasePart")
		or pie == nil or not pie:IsA("BasePart") or torso == nil or not torso:IsA("BasePart")
		or muslo == nil or not muslo:IsA("BasePart") then
		avatar:Destroy()
		return nil
	end

	-- Que el Humanoid no haga nada: no maneja, no se cae, no muestra nombre
	-- ni vida. Queda solo para que se vea la ropa.
	humanoide.EvaluateStateMachine = false
	humanoide.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoide.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoide.RequiresNeck = false
	humanoide.BreakJointsOnDeath = false
	-- Sin animador ni scripts: la pose la pone ConductoresSentados.
	for _, cosa in avatar:GetDescendants() do
		if cosa:IsA("Animator") or cosa:IsA("LuaSourceContainer") then
			cosa:Destroy()
		end
	end

	-- Escala: alto de los pies a la cabeza (sin sombreros) llevado a AltoAvatar.
	local alto = (cabeza.Position.Y + cabeza.Size.Y / 2) - (pie.Position.Y - pie.Size.Y / 2)
	if alto > 0 then
		avatar:ScaleTo(avatar:GetScale() * Conductor.AltoAvatar / alto)
	end
	for _, cosa in avatar:GetDescendants() do
		if cosa:IsA("BasePart") then
			soloAspecto(cosa)
		end
	end
	avatar.PrimaryPart = raiz
	-- Cuánto sube la pieza principal desde la tabla del asiento: de las
	-- caderas (abajo del torso) a la raíz, más medio muslo (el muslo queda
	-- acostado sobre la tabla).
	local caderas = torso.Position.Y - torso.Size.Y / 2
	avatar:SetAttribute("AlturaSentado", raiz.Position.Y - caderas + muslo.Size.Z / 2)
	avatar:SetAttribute("Avatar", true)
	avatar.Name = "Conductor"
	return avatar
end

-- Arma un modelo R15 a partir de una descripción (ropa, cuerpo, accesorios)
-- y lo prepara. Devuelve nil si Roblox no lo pudo dar (sin internet, una
-- pieza que no existe…). "quien" solo sirve para el aviso.
local function armarDesdeDescripcion(obtenerDescripcion: () -> HumanoidDescription, quien: string): Model?
	local ok, modelo = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(obtenerDescripcion(), Enum.HumanoidRigType.R15)
	end)
	if not ok or modelo == nil then
		warn("No se pudo armar el conductor de " .. quien .. ": " .. tostring(modelo))
		return nil
	end
	return prepararAvatar(modelo :: Model)
end

-- El avatar de un jugador (jugador de prueba de Studio: no tiene).
local function armarAvatar(userId: number): Model?
	return armarDesdeDescripcion(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(userId)
	end, "UserId " .. userId)
end

-- El personaje de una IA, con su ropa de ConfiguracionPersonajesIA.
local function armarPersonaje(nombre: string, datos: ConfiguracionPersonajesIA.Personaje): Model?
	return armarDesdeDescripcion(function()
		local d = Instance.new("HumanoidDescription")
		d.Shirt = datos.Camisa
		d.Pants = datos.Pantalon
		d.HairAccessory = if datos.Pelo > 0 then tostring(datos.Pelo) else ""
		d.HatAccessory = if datos.Sombrero > 0 then tostring(datos.Sombrero) else ""
		d.HeadColor = datos.Piel
		d.TorsoColor = if datos.Camisa > 0 then datos.Piel else datos.ColorRemera
		d.LeftArmColor = datos.Piel
		d.RightArmColor = datos.Piel
		d.LeftLegColor = datos.Piel
		d.RightLegColor = datos.Piel
		return d
	end, nombre)
end

-- ── Conductor simple (IA) ────────────────────────────────────────────────────

-- Ya armado sentado: torso, cabeza con sombrero, brazos hacia adelante, muslos
-- sobre el asiento y piernas colgando. Las manos se llaman como las de un
-- avatar (LeftHand, RightHand) para atar las riendas igual.
local function conductorSimple(numero: number): Model
	local modelo = Instance.new("Model")
	modelo.Name = "Conductor"
	local camisa = Conductor.CamisasIA[(numero - 1) % #Conductor.CamisasIA + 1]
	local piel = Conductor.PielIA
	local pantalon = Color3.fromRGB(50, 60, 90)

	local raiz = Instance.new("Part")
	raiz.Name = "Raiz"
	raiz.Size = Vector3.new(0.2, 0.2, 0.2)
	raiz.Transparency = 1
	raiz.CFrame = CFrame.new()
	soloAspecto(raiz)
	raiz.Parent = modelo
	modelo.PrimaryPart = raiz

	-- La raíz está a la altura de las caderas.
	local function parte(nombre: string, tamano: Vector3, cf: CFrame, color: Color3, forma: Enum.PartType?): BasePart
		local p = Instance.new("Part")
		p.Name = nombre
		p.Size = tamano
		p.Shape = forma or Enum.PartType.Block
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = cf
		p.CastShadow = tamano.Magnitude > ConfiguracionCarreta.TamanoSombra
		soloAspecto(p)
		local union = Instance.new("WeldConstraint")
		union.Part0 = raiz
		union.Part1 = p
		union.Parent = p
		p.Parent = modelo
		return p
	end
	local alto = Conductor.AltoAvatar / 4.4
	parte("Torso", Vector3.new(1.2, 1.4, 0.7) * alto, CFrame.new(0, 0.75 * alto, 0), camisa)
	local cabeza = parte("Head", Vector3.new(1, 1, 1) * alto, CFrame.new(0, 1.95 * alto, 0), piel, Enum.PartType.Ball)
	local ala = parte("Ala", Vector3.new(0.12, 1.9, 1.9) * alto, CFrame.new(0, 2.35 * alto, 0) * CFrame.Angles(0, 0, math.rad(90)), Conductor.SombreroIA, Enum.PartType.Cylinder)
	local copa = parte("Copa", Vector3.new(0.55, 1, 1) * alto, CFrame.new(0, 2.6 * alto, 0) * CFrame.Angles(0, 0, math.rad(90)), Conductor.SombreroIA, Enum.PartType.Cylinder)
	-- El sombrero va con una articulación ("Sombrero", un Motor6D de la cabeza
	-- al ala): así salta en cada pantalla con su Transform (AnimacionMulita).
	-- La copa va pegada al ala.
	for _, union in ala:GetChildren() do
		if union:IsA("WeldConstraint") then
			union:Destroy()
		end
	end
	for _, union in copa:GetChildren() do
		if union:IsA("WeldConstraint") then
			union.Part0 = ala
		end
	end
	local sombrero = Instance.new("Motor6D")
	sombrero.Name = "Sombrero"
	sombrero.Part0 = cabeza
	sombrero.Part1 = ala
	sombrero.C0 = cabeza.CFrame:ToObjectSpace(ala.CFrame)
	sombrero.Parent = ala
	for _, lado in { -1, 1 } do
		local x = 0.75 * lado * alto
		-- Brazo hacia adelante y abajo, con la mano al final.
		parte("Brazo", Vector3.new(0.35, 0.35, 1.1) * alto, CFrame.new(x, 1.0 * alto, -0.45 * alto) * CFrame.Angles(math.rad(-25), 0, 0), camisa)
		parte(if lado < 0 then "LeftHand" else "RightHand", Vector3.new(0.35, 0.35, 0.35) * alto,
			CFrame.new(x * 0.85, 0.75 * alto, -1.0 * alto), piel, Enum.PartType.Ball)
		-- Muslo acostado sobre el asiento y pierna colgando.
		local xp = 0.3 * lado * alto
		parte("Muslo", Vector3.new(0.45, 0.45, 1.1) * alto, CFrame.new(xp, 0, -0.45 * alto), pantalon)
		parte("Pierna", Vector3.new(0.4, 1.1, 0.4) * alto, CFrame.new(xp, -0.5 * alto, -0.95 * alto), pantalon)
	end
	-- La raíz está en las caderas, a la altura del centro del muslo.
	modelo:SetAttribute("AlturaSentado", 0.45 / 2 * alto)
	return modelo
end

-- ── Poner el conductor ───────────────────────────────────────────────────────

local function poner(mulita: BasePart, conductor: Model)
	local viejo = mulita:FindFirstChild("Conductor")
	if viejo ~= nil then
		viejo:Destroy()
	end
	conductor.Parent = mulita
	ArmarCarreta.sentar(mulita)
end

local function alCrearMulita(piloto: Piloto, mulita: BasePart)
	local jugador = piloto.jugador
	if jugador == nil then
		-- El nombre del piloto es "Pocha (IA)": el personaje es "Pocha".
		local nombreCorto = string.gsub(piloto.nombre, " %(IA%)$", "")
		local personaje: Model? = personajesListos[nombreCorto]
		if personaje ~= nil then
			poner(mulita, personaje:Clone())
			return
		end
		-- Todavía no está (o no se pudo armar): el de piezas. "IA_3" → 3:
		-- cada IA tiene siempre la misma camisa.
		local numero = tonumber(string.match(piloto.id, "%d+")) or 1
		poner(mulita, conductorSimple(numero))
		return
	end
	local userId = jugador.UserId
	local listo = avataresListos[userId]
	if listo ~= nil then
		poner(mulita, listo:Clone())
		return
	end
	-- Mientras llega el avatar, uno simple (así nunca va vacío).
	poner(mulita, conductorSimple(1))
	if pidiendo[userId] then
		return
	end
	pidiendo[userId] = true
	task.spawn(function()
		local avatar = if userId > 0 then armarAvatar(userId) else nil
		pidiendo[userId] = nil
		if avatar == nil then
			return
		end
		avataresListos[userId] = avatar
		-- La mulita actual del jugador (pudo cambiar mientras esperábamos).
		local actual = ServicioMulitas.obtener(piloto)
		if actual ~= nil and Pilotos.existe(piloto) then
			poner(actual, avatar:Clone())
		end
	end)
end

function ConductorMulita.iniciar()
	ServicioMulitas.alCrearMulita(alCrearMulita)
	-- Los personajes de la IA se arman una vez, de a uno y de fondo: así la
	-- primera carrera no espera, y cada carrera solo los copia.
	task.spawn(function()
		for nombre, datos in ConfiguracionPersonajesIA.Personajes do
			local modelo = armarPersonaje(nombre, datos)
			if modelo ~= nil then
				personajesListos[nombre] = modelo
			end
			task.wait(ConfiguracionPersonajesIA.EsperaEntrePersonajes)
		end
	end)
	Players.PlayerRemoving:Connect(function(jugador: Player)
		local listo = avataresListos[jugador.UserId]
		if listo ~= nil then
			listo:Destroy()
			avataresListos[jugador.UserId] = nil
		end
	end)
end

return ConductorMulita
