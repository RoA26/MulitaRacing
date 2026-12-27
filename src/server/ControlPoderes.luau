--!strict
-- ControlPoderes
-- Las cajas de poderes y los 10 poderes, en el servidor.
--   - Cajas: el servidor mide la distancia de cada mulita a cada caja (no se usa
--     Touched, que el cliente dueño de la física podría falsear). Al pasar por
--     una caja disponible, si no tienes poder, te toca uno según tu posición.
--   - Usar: el jugador aprieta E (remoto UsarPoder); la IA llama a usar().
--     El servidor comprueba que tengas un poder y decide a quién golpea.
--   - Golpes: pasan por ServicioMulitas.aplicarImpulso, que autoriza el
--     movimiento extra (así la validación de velocidad no castiga a nadie).
-- El poder que tiene cada uno se publica en el atributo "Poder" de su mulita,
-- para su pantalla (y para la IA).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ControlDuelo = require(script.Parent.ControlDuelo)
local ControlGalope = require(script.Parent.ControlGalope)
local ControlTripleAcierto = require(script.Parent.ControlTripleAcierto)
local LimiteMensajes = require(script.Parent.LimiteMensajes)
local EventosProgreso = require(script.Parent.EventosProgreso)
local Pilotos = require(script.Parent.Pilotos)
local RegistroVelocidad = require(script.Parent.RegistroVelocidad)
local ReglasPoderes = require(script.Parent.ReglasPoderes)
local SeguimientoCarrera = require(script.Parent.SeguimientoCarrera)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local Cajas = ConfiguracionPoderes.Cajas
local EstadoPartida = ReplicatedStorage:WaitForChild("EstadoPartida") :: Folder
local UsarPoder = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("UsarPoder") :: RemoteEvent
-- Aviso para el sonido de cada poder en los clientes (no cambia nada del juego).
local AvisoEfecto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("AvisoEfecto") :: RemoteEvent

local ControlPoderes = {}

type Caja = {
	pieza: Part,
	-- Hora a la que vuelve a estar disponible (0 = ya lo está).
	disponibleDesde: number,
}

local cajas: { Caja } = {}
local poderDe: { [Piloto]: string? } = {}
-- Carpeta para los efectos que se ven (ondas, herraduras, globos).
local carpetaEfectos: Folder

local azar = Random.new()
local function aleatorio(): number
	return azar:NextNumber()
end

local function enCarrera(): boolean
	return EstadoPartida:GetAttribute("Fase") == Nombres.Fases.Carrera
end

-- Una pieza decorativa: no choca, no la detectan los rayos y no pesa.
local function piezaAdorno(nombre: string, color: Color3, forma: Enum.PartType, tamano: number): Part
	local pieza = Instance.new("Part")
	pieza.Name = nombre
	pieza.Shape = forma
	pieza.Size = Vector3.new(tamano, tamano, tamano)
	pieza.Color = color
	pieza.Material = Enum.Material.Neon
	pieza.CanCollide = false
	pieza.CanQuery = false
	pieza.CanTouch = false
	pieza.Massless = true
	return pieza
end

-- Partículas pegadas a una mulita durante unos segundos.
local function particulasEn(mulita: BasePart, color: Color3, porSegundo: number, duracion: number)
	local emisor = Instance.new("ParticleEmitter")
	emisor.Color = ColorSequence.new(color)
	emisor.Rate = porSegundo
	emisor.Lifetime = NumberRange.new(0.5, 1)
	emisor.Speed = NumberRange.new(2, 5)
	emisor.SpreadAngle = Vector2.new(180, 180)
	emisor.Size = NumberSequence.new(0.3)
	emisor.Parent = mulita
	task.delay(duracion, function()
		emisor:Destroy()
	end)
end

-- La lista de corredores en orden de carrera, sin los que ya terminaron, y la
-- posición de cada piloto en ella.
local function ordenEnCarrera(): ({ SeguimientoCarrera.Corredor }, { [Piloto]: number })
	local lista: { SeguimientoCarrera.Corredor } = {}
	local posicionDe: { [Piloto]: number } = {}
	for _, corredor in SeguimientoCarrera.ordenados() do
		if not corredor.terminado then
			table.insert(lista, corredor)
			posicionDe[corredor.piloto] = #lista
		end
	end
	return lista, posicionDe
end

