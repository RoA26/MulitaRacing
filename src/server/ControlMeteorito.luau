--!strict
-- ControlMeteorito
-- El meteorito: un evento al azar, como mucho uno por carrera y nunca durante
-- un duelo (ver ConfiguracionEventos.Meteorito).
--   1. Llegado su momento, apunta a donde va a estar un corredor al azar
--      dentro de Aviso segundos, siguiendo la línea central de la pista (en
--      línea recta caía fuera del camino en las curvas).
--   2. Pone en el piso un círculo y una sombra (los ven todos; cada pantalla
--      dibuja la roca que cae, ver EfectosEventos).
--   3. Al caer, todos los que estén adentro del círculo salen volando (es un
--      golpe: la gorra y el caldero lo paran, y después hay protección).
--   4. Queda un cráter con borde de tierra que sirve de rampa, y al rato se va.
-- Todo lo decide el servidor. Las cuentas están en ReglasMeteorito (con pruebas).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionEventos = require(ReplicatedStorage.Compartido.ConfiguracionEventos)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local RutaPista = require(ReplicatedStorage.Compartido.RutaPista)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ControlDuelo = require(script.Parent.ControlDuelo)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local ReglasMeteorito = require(ReplicatedStorage.Compartido.ReglasMeteorito)
local ReglasPoderes = require(script.Parent.ReglasPoderes)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local M = ConfiguracionEventos.Meteorito
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

local ControlMeteorito = {}

local azar = Random.new()
local function aleatorio(): number
	return azar:NextNumber()
end

-- Todo lo del meteorito vive en esta carpeta (fácil de borrar al terminar).
local carpeta = Instance.new("Folder")
carpeta.Name = "Meteorito"
carpeta.Parent = Workspace

-- El de esta carrera: en qué parte cae y si ya cayó (o está cayendo).
local momento = 0.5
local yaCayo = false
-- Cuándo se puede volver a intentar (si no se encontró dónde apuntar).
local proximoIntento = 0
-- Hasta cuándo dura el último duelo visto (para esperar un rato después).
local finUltimoDuelo = -math.huge
-- Para no confundir el meteorito de una carrera vieja con la nueva.
local turno = 0

local function enCarrera(): boolean
	return EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera
end

local function hayDuelo(ahora: number): boolean
	local lento = EstadoPartida:GetAttribute("LentoHasta")
	if ControlDuelo.enCurso() or (typeof(lento) == "number" and ahora < lento) then
		finUltimoDuelo = ahora
		return true
	end
	return ahora < finUltimoDuelo + M.EsperaTrasDuelo
end

-- Para el rayo que busca el piso: ve la pista, no las mulitas ni los efectos.
local rayoPiso = RaycastParams.new()
rayoPiso.FilterType = Enum.RaycastFilterType.Exclude

local function piso(x: number, y: number, z: number): RaycastResult?
	local excluir: { Instance } = { carpeta }
	for _, nombre in { Mulitas.NombreCarpeta, "CajasPoder", "EfectosPoder" } do
		local otra = Workspace:FindFirstChild(nombre)
		if otra ~= nil then
			table.insert(excluir, otra)
		end
	end
	rayoPiso.FilterDescendantsInstances = excluir
	return Workspace:Raycast(Vector3.new(x, y + 30, z), Vector3.new(0, -90, 0), rayoPiso)
end

-- Una pieza que no choca ni la ven los rayos (círculo, sombra, fondo).
local function adorno(nombre: string, tamano: Vector3, color: Color3, transparencia: number): Part
	local pieza = Instance.new("Part")
	pieza.Name = nombre
	pieza.Shape = Enum.PartType.Cylinder
	pieza.Size = tamano
	pieza.Color = color
	pieza.Material = Enum.Material.SmoothPlastic
	pieza.Transparency = transparencia
	pieza.Anchored = true
	pieza.CanCollide = false
	pieza.CanQuery = false
	pieza.CanTouch = false
	pieza.CastShadow = false
	return pieza
end

-- Un disco acostado en el piso (el cilindro de Roblox está "de costado": su
-- largo va en X; girándolo 90 grados queda plano).
local function acostado(centro: Vector3): CFrame
	return CFrame.new(centro) * CFrame.Angles(0, 0, math.rad(90))
end

