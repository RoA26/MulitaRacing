--!strict
-- CamaraMulita
-- La cámara que sigue a la mulita de este jugador. Dos vistas (PreferenciasVista):
--   - tercera persona: desde atrás y arriba, como en los juegos de carreras;
--   - primera persona: desde los ojos del conductor, con las manos, las
--     riendas, el lomo y las orejas de la mulita a la vista.
-- En las dos se puede mirar atrás mientras se mantiene R, L1 o ATRÁS.
-- Va aparte del manejo para que cada script haga una sola cosa: la vista no
-- cambia nada del manejo, solo desde dónde se mira.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local ReglasMomento = require(ReplicatedStorage.Compartido.ReglasMomento)
local ConfiguracionSensacion = require(ReplicatedStorage.Compartido.ConfiguracionSensacion)
local ReglasSensacion = require(ReplicatedStorage.Compartido.ReglasSensacion)
local MiMulita = require(script.Parent.MiMulita)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local MirarCarrera = require(script.Parent.MirarCarrera)
local PreferenciasVista = require(script.Parent.PreferenciasVista)
local SacudidaCamara = require(script.Parent.SacudidaCamara)
local MomentoGalope = require(script.Parent.MomentoGalope)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)

local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida")

local Camara = ConfiguracionMulita.Camara
local Primera = Camara.PrimeraPersona
local Atras = Camara.MirarAtras
local Vive = ConfiguracionPoderes.Vive200.Momento

local mulita: BasePart? = nil
-- Cuando aparece una mulita nueva, la cámara salta directo a su lugar en vez de
-- "viajar" suavemente desde donde estaba (por ejemplo, desde donde te caíste).
local saltarAlLugar = true
-- La última dirección "plana" que tuvo la mulita (ver abajo).
local ultimaPlana = Vector3.new(0, 0, -1)
-- Dónde estaría la cámara sin paredes, ya suavizada. Se guarda aparte de la
-- cámara de verdad: si suavizáramos desde la cámara corregida por una pared,
-- al salir de la curva tardaría en volver a su lugar.
local camaraSuave: CFrame? = nil
-- Cuánto vaivén del súper turbo hay ahora: 0 = nada, 1 = entero. Sube y baja
-- de a poco (TransicionVaiven), para que la cámara nunca se tuerza de golpe.
local vaiven = 0

-- Primera persona: hacia dónde mira la cabeza (aplanado, ya suavizado), el
-- cabeceo por la pendiente (radianes, suavizado), la inclinación en las
-- curvas y los studs recorridos (para el rebote al correr).
local rumboCabeza = Vector3.new(0, 0, -1)
local cabeceoPendiente = 0
local inclinacionCurva = 0
local recorrido = 0

-- El campo de visión suavizado, sin lo de Vive200 encima: el suavizado de
-- siempre (SuavizadoCampoVision 4) es lento y se comería el golpe del
-- momento, así que el momento se suma después, con su propia curva.
local campoSuave: number? = nil
-- Vive200: la inclinación hacia adentro en las curvas (radianes, suave) y
-- la dirección del cuadro anterior para medir el giro.
local inclinacionVive = 0
local planaAnteriorVive = Vector3.new(0, 0, -1)

-- ¿Tu mula tiene Vive200 activo? Devuelve si sí y el nivel de la racha.
local function vive200De(m: BasePart): (boolean, number)
	local hasta = m:GetAttribute("Vive200Hasta")
	if typeof(hasta) ~= "number" or Reloj.ahora() >= hasta or m:GetAttribute("Vive200Pausa") ~= nil then
		return false, 0
	end
	local nivel = m:GetAttribute("Vive200Nivel")
	return true, if typeof(nivel) == "number" then nivel else 0
end

-- El campo final: el suavizado, más lo que deja cada nivel (sin pasar de
-- CampoMaximoEntre), más el momento (sin pasar de CampoMaximo). En primera
-- persona, la mitad y sin pasar de CampoMaximoEntre.
local function campoConVive(base: number, activo: boolean, nivel: number, momento: ReglasMomento.Valores, primera: boolean, factor: number): number
	local parte = if primera then Vive.FactorPrimera else 1
	local entre = base
	if activo then
		entre = math.min(base + nivel * Vive.CampoPorNivel * parte * factor, math.max(base, Vive.CampoMaximoEntre))
	end
	local delta = momento.campo * parte * factor
	local maximo = if primera then Vive.CampoMaximoEntre else Vive.CampoMaximo
	if delta > 0 then
		return math.min(entre + delta, math.max(entre, maximo))
	end
	return entre + delta
