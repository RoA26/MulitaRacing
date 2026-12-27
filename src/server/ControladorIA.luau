--!strict
-- ControladorIA
-- Crea las mulitas de IA que llenan los lugares vacíos de la carrera y las
-- maneja en cada cuadro.
-- Cómo maneja una IA: sigue la línea central de la pista (los puntos con los que
-- se construyó), apuntando al próximo punto con un pequeño desvío al azar. Las
-- decisiones (cuánto girar, si acelerar, si galopar y cuándo confirmar) vienen
-- de ReglasIA; la física es la misma de los jugadores (ManejoArcade) y el galope
-- pasa por las mismas reglas del servidor (ControlGalope).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionIA = require(ReplicatedStorage.Compartido.ConfiguracionIA)
local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ConfiguracionMulitas = require(ReplicatedStorage.Compartido.ConfiguracionMulitas)
local ManejoArcade = require(ReplicatedStorage.Compartido.ManejoArcade)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ControlGalope = require(script.Parent.ControlGalope)
local ControlPoderes = require(script.Parent.ControlPoderes)
local EleccionMulitas = require(script.Parent.EleccionMulitas)
local Pilotos = require(script.Parent.Pilotos)
local ReglasEstamina = require(script.Parent.ReglasEstamina)
local ReglasCopa = require(script.Parent.ReglasCopa)
local ReglasIA = require(script.Parent.ReglasIA)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local Galope = ConfiguracionMulita.Galope

local ControladorIA = {}

-- Lo que cada IA recuerda entre cuadros.
type EstadoIA = {
	dificultad: ReglasIA.Dificultad,
	manejo: ManejoArcade.Estado,
	-- La pieza que maneja ahora (si cambia, la mulita se recreó).
	mulita: BasePart?,
	parametrosRayo: RaycastParams,
	-- Índice del punto de la línea central al que apunta.
	indice: number,
	-- Desvío lateral (studs) para el tramo actual.
	desvio: number,
	-- Estuvo anclada (teletransporte): al soltarla hay que buscar dónde está.
	recalcular: boolean,
	-- Hora a la que confirmará el galope en curso (nil = no hay galope abierto).
	confirmarEn: number?,
	-- Hora a la que usará el poder que tiene (nil = no tiene, o aún no decidió).
	usarPoderEn: number?,
}

-- La pista de la carrera actual (la define Partida en cada largada).
local datos: ConstruirPista.DatosPista? = nil
local estados: { [Piloto]: EstadoIA } = {}
-- Cuenta de IA creadas, para que cada una tenga un id distinto ("IA_7").
local creadas = 0

-- Random de Roblox con una función que devuelve un número entre 0 y 1, como
-- piden las ReglasIA.
local azar = Random.new()
local function aleatorio(): number
	return azar:NextNumber()
end

-- La línea central de la pista actual (vacía si todavía no hay pista).
local function centro(): { Vector3 }
	local d = datos
	return if d ~= nil then d.centro else {}
end