-- ── El cráter ────────────────────────────────────────────────────────────────
-- Un borde redondo hecho de tramos. Cada tramo son dos cuñas espalda con
-- espalda: una sube desde afuera y la otra baja hacia adentro. Así se puede
-- saltar desde cualquier lado y nadie queda encerrado. (Una cuña de Roblox es
-- alta en su +Z y baja en su -Z.)
local function crater(centro: Vector3): BasePart
	local modelo = Instance.new("Model")
	modelo.Name = "Crater"
	-- Persistente: con el streaming de Roblox, cada pantalla recibe solo lo
	-- que tiene cerca, y el cráter (y el aviso) tienen que llegar a todas
	-- antes que el aviso de que cayó.
	modelo.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local fondo = adorno("Fondo", Vector3.new(0.2, M.RadioCrater * 2, M.RadioCrater * 2), M.ColorFondo, 0)
	fondo.CFrame = acostado(centro + Vector3.new(0, 0.1, 0))
	fondo.Parent = modelo
	local medio = M.AnchoBorde / 2
	local largo = 2 * math.pi * M.RadioCrater / M.Tramos + 1
	for i = 1, M.Tramos do
		local angulo = (i - 0.5) * 2 * math.pi / M.Tramos
		local afuera = Vector3.new(math.cos(angulo), 0, math.sin(angulo))
		for _, lado in { 1, -1 } do
			local cuna = Instance.new("WedgePart")
			cuna.Name = if lado == 1 then "RampaAfuera" else "RampaAdentro"
			cuna.Size = Vector3.new(largo, M.AltoBorde, medio)
			cuna.Color = M.ColorCrater
			cuna.Material = Enum.Material.Ground
			cuna.Anchored = true
			cuna.CastShadow = false
			local centroCuna = centro + afuera * (M.RadioCrater + lado * medio / 2) + Vector3.new(0, M.AltoBorde / 2, 0)
			-- La de afuera mira hacia afuera (su +Z, lo alto, queda hacia el
			-- borde); la de adentro, hacia adentro.
			cuna.CFrame = CFrame.lookAt(centroCuna, centroCuna + afuera * lado)
			cuna.Parent = modelo
		end
	end
	modelo.Parent = carpeta
	-- Al rato se va: deja de chocar y se desvanece. (Si antes termina la
	-- carrera, alCambiarFase ya lo borró: Parent queda en nil.)
	task.delay(M.DuracionCrater, function()
		if modelo.Parent == nil then
			return
		end
		local info = TweenInfo.new(M.Desaparecer)
		for _, pieza in modelo:GetChildren() do
			if pieza:IsA("BasePart") then
				pieza.CanCollide = false
				TweenService:Create(pieza, info, { Transparency = 1 }):Play()
			end
		end
		task.delay(M.Desaparecer, function()
			modelo:Destroy()
		end)
	end)
	return fondo
end

-- ── La caída ────────────────────────────────────────────────────────────────
local function caer(centro: Vector3, aviso: Model)
	aviso:Destroy()
	local ahora = Reloj.ahora()
	if not enCarrera() or hayDuelo(ahora) then
		-- Empezó un duelo mientras caía: no cae (se intenta de nuevo después).
		yaCayo = false
		return
	end
	-- Primero el cráter y el aviso a los clientes (sonido y sacudida), después
	-- los golpes.
	local fondo = crater(centro)
	-- (También va el centro: si la pieza no llegó, la pantalla igual sabe dónde.)
	AvisoEfecto:FireAllClients("Meteorito", fondo, centro)
	for _, piloto in Pilotos.lista() do
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita == nil or mulita.Anchored then
			continue
		end
		local d = mulita.Position - centro
		if ReglasMeteorito.alcanza(d.X, d.Y, d.Z, M.Radio, M.Alto) then
			local v = mulita.AssemblyLinearVelocity
			local gx, gy, gz = ReglasPoderes.golpe(v.X, v.Z, M.Frenado, M.Arriba)
			if ServicioMulitas.aplicarImpulso(piloto, Vector3.new(gx, gy, gz), M.SinControl) then
				RegistroVelocidad.anotar(piloto, "lo alcanzó el meteorito")
			end
		end
	end
end

-- La línea central de la pista que se corre (x y z de cada punto, en orden).
local function rutaActual(): ({ number }, { number })
	local xs, zs = {}, {}
	local nombre = EstadoPartida:GetAttribute("Pista")
	for _, pista in ConfiguracionPista.Pistas do
		if pista.Nombre == nombre then
			for _, punto in pista.Puntos do
				table.insert(xs, pista.Origen.X + punto.X)
				table.insert(zs, pista.Origen.Z + punto.Z)
			end
		end
	end
	return xs, zs
end