-- Mulita de un piloto que se puede golpear ahora (existe y no está anclada).
local function mulitaGolpeable(piloto: Piloto): BasePart?
	local mulita = ServicioMulitas.obtener(piloto)
	if mulita == nil or mulita.Anchored or mulita.Parent == nil then
		return nil
	end
	return mulita
end

-- ── Los poderes ──────────────────────────────────────────────────────────────

local function rebuzno(piloto: Piloto, mulita: BasePart, lista: { SeguimientoCarrera.Corredor })
	local R = ConfiguracionPoderes.Rebuzno
	for _, corredor in lista do
		local otro = corredor.piloto
		local suMulita = if otro ~= piloto then mulitaGolpeable(otro) else nil
		if suMulita ~= nil then
			local d = suMulita.Position - mulita.Position
			local vx, vy, vz = ReglasPoderes.empujeRebuzno(d.X, d.Z, R.Radio, R.Fuerza, R.Arriba)
			if vx ~= nil then
				ServicioMulitas.aplicarImpulso(otro, Vector3.new(vx, vy, vz), R.SinControl)
			end
		end
	end
	-- La onda que se ve: una esfera que crece y se desvanece.
	local onda = piezaAdorno("Rebuzno", R.Color, Enum.PartType.Ball, 1)
	onda.Anchored = true
	onda.Transparency = 0.4
	onda.Position = mulita.Position
	onda.Parent = carpetaEfectos
	local crecer = TweenService:Create(onda, TweenInfo.new(R.DuracionOnda), {
		Size = Vector3.new(R.Radio * 2, R.Radio * 2, R.Radio * 2),
		Transparency = 1,
	})
	crecer:Play()
	crecer.Completed:Once(function()
		onda:Destroy()
	end)
end