end

-- La deformación del momento: la imagen se estira hacia el frente. Es un
-- truco conocido (no una función oficial): un CFrame de cámara con un eje
-- más largo estira lo que se ve. Se calcula SIEMPRE sobre la cámara limpia
-- de este cuadro (recién armada arriba), nunca sobre una ya deformada, y
-- solo mientras hay un momento andando. Se apaga con Vive.Deformar.
local function deformar(camara: Camera, estirar: number)
	if not Vive.Deformar or estirar <= 0.001 or not MomentoGalope.andando() then
		return
	end
	local cf = camara.CFrame
	local x, y, z = cf.XVector, cf.YVector, cf.ZVector
	if Vive.EjeDeformar == "X" then
		x *= 1 + estirar
	else
		y *= 1 + estirar
	end
	camara.CFrame = CFrame.fromMatrix(cf.Position, x, y, z)
end

-- Al cambiar de vista, la cámara salta a su nuevo lugar (no cruza volando).
PreferenciasVista.alCambiar(function()
	saltarAlLugar = true
end)

-- El rayo que busca paredes detrás de la mulita. Ignora a todas las mulitas
-- (la propia y las demás: una mulita que pasa no es una pared) y lo que no
-- choca (efectos, cajas de poder, checkpoints invisibles).
local parametrosPared = RaycastParams.new()
parametrosPared.FilterType = Enum.RaycastFilterType.Exclude
parametrosPared.RespectCanCollide = true
task.spawn(function()
	parametrosPared.FilterDescendantsInstances = { Workspace:WaitForChild(Mulitas.NombreCarpeta) }
end)

MiMulita.alAparecer(function(nueva: BasePart)
	mulita = nueva
	saltarAlLugar = true
end)

-- La mulita que sigue la cámara. Normalmente la tuya; pero si hay una
-- carrera ajena y pediste VER LA CARRERA (MirarCarrera), la que va primera.
-- (Antes la cámara se iba sola a la carrera: ahora te quedas en el corral
-- hasta que lo pidas.)
local siguiendo: BasePart? = nil
local function mulitaSeguida(): BasePart?
	local fase = EstadoPartida:GetAttribute("Fase")
	local hayCarrera = fase == Nombres.Fases.CuentaRegresiva or fase == Nombres.Fases.Carrera
	if hayCarrera and MirarCarrera.activo() then
		local primero = EstadoPartida:GetAttribute("Primero")
		local carpeta = Workspace:FindFirstChild(Mulitas.NombreCarpeta)
		local otra = if typeof(primero) == "string" and carpeta ~= nil then carpeta:FindFirstChild(primero) else nil
		if otra ~= nil and otra:IsA("BasePart") then
			return otra
		end
	end
	return mulita
end

-- Gira el vector plano "desde" hacia "hasta" como mucho "maximo" radianes.
local function girarHacia(desde: Vector3, hasta: Vector3, maximo: number): Vector3
	local angulo = math.acos(math.clamp(desde:Dot(hasta), -1, 1))
	if angulo <= maximo or angulo < 1e-4 then
		return hasta
	end
	-- Signo del giro (a la izquierda o a la derecha), con el producto cruz.
	local signo = if desde:Cross(hasta).Y >= 0 then 1 else -1
	return (CFrame.Angles(0, signo * maximo, 0) * desde).Unit
end

-- El campo de visión que toca según el turbo, en la vista actual.
local function campoDeVision(m: BasePart, primera: boolean): (number, boolean)
	local enTurbo = Mulitas.turboActivo(m)
	local superHasta = m:GetAttribute("SuperTurboHasta")
	local enSuper = typeof(superHasta) == "number"
		and Reloj.ahora() < superHasta
		and not PreferenciasEfectos.reducidos()
	if primera then
		return (if enSuper then Primera.CampoVisionSuperTurbo elseif enTurbo then Primera.CampoVisionTurbo else Primera.CampoVisionNormal), enSuper
	end
	return (if enSuper then Camara.CampoVisionSuperTurbo elseif enTurbo then Camara.CampoVisionTurbo else Camara.CampoVisionNormal), enSuper