-- Elige a quién apuntar y pone el aviso. Devuelve si pudo.
local function lanzar(preferido: Player?): boolean
	local candidatos: { BasePart } = {}
	for _, corredor in SeguimientoCarrera.lista() do
		local mulita = ServicioMulitas.obtener(corredor.piloto)
		if corredor.terminado or mulita == nil or mulita.Anchored then
			continue
		end
		if preferido ~= nil and corredor.piloto.jugador == preferido then
			candidatos = { mulita }
			break
		end
		table.insert(candidatos, mulita)
	end
	-- Probamos en orden al azar hasta encontrar dónde hay piso.
	local xs, zs = rutaActual()
	while #candidatos > 0 do
		local mulita = table.remove(candidatos, azar:NextInteger(1, #candidatos)) :: BasePart
		local v = mulita.AssemblyLinearVelocity
		local rapidez = Vector3.new(v.X, 0, v.Z).Magnitude
		local x, z = RutaPista.objetivo(xs, zs, mulita.Position.X, mulita.Position.Z, rapidez * M.Aviso)
		local golpe = piso(x, mulita.Position.Y, z)
		if golpe ~= nil and golpe.Normal.Y > 0.8 then
			local centro = golpe.Position
			-- El aviso: la sombra (que se oscurece) y el círculo rojo. CaeEn
			-- es la hora de la caída: cada pantalla dibuja la roca bajando.
			local aviso = Instance.new("Model")
			aviso.Name = "Aviso"
			aviso.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			aviso:SetAttribute("CaeEn", Reloj.ahora() + M.Aviso)
			local circulo = adorno("Circulo", Vector3.new(0.15, M.Radio * 2, M.Radio * 2), M.ColorCirculo, 0.55)
			circulo.CFrame = acostado(centro + Vector3.new(0, 0.15, 0))
			circulo.Parent = aviso
			local sombra = adorno("Sombra", Vector3.new(0.2, M.Radio * 1.2, M.Radio * 1.2), M.ColorSombra, 0.8)
			sombra.CFrame = acostado(centro + Vector3.new(0, 0.25, 0))
			sombra.Parent = aviso
			aviso.Parent = carpeta
			AvisoEfecto:FireAllClients("MeteoritoAviso", circulo, centro)
			yaCayo = true
			local miTurno = turno
			task.delay(M.Aviso, function()
				if miTurno == turno and aviso.Parent ~= nil then
					caer(centro, aviso)
				end
			end)
			return true
		end
	end
	return false
end

local function alPasarCuadro()
	local ahora = Reloj.ahora()
	if not enCarrera() then
		return
	end
	local duelo = hayDuelo(ahora)
	if yaCayo or ahora < proximoIntento then
		return
	end
	local primero = 0
	for _, corredor in SeguimientoCarrera.lista() do
		primero = math.max(primero, SeguimientoCarrera.fraccion(corredor))
	end
	if ReglasMeteorito.puedeCaer(yaCayo, primero, momento, duelo) and not lanzar(nil) then
		-- No hubo dónde (todos en el aire o en un hueco): en un segundo otra vez.
		proximoIntento = ahora + 1
	end
end

-- Al cambiar de fase: se borra todo y la carrera nueva elige su momento.
local function alCambiarFase()
	turno += 1
	carpeta:ClearAllChildren()
	momento = ReglasMeteorito.momento(M.DesdeFraccion, M.HastaFraccion, aleatorio)
	yaCayo = false
	proximoIntento = 0
	finUltimoDuelo = -math.huge
end

-- Solo en Studio, para probar: el atributo PruebaMeteorito de EstadoPartida
-- hace caer el meteorito ya ("Jugador": sobre el primer jugador; cualquier
-- otro valor: sobre un corredor al azar). En el juego publicado no hace nada.
local function alPedirPrueba()
	local que = EstadoPartida:GetAttribute("PruebaMeteorito")
	if que == nil then
		return
	end
	EstadoPartida:SetAttribute("PruebaMeteorito", nil)
	if not enCarrera() or hayDuelo(Reloj.ahora()) then
		return
	end
	local jugador = if que == "Jugador" then game:GetService("Players"):GetPlayers()[1] else nil
	lanzar(jugador)
end

function ControlMeteorito.iniciar()
	if not M.Activado then
		return
	end
	alCambiarFase()
	RunService.Heartbeat:Connect(alPasarCuadro)
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
	if RunService:IsStudio() then
		EstadoPartida:GetAttributeChangedSignal("PruebaMeteorito"):Connect(alPedirPrueba)
	end
end

return ControlMeteorito