-- Punto i de la línea central, dando la vuelta (el punto n+1 es el 1).
local function punto(i: number): Vector3
	local puntos = centro()
	return puntos[((i - 1) % #puntos) + 1]
end

-- El próximo punto adelante de una posición: busca el tramo (i → i+1) más
-- cercano y devuelve i+1. Se usa al largar y después de cada reaparición.
local function indiceAdelante(posicion: Vector3): number
	local mejor, mejorDistancia = 1, math.huge
	for i = 1, #centro() do
		local a, b = punto(i), punto(i + 1)
		local tramo = b - a
		local fraccion = math.clamp((posicion - a):Dot(tramo) / tramo:Dot(tramo), 0, 1)
		local distancia = (a + tramo * fraccion - posicion).Magnitude
		if distancia < mejorDistancia then
			mejor, mejorDistancia = i + 1, distancia
		end
	end
	return mejor
end

-- Hacia dónde apunta: el punto actual corrido de costado según el desvío.
local function objetivoDe(estado: EstadoIA): Vector3
	local destino = punto(estado.indice)
	local tramo = destino - punto(estado.indice - 1)
	local derecha = Vector3.new(-tramo.Z, 0, tramo.X).Unit
	return destino + derecha * estado.desvio
end

local function avanzarPunto(estado: EstadoIA)
	estado.indice += 1
	estado.desvio = ReglasIA.desvioLateral(estado.dificultad, aleatorio)
end

-- ¿Le alcanza para galopar ahora? Lee lo que ControlGalope publica en la mulita
-- (como hace la pantalla de un jugador).
local function puedeGalopar(mulita: BasePart, ahora: number): boolean
	local estamina = mulita:GetAttribute("Estamina")
	local esperaHasta = mulita:GetAttribute("EsperaHasta")
	local enTurbo = Mulitas.turboActivo(mulita)
	return typeof(estamina) == "number"
		and ReglasEstamina.alcanza(estamina, ConfiguracionMulita.Estamina)
		and (typeof(esperaHasta) ~= "number" or ahora >= esperaHasta)
		and not enTurbo
end

local function manejar(piloto: Piloto, estado: EstadoIA, dt: number)
	local mulita = ServicioMulitas.obtener(piloto)
	-- Sin pista definida todavía, no hay a dónde ir.
	if mulita == nil or #centro() < 2 then
		return
	end
	local orientador = mulita:FindFirstChild("Orientador")
	if orientador == nil or not orientador:IsA("AlignOrientation") then
		return
	end
	if mulita ~= estado.mulita then
		-- Mulita nueva: el rayo del suelo debe ignorarla a ella.
		estado.mulita = mulita
		estado.parametrosRayo.FilterDescendantsInstances = { mulita }
		estado.recalcular = true
	end

	local entradas: ManejoArcade.Entradas = { acelerar = false, frenar = false, giro = 0 }
	if mulita.Anchored then
		-- Congelada o teletransportándose: al soltarla, buscar dónde quedó.
		estado.recalcular = true
		estado.confirmarEn = nil
		ManejoArcade.paso(estado.manejo, mulita, orientador, entradas, dt, estado.parametrosRayo)
		return
	end
	if estado.recalcular then
		estado.recalcular = false
		estado.indice = indiceAdelante(mulita.Position)
	end

	-- ¿Llegó cerca del punto? Pasa al siguiente.
	local posicion = mulita.Position
	local objetivo = objetivoDe(estado)
	local hacia = Vector3.new(objetivo.X - posicion.X, 0, objetivo.Z - posicion.Z)
	if hacia.Magnitude < estado.dificultad.DistanciaCambioPunto then
		avanzarPunto(estado)
		objetivo = objetivoDe(estado)
		hacia = Vector3.new(objetivo.X - posicion.X, 0, objetivo.Z - posicion.Z)
	end

	local deseado = ReglasIA.anguloDe(hacia.X, hacia.Z)
	entradas.giro = ReglasIA.giroHacia(estado.manejo.rumbo, deseado, estado.dificultad.GananciaGiro)
	local velocidad = mulita.AssemblyLinearVelocity
	local rapidez = Vector3.new(velocidad.X, 0, velocidad.Z).Magnitude
	entradas.acelerar = ReglasIA.acelera(
		estado.manejo.rumbo,
		deseado,
		estado.dificultad,
		rapidez,
		ConfiguracionMulita.Manejo.VelocidadParaGiroCompleto
	)

	-- Galope: primero, confirmar el que está abierto cuando toca.
	local ahora = Reloj.ahora()
	local confirmarEn = estado.confirmarEn
	if confirmarEn ~= nil then
		if ahora >= confirmarEn then
			estado.confirmarEn = nil
			ControlGalope.confirmar(piloto)
		end
	else
		local diferencia = math.abs(ReglasIA.normalizarAngulo(deseado - estado.manejo.rumbo))
		local enRecta = hacia.Magnitude >= ConfiguracionIA.DistanciaMinimaRecta
			and diferencia <= math.rad(ConfiguracionIA.AnguloMaximoRecta)
		if ReglasIA.quiereGalopar(enRecta, puedeGalopar(mulita, ahora), dt, estado.dificultad, aleatorio) then
			ControlGalope.empezar(piloto)
			local espera = ReglasIA.esperaConfirmacion(
				estado.dificultad,
				Galope.DuracionAnillo,
				Galope.TiempoMinimoConfirmacion,
				aleatorio
			)
			-- math.huge = "se olvidó": no confirma y el servidor lo da por perdido.
			if espera ~= math.huge then
				estado.confirmarEn = ahora + espera
			end
		end
	end

	-- Poderes: al recoger uno, decide cuándo usarlo; cuando llega la hora, lo usa.
	if ControlPoderes.poderDe(piloto) == nil then
		estado.usarPoderEn = nil
	else
		local usarEn = estado.usarPoderEn
		if usarEn == nil then
			estado.usarPoderEn = ahora + ReglasIA.esperaPoder(estado.dificultad, aleatorio)
		elseif ahora >= usarEn then
			estado.usarPoderEn = nil
			ControlPoderes.usar(piloto)
		end
	end

	ManejoArcade.paso(estado.manejo, mulita, orientador, entradas, dt, estado.parametrosRayo)
end

-- Los nombres de las IA en un orden al azar. Partida pide uno nuevo en cada
-- carrera suelta: así ningún nombre tiene siempre la misma dificultad y el
-- mismo lugar en la parrilla. (En una copa, las IA quedan fijas: ver
-- ReglasCopa.alineacionPara.)
function ControladorIA.nombresMezclados(): { string }
	return ReglasIA.mezclar(ConfiguracionIA.Nombres, aleatorio)
end

-- Crea un piloto de IA por cada entrada de la alineación (nombre y
-- dificultad), cada uno con su mulita, y los devuelve en el mismo orden.
function ControladorIA.crear(alineacion: { ReglasCopa.EntradaIA }): { Piloto }
	local nuevos: { Piloto } = {}
	for _, entrada in alineacion do
		creadas += 1
		local nombreDificultad = entrada.dificultad
		local dificultad = ConfiguracionIA.Dificultades[nombreDificultad]
		if dificultad == nil then
			warn("ConfiguracionIA: dificultad desconocida " .. tostring(nombreDificultad) .. "; uso Normal")
			nombreDificultad = "Normal"
			dificultad = ConfiguracionIA.Dificultades.Normal
		end
		local nombreCorto = entrada.nombre
		local nombre = nombreCorto .. " (IA)"
		-- Su personalidad (por el nombre) cambia un poco la dificultad.
		dificultad = ReglasIA.conPersonalidad(dificultad, ConfiguracionIA.Personalidades[nombreCorto])
		local rayo = RaycastParams.new()
		rayo.FilterType = Enum.RaycastFilterType.Exclude
		-- Al crear el piloto, ServicioMulitas ya le arma la mulita. El estado se
		-- guarda enseguida, en el mismo cuadro, antes de que la IA maneje.
		local piloto = Pilotos.crearIA("IA_" .. creadas, nombre, nombreDificultad)
		-- Cada IA con una mulita distinta, en orden.
		local modelos = ConfiguracionMulitas.Orden
		EleccionMulitas.elegir(piloto, modelos[((creadas - 1) % #modelos) + 1])
		estados[piloto] = {
			dificultad = dificultad,
			manejo = ManejoArcade.nuevoEstado(),
			mulita = nil,
			parametrosRayo = rayo,
			indice = 1,
			desvio = 0,
			recalcular = true,
			confirmarEn = nil,
			usarPoderEn = nil,
		}
		table.insert(nuevos, piloto)
	end
	return nuevos
end

-- Borra todas las IA (al volver al lobby).
function ControladorIA.quitarTodas()
	for piloto in estados do
		Pilotos.quitar(piloto)
	end
end

-- Arranca. Se llama una sola vez, desde Principal.
-- La pista que siguen las IA. Partida la define antes de cada largada.
function ControladorIA.definirPista(datosPista: ConstruirPista.DatosPista)
	datos = datosPista
end

function ControladorIA.iniciar()
	Pilotos.alQuitar(function(piloto: Piloto)
		estados[piloto] = nil
	end)
	-- PreSimulation: justo antes de la física, igual que el manejo del jugador.
	RunService.PreSimulation:Connect(function(dt: number)
		for piloto, estado in estados do
			manejar(piloto, estado, dt)
		end
	end)
end

return ControladorIA
