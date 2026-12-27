--!strict
-- VaivenCarreta
-- Mueve la carreta de cada carromula en TU pantalla: va un poco atrasada en
-- las curvas (como un remolque), se inclina, traquetea al correr, cabecea en
-- los saltos, sigue la pendiente del suelo, se tambalea con los golpes, y sus
-- ruedas giran según la velocidad.
-- Solo cambia soldaduras que cuelgan de la caja ("AnimacionCarreta" y el
-- "Giro" de cada rueda, ver ArmarCarreta). Esos cambios quedan en esta
-- computadora: la caja que choca no se mueve, así que el manejo, la velocidad
-- y el control de trampas no cambian.
-- Lo llama ImpactoCarrera en cada cuadro, con lo que ya calculó de la mulita.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionCarreta = require(ReplicatedStorage.Compartido.ConfiguracionCarreta)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local CalidadGrafica = require(script.Parent.CalidadGrafica)

local V = ConfiguracionCarreta.Vaiven
local R = ConfiguracionCarreta.Ruedas

local VaivenCarreta = {}

-- Lo que ImpactoCarrera ya sabe de la mulita en este cuadro.
export type Datos = {
	-- Qué tan rápido gira (radianes por segundo; positivo = a la izquierda).
	giro: number,
	-- Inclinación de la mulita en grados (curvas) y tambaleo por un golpe.
	inclinacion: number,
	tambaleo: number,
	-- Cabeceo de la mulita en grados (en el aire).
	cabeceo: number,
	enAire: boolean,
	-- Escala de los movimientos (más chica con efectos reducidos).
	escala: number,
}

type Estado = {
	soldadura: Weld?,
	ruedas: { { soldadura: Weld, base: CFrame } },
	giro: number,
	inclinacion: number,
	cabeceo: number,
	angulo: number,
	recorrido: number,
}
-- Tabla "débil": cuando una mulita se borra, su estado también.
local estados: { [BasePart]: Estado } = setmetatable({}, { __mode = "k" }) :: any

local rayo = RaycastParams.new()
rayo.FilterType = Enum.RaycastFilterType.Exclude

-- Busca las soldaduras de la carreta (se vuelve a buscar si la carreta se
-- rearmó, por ejemplo al cambiar de skin).
local function buscar(mulita: BasePart, estado: Estado): Weld?
	local s = estado.soldadura
	if s ~= nil and s.Parent ~= nil and s:IsDescendantOf(mulita) then
		return s
	end
	estado.soldadura = nil
	estado.ruedas = {}
	local carreta = mulita:FindFirstChild("Carreta")
	local raiz = carreta and carreta:FindFirstChild("Raiz")
	local soldadura = raiz and raiz:FindFirstChild("AnimacionCarreta")
	if soldadura == nil or not soldadura:IsA("Weld") then
		return nil
	end
	estado.soldadura = soldadura
	local ruedas = carreta and carreta:FindFirstChild("Ruedas")
	if ruedas ~= nil then
		for _, llanta in ruedas:GetChildren() do
			local giro = llanta:FindFirstChild("Giro")
			if giro ~= nil and giro:IsA("Weld") then
				-- La posición de la rueda sin girar (la que puso el servidor).
				table.insert(estado.ruedas, { soldadura = giro, base = CFrame.new(giro.C0.Position) })
			end
		end
	end
	return soldadura
end

local function suavizar(actual: number, buscado: number, dt: number): number
	return actual + (buscado - actual) * (1 - math.exp(-V.Suavizado * dt))
end