end

-- Primera persona: la cámara en los ojos del conductor. Devuelve dónde va.
local function vistaPrimeraPersona(m: BasePart, plana: Vector3, dt: number, factor: number, saltar: boolean): CFrame
	-- La cabeza sigue a la mulita suave y sin pasar de GiroMaximo: en un golpe
	-- la mulita gira de golpe, la vista no.
	if saltar then
		rumboCabeza = plana
		cabeceoPendiente = 0
		inclinacionCurva = 0
	else
		local mezcla = 1 - math.exp(-Primera.SuavizadoGiro * dt)
		local deseado = rumboCabeza:Lerp(plana, mezcla)
		if deseado.Magnitude > 1e-3 then
			local anterior = rumboCabeza
			rumboCabeza = girarHacia(anterior, deseado.Unit, math.rad(Primera.GiroMaximo) * dt)
			-- Inclinación en las curvas: según qué tan rápido gira la cabeza.
			local giro = math.acos(math.clamp(anterior:Dot(rumboCabeza), -1, 1)) / math.max(dt, 1e-3)
			local lado = if anterior:Cross(rumboCabeza).Y >= 0 then 1 else -1
			local objetivo = math.clamp(giro / 2, 0, 1) * lado * math.rad(Primera.InclinacionCurva) * factor
			inclinacionCurva += (objetivo - inclinacionCurva) * mezcla
		end
		-- Cabeceo por la pendiente (rampas, bajadas), limitado y suavizado:
		-- así se ve el camino en una rampa, pero un golpe no sacude la vista.
		local pendiente = math.clamp(math.asin(math.clamp(m.CFrame.LookVector.Y, -1, 1)), math.rad(-15), math.rad(15))
		cabeceoPendiente += (pendiente - cabeceoPendiente) * mezcla
	end

	-- Rebote chico al correr, según los studs recorridos.
	local velocidad = m.AssemblyLinearVelocity
	recorrido += Vector3.new(velocidad.X, 0, velocidad.Z).Magnitude * dt
	local rebote = math.sin(recorrido * 2 * math.pi * Primera.RebotesPorStud) * Primera.Rebote * factor

	-- Los ojos, en un marco que solo gira hacia los costados (sin las
	-- vueltas de la mulita en un golpe).
	local marco = CFrame.lookAt(m.Position, m.Position + rumboCabeza)
	local ojos = marco:PointToWorldSpace(Primera.Ojos) + Vector3.new(0, rebote, 0)
	local mirar = if PreferenciasVista.mirandoAtras() then -rumboCabeza else rumboCabeza
	local cabeceo = if PreferenciasVista.mirandoAtras() then 0 else cabeceoPendiente - math.rad(Primera.Cabeceo)
	return CFrame.lookAt(ojos, ojos + mirar) * CFrame.Angles(cabeceo, 0, inclinacionCurva)
end