local function herradura(piloto: Piloto, mulita: BasePart, lista: { SeguimientoCarrera.Corredor }, posicion: number)
	local H = ConfiguracionPoderes.Herradura
	local indice = ReglasPoderes.objetivoHerradura(posicion, #lista)
	local objetivo = if indice ~= nil then lista[indice].piloto else nil
	local suMulita = if objetivo ~= nil then mulitaGolpeable(objetivo) else nil

	-- Si no hay a quién o está demasiado lejos, la herradura vuela hacia
	-- adelante y vuelve sin golpear a nadie.
	local destino = mulita.Position + mulita.CFrame.LookVector * H.Alcance / 2
	local acierta = suMulita ~= nil and (suMulita.Position - mulita.Position).Magnitude <= H.Alcance
	if suMulita ~= nil and acierta then
		destino = suMulita.Position
	end
	local ida = (destino - mulita.Position).Magnitude / H.Velocidad

	-- Lo que se ve: la herradura va y vuelve.
	local pieza = piezaAdorno("Herradura", H.Color, Enum.PartType.Cylinder, H.Tamano)
	pieza.Material = Enum.Material.Metal
	pieza.Anchored = true
	pieza.Position = mulita.Position
	pieza.Parent = carpetaEfectos
	local ir = TweenService:Create(pieza, TweenInfo.new(ida, Enum.EasingStyle.Linear), { Position = destino })
	ir:Play()
	ir.Completed:Once(function()
		local vuelta = mulita.Parent ~= nil and mulita.Position or pieza.Position
		local volver = TweenService:Create(pieza, TweenInfo.new(ida, Enum.EasingStyle.Linear), { Position = vuelta })
		volver:Play()
		volver.Completed:Once(function()
			pieza:Destroy()
		end)
	end)

	if objetivo ~= nil and acierta then
		-- El golpe llega cuando llega la herradura. Se vuelve a mirar al objetivo:
		-- puede haber reaparecido o terminado mientras tanto.
		task.delay(ida, function()
			local golpeada = mulitaGolpeable(objetivo)
			if golpeada == nil or not enCarrera() then
				return
			end
			local v = golpeada.AssemblyLinearVelocity
			local gx, gy, gz = ReglasPoderes.golpeHerradura(v.X, v.Z, H.Frenado, H.Arriba)
			ServicioMulitas.aplicarImpulso(objetivo, Vector3.new(gx, gy, gz), H.SinControl)
		end)
	end
end

local function pulgas(lista: { SeguimientoCarrera.Corredor }, posicion: number)
	local P = ConfiguracionPoderes.Pulgas
	local indice = ReglasPoderes.objetivoPulgas(posicion, #lista)
	if indice == nil then
		return
	end
	local objetivo = lista[indice].piloto
	task.delay(P.Demora, function()
		local suMulita = mulitaGolpeable(objetivo)
		if suMulita == nil or not enCarrera() or Mulitas.protegida(suMulita) then
			return
		end
		suMulita:SetAttribute("ControlesInvertidosHasta", Reloj.ahora() + P.Duracion)
		particulasEn(suMulita, P.Color, P.Particulas, P.Duracion)
	end)
end

local function globo(piloto: Piloto, mulita: BasePart)
	local G = ConfiguracionPoderes.Globo
	local mirada = mulita.CFrame.LookVector
	local plana = Vector3.new(mirada.X, 0, mirada.Z)
	if plana.Magnitude < 0.01 then
		return
	end
	plana = plana.Unit
	local vx, vy, vz = ReglasPoderes.saltoGlobo(plana.X, plana.Z, G.Adelante, G.Arriba)
	ServicioMulitas.aplicarImpulso(piloto, Vector3.new(vx, vy, vz), G.SinControl, false)

	-- Lo que se ve: un globo rosado atado arriba de la mulita mientras salta.
	local bola = piezaAdorno("Globo", G.Color, Enum.PartType.Ball, G.TamanoGlobo)
	bola.Material = Enum.Material.SmoothPlastic
	bola.CFrame = mulita.CFrame * CFrame.new(0, mulita.Size.Y / 2 + G.TamanoGlobo / 2, 0)
	local union = Instance.new("WeldConstraint")
	union.Part0 = mulita
	union.Part1 = bola
	union.Parent = bola
	bola.Parent = mulita
	task.delay(G.SinControl, function()
		bola:Destroy()
	end)
end

local function alfalfa(piloto: Piloto, mulita: BasePart)
	local A = ConfiguracionPoderes.Alfalfa
	ControlGalope.llenarEstamina(piloto)
	-- El atributo lo lee ControlGalope (súper turbo) y la pantalla. Solo lo
	-- escribe el servidor: lo que escribe un cliente no viaja a los demás.
	mulita:SetAttribute("AlfalfaHasta", Reloj.ahora() + A.Duracion)
	particulasEn(mulita, A.Color, A.Particulas, A.Duracion)
end

-- Un cartelito que flota arriba de una mulita unos segundos ("Zzz").
local function cartelEn(mulita: BasePart, texto: string, color: Color3, duracion: number)
	local cartel = Instance.new("BillboardGui")
	cartel.Name = "Cartel"
	cartel.Size = UDim2.fromOffset(80, 40)
	cartel.StudsOffset = Vector3.new(0, 5, 0)
	cartel.AlwaysOnTop = false
	local etiqueta = Instance.new("TextLabel")
	etiqueta.Size = UDim2.fromScale(1, 1)
	etiqueta.BackgroundTransparency = 1
	etiqueta.Font = Enum.Font.GothamBold
	etiqueta.TextSize = 28
	etiqueta.TextColor3 = color
	etiqueta.TextStrokeTransparency = 0.4
	etiqueta.Text = texto
	etiqueta.Parent = cartel
	cartel.Parent = mulita
	task.delay(duracion, function()
		cartel:Destroy()
	end)
end

local function bostezo(piloto: Piloto, mulita: BasePart, lista: { SeguimientoCarrera.Corredor })
	local B = ConfiguracionPoderes.Bostezo
	-- La onda del bostezo: lenta y violeta (se ve venir el sueño).
	local onda = piezaAdorno("Bostezo", B.Color, Enum.PartType.Ball, 1)
	onda.Anchored = true
	onda.Transparency = 0.6
	onda.Material = Enum.Material.SmoothPlastic
	onda.Position = mulita.Position
	onda.Parent = carpetaEfectos
	local crecer = TweenService:Create(onda, TweenInfo.new(B.DuracionOnda), {
		Size = Vector3.new(B.Radio * 2, B.Radio * 2, B.Radio * 2),
		Transparency = 1,
	})
	crecer:Play()
	crecer.Completed:Once(function()
		onda:Destroy()
	end)
	-- Contagia al terminar de bostezar, a quien esté cerca en ese momento.
	task.delay(B.Demora, function()
		if not enCarrera() or mulita.Parent == nil then
			return
		end
		for _, corredor in lista do
			local otro = corredor.piloto
			local suMulita = if otro ~= piloto then mulitaGolpeable(otro) else nil
			if suMulita ~= nil and not Mulitas.protegida(suMulita) then
				local d = suMulita.Position - mulita.Position
				if ReglasPoderes.dentroDelRadio(d.X, d.Z, B.Radio) then
					suMulita:SetAttribute("SuenoHasta", Reloj.ahora() + B.Duracion)
					cartelEn(suMulita, "Zzz", B.Color, B.Duracion)
					AvisoEfecto:FireAllClients("Sueno", suMulita)
				end
			end
		end
	end)
end

local function poncho(mulita: BasePart)
	local P = ConfiguracionPoderes.Poncho
	mulita:SetAttribute("ProtegidaHasta", Reloj.ahora() + P.Duracion)
	-- Lo que se ve: una tela rectangular (no redonda: un disco girando sobre sí
	-- mismo parece quieto) que da vueltas alrededor de la mulita.
	local tela = piezaAdorno("Poncho", P.Color, Enum.PartType.Block, 1)
	tela.Material = Enum.Material.Fabric
	tela.Transparency = 0.3
	tela.Size = Vector3.new(P.Tamano, 0.3, P.Tamano * 0.5)
	local union = Instance.new("Weld")
	union.Part0 = mulita
	union.Part1 = tela
	union.Parent = tela
	tela.Parent = mulita
	local inicio = os.clock()
	local conexion: RBXScriptConnection
	conexion = RunService.Heartbeat:Connect(function()
		local t = os.clock() - inicio
		if t >= P.Duracion or tela.Parent == nil then
			conexion:Disconnect()
			tela:Destroy()
			return
		end
		union.C0 = CFrame.Angles(0, t * P.VueltasPorSegundo * 2 * math.pi, 0)
	end)
end

-- El bate: sale de tu mulita, se estira hasta la de adelante, le pega y se
-- encoge. Lo que se ve es una pieza anclada que el servidor mueve con Tweens;
-- el golpe lo decide el servidor al terminar de estirarse.
local function bate(mulita: BasePart, lista: { SeguimientoCarrera.Corredor }, posicion: number)
	local B = ConfiguracionPoderes.Bate
	local indice = ReglasPoderes.objetivoBate(posicion)
	local objetivo = if indice ~= nil then lista[indice].piloto else nil
	local suMulita = if objetivo ~= nil then mulitaGolpeable(objetivo) else nil
	local acierta = suMulita ~= nil and (suMulita.Position - mulita.Position).Magnitude <= B.Alcance

	-- Hasta dónde llega: a la mulita de adelante, o (si no hay o está lejos)
	-- la mitad del alcance hacia adelante, golpeando el aire.
	local destino = mulita.Position + mulita.CFrame.LookVector * B.Alcance / 2
	if acierta and suMulita ~= nil then
		destino = suMulita.Position
	end

	-- La pieza del bate: un cilindro de madera acostado entre tu mulita y el
	-- destino. Un cilindro de Roblox es largo en su eje X, por eso se gira 90°
	-- para que su largo quede hacia donde apunta (el -Z del lookAt).
	local function ubicar(largo: number): CFrame
		local desde = if mulita.Parent ~= nil then mulita.Position else destino
		local direccion = destino - desde
		if direccion.Magnitude < 0.01 then
			direccion = Vector3.new(0, 0, -1)
		end
		local mirando = CFrame.lookAt(desde, desde + direccion)
		return mirando * CFrame.new(0, 0, -largo / 2) * CFrame.Angles(0, math.rad(90), 0)
	end
	local largoFinal = math.max((destino - mulita.Position).Magnitude, B.LargoInicial)
	local pieza = piezaAdorno("Bate", B.Color, Enum.PartType.Cylinder, 1)
	pieza.Material = Enum.Material.Wood
	pieza.Anchored = true
	pieza.Size = Vector3.new(B.LargoInicial, B.Grosor, B.Grosor)
	pieza.CFrame = ubicar(B.LargoInicial)
	pieza.Parent = carpetaEfectos

	local estirar = TweenService:Create(pieza, TweenInfo.new(B.Estirarse, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = Vector3.new(largoFinal, B.Grosor * 1.5, B.Grosor * 1.5),
		CFrame = ubicar(largoFinal),
	})
	estirar:Play()
	estirar.Completed:Once(function()
		local encoger = TweenService:Create(pieza, TweenInfo.new(B.Encogerse), {
			Size = Vector3.new(B.LargoInicial, B.Grosor, B.Grosor),
			CFrame = ubicar(B.LargoInicial),
			Transparency = 1,
		})
		encoger:Play()
		encoger.Completed:Once(function()
			pieza:Destroy()
		end)

		if objetivo == nil or not acierta then
			return
		end
		-- Se vuelve a mirar al golpeado: puede haber reaparecido o terminado
		-- mientras el bate se estiraba.
		local golpeada = mulitaGolpeable(objetivo)
		if golpeada == nil or not enCarrera() then
			return
		end
		-- Con el poncho, aplicarImpulso no la mueve; tampoco va el cartel.
		if Mulitas.protegida(golpeada) then
			return
		end
		local v = golpeada.AssemblyLinearVelocity
		local gx, gy, gz = ReglasPoderes.golpeBate(v.X, v.Z, B.Frenado, B.Arriba)
		-- aplicarImpulso autoriza el movimiento extra antes de moverla: así la
		-- validación de velocidad no castiga al golpeado.
		ServicioMulitas.aplicarImpulso(objetivo, Vector3.new(gx, gy, gz), B.SinControl)
		cartelEn(golpeada, B.TextoGolpe, B.Color, B.DuracionCartel)
	end)
end

-- ── Usar ─────────────────────────────────────────────────────────────────────

-- Usa el poder que tiene el piloto, si puede. Lo llama el remoto (jugadores) y
-- ControladorIA (IA).
function ControlPoderes.usar(piloto: Piloto)
	local poder = poderDe[piloto]
	if poder == nil or not enCarrera() then
		return
	end
	local mulita = mulitaGolpeable(piloto)
	if mulita == nil then
		return
	end
	local lista, posicionDe = ordenEnCarrera()
	local posicion = posicionDe[piloto]
	if posicion == nil then
		-- Ya terminó (o no corre): no puede usar poderes.
		return
	end
	-- El pique empieza un duelo de flechas; si no hay rivales cerca (u otro
	-- duelo está en curso), no pasa nada y el poder queda guardado.
	if poder == "Pique" and not ControlDuelo.retar(piloto) then
		return
	end
	-- El triple acierto no va a la vez que un duelo: queda guardado.
	if poder == "TripleAcierto" and (ControlDuelo.enCurso() or mulita:GetAttribute("EnDuelo") == true) then
		return
	end
	poderDe[piloto] = nil
	mulita:SetAttribute("Poder", nil)
	AvisoEfecto:FireAllClients("Poder", mulita, poder)
	-- Misiones diarias ("usa 5 poderes").
	EventosProgreso.avisar(piloto.jugador, "Poderes")
	RegistroVelocidad.anotar(piloto, "usó " .. poder)

	if poder == "Rebuzno" then
		rebuzno(piloto, mulita, lista)
	elseif poder == "Herradura" then
		herradura(piloto, mulita, lista, posicion)
	elseif poder == "Pulgas" then
		pulgas(lista, posicion)
	elseif poder == "Globo" then
		globo(piloto, mulita)
	elseif poder == "Alfalfa" then
		alfalfa(piloto, mulita)
	elseif poder == "Bostezo" then
		bostezo(piloto, mulita, lista)
	elseif poder == "Poncho" then
		poncho(mulita)
	elseif poder == "Bate" then
		bate(mulita, lista, posicion)
	elseif poder == "TripleAcierto" then
		ControlTripleAcierto.empezar(piloto)
	end
end

function ControlPoderes.poderDe(piloto: Piloto): string?
	return poderDe[piloto]
end

-- ── Cajas ────────────────────────────────────────────────────────────────────

local function mostrarCaja(caja: Caja, visible: boolean)
	caja.pieza.Transparency = if visible then Cajas.Transparencia else 1
end

local function revisarCajas()
	if not enCarrera() then
		return
	end
	local ahora = Reloj.ahora()
	for _, caja in cajas do
		if caja.disponibleDesde > 0 and ahora >= caja.disponibleDesde then
			caja.disponibleDesde = 0
			mostrarCaja(caja, true)
		end
	end

	local lista, posicionDe = ordenEnCarrera()
	for _, corredor in lista do
		local piloto = corredor.piloto
		local mulita = mulitaGolpeable(piloto)
		if mulita == nil then
			continue
		end
		for _, caja in cajas do
			if caja.disponibleDesde == 0 and (mulita.Position - caja.pieza.Position).Magnitude <= Cajas.RadioRecoger then
				-- La caja se rompe siempre; el poder toca solo si no tenías uno.
				caja.disponibleDesde = ahora + Cajas.TiempoReaparicion
				mostrarCaja(caja, false)
				if poderDe[piloto] == nil then
					local poder = ReglasPoderes.elegir(
						posicionDe[piloto],
						#lista,
						ConfiguracionPoderes.Lista,
						ConfiguracionPoderes.Pesos,
						aleatorio
					)
					poderDe[piloto] = poder
					mulita:SetAttribute("Poder", poder)
				end
			end
		end
	end
end

-- Al cambiar de fase: fuera de la carrera nadie tiene poderes y todas las cajas
-- vuelven a estar disponibles.
local function alCambiarFase()
	if enCarrera() then
		return
	end
	-- A todos (no solo a los que tienen poder): también se borra la alfalfa.
	for _, piloto in Pilotos.lista() do
		local mulita = ServicioMulitas.obtener(piloto)
		if mulita ~= nil then
			mulita:SetAttribute("Poder", nil)
			mulita:SetAttribute("AlfalfaHasta", nil)
			mulita:SetAttribute("SuenoHasta", nil)
			mulita:SetAttribute("ProtegidaHasta", nil)
		end
	end
	table.clear(poderDe)
	for _, caja in cajas do
		caja.disponibleDesde = 0
		mostrarCaja(caja, true)
	end
end

-- Solo en Studio, para probar: poner el atributo PruebaPoder de EstadoPartida
-- con el nombre de un poder se lo da a todos los jugadores que corren. En el
-- juego publicado no hace nada.
local function alPedirPrueba()
	local poder = EstadoPartida:GetAttribute("PruebaPoder")
	if typeof(poder) ~= "string" then
		return
	end
	EstadoPartida:SetAttribute("PruebaPoder", nil)
	if (ConfiguracionPoderes :: any)[poder] == nil or not enCarrera() then
		return
	end
	for _, piloto in Pilotos.lista() do
		local mulita = mulitaGolpeable(piloto)
		if piloto.jugador ~= nil and mulita ~= nil then
			poderDe[piloto] = poder
			mulita:SetAttribute("Poder", poder)
		end
	end
end

-- Arranca. Se llama una sola vez, desde Principal.
function ControlPoderes.iniciar(mundo: ConstruirPista.Mundo)
	if not ConfiguracionPoderes.Activados then
		return
	end
	local carpetaCajas = Instance.new("Folder")
	carpetaCajas.Name = "CajasPoder"
	carpetaCajas.Parent = Workspace
	carpetaEfectos = Instance.new("Folder")
	carpetaEfectos.Name = "EfectosPoder"
	carpetaEfectos.Parent = Workspace

	-- Las cajas de las tres pistas existen siempre; solo se recogen las de la
	-- pista donde se corre (ahí están las mulitas).
	for _, datos in mundo.pistas do
		for _, posicion in datos.cajas do
			local pieza = piezaAdorno("Caja", Cajas.Color, Enum.PartType.Block, Cajas.Tamano)
			pieza.Material = Enum.Material.Glass
			pieza.Anchored = true
			pieza.Transparency = Cajas.Transparencia
			pieza.Position = posicion
			pieza.Parent = carpetaCajas
			table.insert(cajas, { pieza = pieza, disponibleDesde = 0 })
		end
	end

	RunService.Heartbeat:Connect(revisarCajas)
	EstadoPartida:GetAttributeChangedSignal("Fase"):Connect(alCambiarFase)
	if RunService:IsStudio() then
		EstadoPartida:GetAttributeChangedSignal("PruebaPoder"):Connect(alPedirPrueba)
	end
	Pilotos.alQuitar(function(piloto: Piloto)
		poderDe[piloto] = nil
	end)
	-- El mismo botón sirve para el triple acierto: mientras lo juegas, cada
	-- toque es una respuesta (con la hora en que dice que apretó).
	LimiteMensajes.conectar(UsarPoder, function(jugador: Player, hora: any)
		local piloto = Pilotos.deJugador(jugador)
		if piloto == nil then
			return
		end
		if ControlTripleAcierto.activo(piloto) then
			ControlTripleAcierto.presionar(piloto, hora)
		else
			ControlPoderes.usar(piloto)
		end
	end)
end

return ControlPoderes