function VaivenCarreta.animar(mulita: BasePart, datos: Datos, dt: number)
	local estado = estados[mulita]
	if estado == nil then
		estado = { soldadura = nil, ruedas = {}, giro = 0, inclinacion = 0, cabeceo = 0, angulo = 0, recorrido = 0 }
		estados[mulita] = estado
	end
	-- (Lejos o fuera de cámara ni siquiera llega aquí: ver ImpactoCarrera.)
	local soldadura = buscar(mulita, estado)
	if soldadura == nil then
		return
	end
	local enganche = CFrame.new(ConfiguracionCarreta.Enganche)

	if mulita.Anchored then
		-- Congelada (cuenta regresiva, teletransporte): quieta y derecha.
		soldadura.C0 = enganche
		estado.giro, estado.inclinacion, estado.cabeceo = 0, 0, 0
		return
	end

	local velocidad = mulita.AssemblyLinearVelocity
	local plana = Vector3.new(velocidad.X, 0, velocidad.Z)
	local rapidez = plana.Magnitude

	-- 1. Atrasada en las curvas: si la mulita gira a la izquierda, la carreta
	-- todavía apunta un poco a la derecha (giro negativo sobre Y).
	local giroMax = math.rad(V.GiroMaximo)
	local buscadoGiro = math.clamp(-datos.giro * V.Retraso, -giroMax, giroMax)
	estado.giro = suavizar(estado.giro, buscadoGiro, dt)

	-- 2. Inclinación: copia parte de la de la mulita, más el tambaleo.
	local buscadaInclinacion = datos.inclinacion * V.ProporcionInclinacion + datos.tambaleo * V.ProporcionTambaleo
	estado.inclinacion = suavizar(estado.inclinacion, buscadaInclinacion, dt)

	-- 3. Cabeceo: en el aire, al revés que la mulita; en el suelo, según la
	-- pendiente (se busca el suelo debajo del eje de las ruedas).
	local buscadoCabeceo = 0
	if datos.enAire then
		buscadoCabeceo = datos.cabeceo * V.ProporcionCabeceo
	else
		if #rayo.FilterDescendantsInstances == 0 then
			local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
			if carpeta ~= nil then
				rayo.FilterDescendantsInstances = { carpeta }
			end
		end
		local eje = (mulita.CFrame * enganche * CFrame.new(0, 0, R.Z)).Position
		local suelo = Workspace:Raycast(eje + Vector3.new(0, 2, 0), Vector3.new(0, -V.LargoRayo, 0), rayo)
		if suelo ~= nil then
			local sueloMulita = mulita.Position.Y - mulita.Size.Y / 2
			local sube = suelo.Position.Y - sueloMulita
			-- Atrás más alto (bajada) = la cola de la carreta sube.
			buscadoCabeceo = -math.deg(math.atan2(sube, ConfiguracionCarreta.Enganche.Z + R.Z))
			buscadoCabeceo = math.clamp(buscadoCabeceo, -V.PendienteMaxima, V.PendienteMaxima)
		end
	end
	estado.cabeceo = suavizar(estado.cabeceo, buscadoCabeceo, dt)

	-- 4. Traqueteo: sube y baja un poquito al correr por el suelo.
	local altura = 0
	if not datos.enAire then
		estado.recorrido += rapidez * dt
		altura = math.abs(math.sin(estado.recorrido * V.TraqueteosPorStud * math.pi)) * V.AlturaTraqueteo * math.clamp(rapidez / 20, 0, 1)
	end

	-- Todo gira alrededor del enganche (donde la carreta se une a la mulita).
	-- El cabeceo por la pendiente no se achica con efectos reducidos: es
	-- para que las ruedas sigan tocando el suelo, no un efecto.
	local e = datos.escala
	local cabeceo = if datos.enAire then estado.cabeceo * e else estado.cabeceo
	soldadura.C0 = enganche
		* CFrame.new(0, altura * e, 0)
		* CFrame.Angles(math.rad(cabeceo), estado.giro * e, math.rad(estado.inclinacion * e))

	-- 5. Ruedas: giran lo que avanzan (ángulo = distancia / radio). Hacia
	-- adelante giran en negativo sobre X (la parte de arriba va hacia adelante).
	-- Solo de cerca: de lejos no se ve si giran.
	local camara = Workspace.CurrentCamera
	local distancia = if camara ~= nil then (camara.CFrame.Position - mulita.Position).Magnitude else 0
	if distancia > CalidadGrafica.nivel().DistanciaRuedas then
		return
	end
	local haciaAdelante = if plana:Dot(mulita.CFrame.LookVector) >= 0 then 1 else -1
	estado.angulo = (estado.angulo + haciaAdelante * rapidez * dt / R.Radio) % (2 * math.pi)
	for _, rueda in estado.ruedas do
		rueda.soldadura.C0 = rueda.base * CFrame.Angles(-estado.angulo, 0, 0)
	end
end

return VaivenCarreta