local function actualizarCamara(dt: number)
	local m = mulitaSeguida()
	if m == nil or m.Parent == nil then
		return
	end
	-- Si cambia la mulita seguida (otra pasó a ir primera, o empezó a correr
	-- la tuya), la cámara salta en vez de cruzar la pista volando.
	if m ~= siguiendo then
		siguiendo = m
		saltarAlLugar = true
	end

	local camara = Workspace.CurrentCamera
	-- Scriptable = "la cámara la manejo yo": Roblox deja de moverla por su cuenta.
	camara.CameraType = Enum.CameraType.Scriptable

	-- Dirección hacia donde mira la mulita, aplanada (sin subir ni bajar), para que
	-- la cámara no cabecee en cada rampa.
	local mirada = m.CFrame.LookVector
	local plana = Vector3.new(mirada.X, 0, mirada.Z)
	if plana.Magnitude < Camara.LargoMinimoMirada then
		-- Apunta casi recto arriba o abajo (por ejemplo, tras un golpe): seguimos
		-- con la última dirección buena en vez de girar la cámara de golpe.
		plana = ultimaPlana
	else
		plana = plana.Unit
		ultimaPlana = plana
	end

	-- Cuánto movimiento "de adorno" se usa (Opciones; casi nada con efectos
	-- reducidos).
	local factor = PreferenciasVista.factorMovimiento()
	local primera = PreferenciasVista.primeraPersona()
	local campoObjetivo, enSuper = campoDeVision(m, primera)

	-- El vaivén del súper turbo: una onda lenta (seno) que inclina la cámara
	-- de un lado al otro y abre y cierra un poco el campo de visión.
	local pasoVaiven = dt / Camara.TransicionVaiven
	vaiven = if enSuper then math.min(vaiven + pasoVaiven, 1) else math.max(vaiven - pasoVaiven, 0)
	local onda = math.sin(Reloj.ahora() * 2 * math.pi / Camara.PeriodoVaiven)
	local inclinacion = math.rad(Camara.InclinacionSuperTurbo) * onda * vaiven * factor
	-- La respiración va con la onda corrida un cuarto de vuelta (coseno): así
	-- se abre cuando la cámara pasa por el medio, como un columpio.
	campoObjetivo += Camara.RespiracionSuperTurbo * math.cos(Reloj.ahora() * 2 * math.pi / Camara.PeriodoVaiven) * vaiven * factor
	-- Sensación de velocidad: cuanto más rápido vas, más abierto (menos con la
	-- opción Cámara en suave o quieta; nada con efectos reducidos).
	local velocidad = m.AssemblyLinearVelocity
	local intensidad = ReglasSensacion.intensidad(
		Vector3.new(velocidad.X, 0, velocidad.Z).Magnitude,
		ConfiguracionMulita.Manejo.VelocidadMaxima,
		ConfiguracionSensacion
	)
	campoObjetivo = ReglasSensacion.campo(campoObjetivo, intensidad, enSuper, factor, PreferenciasEfectos.reducidos(), ConfiguracionSensacion)

	-- Vive200 (solo tu mula, no la que miras en VER LA CARRERA).
	local conVive, nivelVive = false, 0
	if m == mulita then
		conVive, nivelVive = vive200De(m)
	end
	local momento = MomentoGalope.valores()
	-- En las curvas, la cámara se inclina hacia adentro (hasta 6 grados).
	local objetivoVive = 0
	if conVive and dt > 0 then
		local giro = math.acos(math.clamp(planaAnteriorVive:Dot(plana), -1, 1)) / dt
		local lado = if planaAnteriorVive:Cross(plana).Y >= 0 then 1 else -1
		objetivoVive = math.clamp(giro / 2, 0, 1) * lado * math.rad(Vive.InclinacionCurva) * factor
	end
	planaAnteriorVive = plana
	inclinacionVive += (objetivoVive - inclinacionVive) * (1 - math.exp(-6 * dt))

	-- Temblor de un golpe o un choque (0 si no hay, o con efectos reducidos).
	local temblor = SacudidaCamara.desplazamiento() * factor
	-- Y el empujón del pique: hacia donde mira la mulita.
	temblor += plana * SacudidaCamara.empujon() * factor

	if primera then
		local saltar = saltarAlLugar
		saltarAlLugar = false
		local cf = vistaPrimeraPersona(m, plana, dt, factor, saltar)
		camaraSuave = nil
		local base: number = campoSuave or campoObjetivo
		if saltar then
			base = campoObjetivo
		else
			local mezclaCampo = 1 - math.exp(-Camara.SuavizadoCampoVision * dt)
			base += (campoObjetivo - base) * mezclaCampo
		end
		campoSuave = base
		-- En primera persona la cámara no se aleja de los ojos: solo campo y
		-- deformación, a la mitad.
		camara.FieldOfView = campoConVive(base, conVive, nivelVive, momento, true, factor)
		camara.CFrame = (cf + temblor) * CFrame.Angles(0, 0, inclinacion)
		deformar(camara, momento.estirar * Vive.FactorPrimera * factor)
		return
	end

	-- Tercera persona. Lugar ideal de la cámara: detrás y arriba, mirando a un
	-- punto un poco adelante de la mulita. Mirando atrás: delante de la mulita,
	-- mirando hacia atrás.
	-- En la cuenta regresiva, más cerca: en la parrilla el carromula de
	-- atrás está a una fila (16 studs) y taparía la vista. Al largar, la
	-- cámara se aleja suave hasta su distancia normal.
	local posicion: Vector3
	local puntoMirado: Vector3
	if PreferenciasVista.mirandoAtras() then
		posicion = m.Position + plana * Atras.Distancia + Vector3.new(0, Atras.Altura, 0)
		puntoMirado = m.Position - plana * Camara.AdelanteMirada + Vector3.new(0, Camara.AlturaMirada, 0)
	else
		local cuenta = EstadoPartida:GetAttribute("Fase") == Nombres.Fases.CuentaRegresiva
		local distancia = if cuenta then Camara.DistanciaCuenta else Camara.Distancia
		posicion = m.Position - plana * distancia + Vector3.new(0, Camara.Altura, 0)
		puntoMirado = m.Position + plana * Camara.AdelanteMirada + Vector3.new(0, Camara.AlturaMirada, 0)
	end

	-- CFrame.lookAt arma una posición que mira hacia otro punto.
	local objetivo = CFrame.lookAt(posicion, puntoMirado)

	-- Si la mulita se teletransportó (quedó muy lejos de la cámara), saltamos.
	local anterior = camaraSuave
	local muyLejos = anterior == nil or (anterior.Position - posicion).Magnitude > Camara.DistanciaSalto
	local suave: CFrame
	local base = campoSuave or campoObjetivo
	if saltarAlLugar or muyLejos or anterior == nil then
		saltarAlLugar = false
		suave = objetivo
		base = campoObjetivo
	else
		-- Nos acercamos al lugar ideal de a poco: así la cámara se atrasa un
		-- pelín en las curvas y se nota el giro (y el derrape), en vez de estar
		-- clavada.
		local mezcla = 1 - math.exp(-Camara.Suavizado * dt)
		suave = anterior:Lerp(objetivo, mezcla)
		local mezclaCampo = 1 - math.exp(-Camara.SuavizadoCampoVision * dt)
		base += (campoObjetivo - base) * mezclaCampo
	end
	camaraSuave = suave
	campoSuave = base
	camara.FieldOfView = campoConVive(base, conVive, nivelVive, momento, false, factor)

	-- Vive200: la cámara se queda atrás (o se pega en la tensión), sumado
	-- después del suavizado para que el golpe no se pierda. Mirando atrás,
	-- no. Va antes del rayo de las paredes: así nunca atraviesa un muro ni
	-- pierde de vista a la mula.
	if not PreferenciasVista.mirandoAtras() then
		local extra = momento.distancia
		if conVive then
			extra += nivelVive * Vive.DistanciaPorNivel
		end
		suave += -plana * extra * factor
	end

	-- ¿Hay una pared entre la mulita y la cámara? Entonces la cámara se pone
	-- delante de la pared, para no ver desde adentro del muro. Se revisa al
	-- final, sobre la posición ya suavizada, así nunca atraviesa un muro.
	-- El rayo sale de la mulita (no del punto mirado): con el hocico contra un
	-- muro, el punto mirado queda del otro lado, y la cámara se iba afuera de
	-- la pista, sin la mulita a la vista.
	local origen = m.Position + Vector3.new(0, Camara.AlturaMirada, 0)
	local haciaCamara = suave.Position - origen
	local pared = Workspace:Raycast(origen, haciaCamara, parametrosPared)
	local giro = inclinacion + inclinacionVive
	if pared ~= nil then
		local libre = math.max((pared.Position - origen).Magnitude - Camara.MargenPared, 0)
		camara.CFrame = (suave + (haciaCamara.Unit * libre - haciaCamara) + temblor) * CFrame.Angles(0, 0, giro)
	else
		camara.CFrame = (suave + temblor) * CFrame.Angles(0, 0, giro)
	end
	deformar(camara, momento.estirar * factor)
end

-- BindToRenderStep corre la función en cada cuadro con una prioridad: ponemos
-- la nuestra justo DESPUÉS de la cámara de Roblox, para que la nuestra mande.
RunService:BindToRenderStep("CamaraMulita", Enum.RenderPriority.Camera.Value + 1, actualizarCamara)
