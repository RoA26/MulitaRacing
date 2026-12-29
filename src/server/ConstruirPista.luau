--!strict
-- ConstruirPista
-- Arma el lobby y las pistas con bloques, a partir de ConfiguracionPista:
-- camino, muros, decoración del tema, línea de salida y checkpoints.
-- ¿Por qué por código y no a mano en Studio? Porque así las pistas viven en Git
-- como texto, y cambiar su forma es cambiar unos números.
-- Devuelve los lugares importantes de cada pista (checkpoints, parrilla, cajas…)
-- y del lobby, para que la carrera los use.

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionPoderes = require(ReplicatedStorage.Compartido.ConfiguracionPoderes)
local Pista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local Nombres = require(ReplicatedStorage.Compartido.Nombres)
local PeraltePista = require(ReplicatedStorage.Compartido.PeraltePista)
local VientosPista = require(ReplicatedStorage.Compartido.VientosPista)
local ConstruirPeralte = require(script.Parent.ConstruirPeralte)
local EstadioPista = require(script.Parent.EstadioPista)
local PaisajePista = require(script.Parent.PaisajePista)

local ConstruirPista = {}

-- El tema de una pista, tal como está en ConfiguracionPista.Pistas.
export type Tema = typeof(Pista.Pistas[1])

-- "export type" deja que otros scripts usen este tipo (ConstruirPista.DatosPista).
export type DatosPista = {
	-- Nombre para mostrar ("Pradera").
	nombre: string,
	tema: Tema,
	-- Cada checkpoint: posición sobre el camino, mirando en el sentido de carrera.
	-- El primero es la línea de meta.
	checkpoints: { CFrame },
	-- Lugares de la parrilla de salida, ya listos para aparecer.
	parrilla: { CFrame },
	-- La línea central del camino, punto por punto, en orden de carrera (el
	-- último se une con el primero). La IA la sigue.
	centro: { Vector3 },
	-- Dónde va cada caja de poderes (centro de la caja).
	cajas: { Vector3 },
}

-- Todo lo construido: las pistas, los lugares del lobby y la altura de caída
-- (la misma para todo, porque todo está a la misma altura).
export type Mundo = {
	pistas: { DatosPista },
	lobby: { CFrame },
	alturaCaida: number,
}

-- ── Ayudas de geometría ─────────────────────────────────────────────────────

-- La misma dirección pero sin subir ni bajar, y con largo 1.
local function aplanar(direccion: Vector3): Vector3
	return Vector3.new(direccion.X, 0, direccion.Z).Unit
end

-- Flecha hacia la derecha de quien mira en "direccion" (en el plano).
local function derechaDe(direccion: Vector3): Vector3
	return Vector3.new(-direccion.Z, 0, direccion.X)
end

-- Material por nombre ("Sand" → Enum.Material.Sand). En la configuración van
-- como texto para poder probarla fuera de Roblox. Si el nombre no existe, liso.
local function material(nombre: string): Enum.Material
	local ok, valor = pcall(function()
		return (Enum.Material :: any)[nombre]
	end)
	if ok and typeof(valor) == "EnumItem" then
		return valor :: Enum.Material
	end
	warn("ConfiguracionPista: material desconocido " .. nombre)
	return Enum.Material.SmoothPlastic
end

-- Los materiales de Roblox tienen distinto roce (el hielo resbala). Para que las
-- tres pistas se manejen igual, todo el camino usa el mismo roce.
local fisicaCamino = PhysicalProperties.new(
	Pista.FisicaCamino.Densidad,
	Pista.FisicaCamino.Friccion,
	Pista.FisicaCamino.Elasticidad
)

-- Crea un bloque anclado. Casi todas las piezas de la pista son así.
local function crearBloque(nombre: string, tamano: Vector3, ubicacion: CFrame, color: Color3, padre: Instance): Part
	local bloque = Instance.new("Part")
	bloque.Name = nombre
	bloque.Size = tamano
	bloque.CFrame = ubicacion
	bloque.Color = color
	bloque.Material = Enum.Material.SmoothPlastic
	bloque.CustomPhysicalProperties = fisicaCamino
	-- Anclado: la pista no se cae ni se mueve si la chocan.
	bloque.Anchored = true
	bloque.Parent = padre
	return bloque
end

-- Medidas de un muro: va desde debajo del camino hasta AlturaMuro por encima.
-- Devuelve su alto total y cuánto subir su centro desde el nivel del camino.
-- (La usan los muros de la pista y los del lobby.)
local function medidasMuro(): (number, number)
	local altoTotal = Pista.AlturaMuro + Pista.Grosor
	local subida = (Pista.AlturaMuro - Pista.Grosor) / 2
	return altoTotal, subida
end

-- Pieza que se ve pero no se choca ni se detecta (línea, checkpoints, adornos).
local function hacerFantasma(bloque: BasePart)
	bloque.CanCollide = false
	bloque.CanTouch = false
	bloque.CanQuery = false
end

-- Cuadros blancos y oscuros, alternados, en "filas" × "columnas" sobre un
-- rectángulo de "ancho" × "alto". "ubicacion" es el centro del rectángulo; los
-- cuadros van en su plano X-Y (con grosor en Z).
local function cuadriculado(nombre: string, ubicacion: CFrame, ancho: number, alto: number, grosor: number, filas: number, columnas: number, oscuro: Color3, padre: Instance)
	local lado, altoCuadro = ancho / columnas, alto / filas
	for fila = 1, filas do
		for columna = 1, columnas do
			local x = -ancho / 2 + (columna - 0.5) * lado
			local y = -alto / 2 + (fila - 0.5) * altoCuadro
			local color = if (fila + columna) % 2 == 0 then Pista.ColorLinea else oscuro
			local cuadro = crearBloque(nombre, Vector3.new(lado, altoCuadro, grosor), ubicacion * CFrame.new(x, y, 0), color, padre)
			hacerFantasma(cuadro)
			cuadro.CastShadow = false
		end
	end
end

-- La salida: la línea a cuadros sobre el camino y el arco con el nombre de la
-- pista. "linea" está sobre el camino, mirando en el sentido de carrera.
local function construirSalida(linea: CFrame, nombrePista: string, padre: Instance)
	local Arco = Pista.Arco
	-- La línea, acostada sobre el camino (girada 90° para que los cuadros miren
	-- arriba). Subida media altura: queda apoyada justo sobre el camino.
	cuadriculado("LineaSalida", linea * CFrame.new(0, Pista.AltoLinea / 2, 0) * CFrame.Angles(math.rad(90), 0, 0),
		Pista.Ancho, Pista.GrosorLinea, Pista.AltoLinea, 2, Pista.CuadrosLinea, Arco.ColorCuadroOscuro, padre)

	-- Pilares afuera de los muros, desde debajo del camino.
	local afuera = Pista.Ancho / 2 + Pista.GrosorMuro + Arco.AnchoPilar / 2
	local altoTotal = Arco.AltoPilar + Pista.Grosor
	for _, lado in { -1, 1 } do
		local pilar = crearBloque("Arco", Vector3.new(Arco.AnchoPilar, altoTotal, Arco.AnchoPilar),
			linea * CFrame.new(lado * afuera, Arco.AltoPilar - altoTotal / 2, 0), Arco.ColorPilar, padre)
		hacerFantasma(pilar)
	end

	-- Cartel: dos filas de cuadros y, encima, el nombre de la pista.
	local anchoArco = 2 * afuera + Arco.AnchoPilar
	local altoCuadros = Arco.AltoPilar - Arco.AltoCartel - Arco.AltoCuadros / 2
	cuadriculado("Arco", linea * CFrame.new(0, altoCuadros, 0), anchoArco, Arco.AltoCuadros, 1, 2, Arco.Cuadros, Arco.ColorCuadroOscuro, padre)
	local cartel = crearBloque("Arco", Vector3.new(anchoArco, Arco.AltoCartel, 1.2),
		linea * CFrame.new(0, Arco.AltoPilar - Arco.AltoCartel / 2, 0), Arco.ColorCartel, padre)
	hacerFantasma(cartel)
	-- SurfaceGui pone una pantalla sobre una cara de la pieza. Va en las dos
	-- caras: se lee al llegar a la línea y también desde atrás.
	for _, cara in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local pantalla = Instance.new("SurfaceGui")
		pantalla.Face = cara
		pantalla.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		pantalla.PixelsPerStud = 20
		pantalla.LightInfluence = 0
		pantalla.Parent = cartel
		local texto = Instance.new("TextLabel")
		texto.Size = UDim2.fromScale(1, 1)
		texto.BackgroundTransparency = 1
		texto.Font = Enum.Font.GothamBlack
		texto.TextScaled = true
		texto.TextColor3 = Arco.ColorTexto
		-- Sin string.upper: no sabe pasar a mayúscula la ñ ni las tildes (Cañón).
		texto.Text = nombrePista
		texto.Parent = pantalla
	end
end

-- ── Una pista ───────────────────────────────────────────────────────────────

local function construirUnaPista(tema: Tema, padre: Instance): DatosPista
	local carpeta = Instance.new("Folder")
	carpeta.Name = tema.Nombre
	carpeta.Parent = padre
	local puntos = tema.Puntos
	local cantidad = #puntos

	-- Posición en el mundo del punto número i. Acepta números fuera de rango y
	-- los "da la vuelta": el punto 0 es el último y el punto n+1 es el primero.
	-- Así el circuito queda cerrado sin casos especiales.
	local function punto(i: number): Vector3
		return tema.Origen + puntos[((i - 1) % cantidad) + 1]
	end

	-- ¿El tramo i es parte de una curva con peralte? (Esos los arma
	-- ConstruirPeralte: aquí no llevan camino plano, disco ni muros.)
	local curvasPeralte = if tema.Peralte then tema.Peralte.Curvas else {}
	local function enCurva(i: number): boolean
		return PeraltePista.tramoEnCurva(curvasPeralte, ((i - 1) % cantidad) + 1)
	end

	-- Posición sobre el camino en un lugar (segmento + fracción), mirando hacia
	-- adelante en el plano. En un peralte, sobre la parte inclinada.
	local function cframeEnPista(segmento: number, fraccion: number): CFrame
		local a, b = punto(segmento), punto(segmento + 1)
		local posicion = a:Lerp(b, fraccion)
		posicion += Vector3.new(0, ConstruirPeralte.alturaEn(tema, posicion), 0)
		return CFrame.lookAt(posicion, posicion + aplanar(b - a))
	end

	-- Punto del borde (izquierdo o derecho) a la altura del punto i.
	-- En una curva, el borde se corre en diagonal ("inglete") para que los muros
	-- de los dos tramos se junten justo en la esquina, sin hueco y sin cruzarse.
	local function puntoDelBorde(i: number, lado: number, distancia: number): Vector3
		-- Donde una recta se une con un peralte, el muro de la recta termina
		-- derecho (sin inglete): ahí empieza el muro curvo de ConstruirPeralte,
		-- que sale justo de costado.
		if enCurva(i) and not enCurva(i - 1) then
			return punto(i) + derechaDe(aplanar(punto(i) - punto(i - 1))) * (lado * distancia)
		elseif enCurva(i - 1) and not enCurva(i) then
			return punto(i) + derechaDe(aplanar(punto(i + 1) - punto(i))) * (lado * distancia)
		end
		local normalEntrada = derechaDe(aplanar(punto(i) - punto(i - 1)))
		local normalSalida = derechaDe(aplanar(punto(i + 1) - punto(i)))
		local diagonal = (normalEntrada + normalSalida).Unit
		-- Cuanto más cerrada la curva, más hay que alargar la diagonal.
		local alargue = 1 / diagonal:Dot(normalSalida)
		return punto(i) + diagonal * (lado * distancia * alargue)
	end

	-- Pendiente del segmento i (cuánto sube por cada stud que avanza).
	local function pendiente(i: number): number
		local a, b = punto(i), punto(i + 1)
		return (b.Y - a.Y) / aplanar(b - a).Magnitude
	end

	-- En una curva, entre las puntas de los dos tramos queda un hueco con forma
	-- de cometa en la esquina de afuera. El disco lo tapa en las curvas suaves,
	-- pero en las cerradas (más de ~60°) la punta de la esquina queda más lejos
	-- que el borde del disco (visto en Studio: en el Glaciar, IA que se caían por
	-- ahí). Lo tapamos exacto con dos cuñas (triángulos rectángulos): una pegada
	-- al final del tramo que llega y otra al principio del que sale.
	local function taparEsquina(i: number, materialCamino: Enum.Material)
		local a = punto(i)
		local llega = aplanar(a - punto(i - 1))
		local sale = aplanar(punto(i + 1) - a)
		local coseno = math.clamp(llega:Dot(sale), -1, 1)
		local angulo = math.acos(coseno)
		if angulo < math.rad(1) then
			return
		end
		local medio = Pista.Ancho / 2
		-- Largo del borde de afuera desde la punta de cada tramo hasta la esquina.
		local largo = medio * math.tan(angulo / 2)
		-- El lado de afuera de cada tramo es el contrario al que dobla.
		local afueraLlega = -(sale - llega * coseno).Unit
		local afueraSale = (llega - sale * coseno).Unit
		local nivel = a - Vector3.new(0, Pista.Grosor / 2, 0)
		-- Una WedgePart tiene el ángulo recto atrás y abajo (local Y-, Z+). La
		-- acostamos: su eje X queda vertical (el grosor del camino), un cateto va
		-- hacia el centro del camino (eje Y) y el otro a lo largo del borde (eje Z).
		local cunas = {
			{ recto = nivel + afueraLlega * medio, haciaAfuera = afueraLlega, ejeZ = -llega },
			{ recto = nivel + afueraSale * medio, haciaAfuera = afueraSale, ejeZ = sale },
		}
		for _, datos in cunas do
			local ejeY = -datos.haciaAfuera
			local ejeZ = datos.ejeZ
			local ejeX = ejeY:Cross(ejeZ)
			local centro = datos.recto + ejeY * (medio / 2) - ejeZ * (largo / 2)
			local cuna = Instance.new("WedgePart")
			cuna.Name = "Esquina" .. i
			cuna.Size = Vector3.new(Pista.Grosor, medio, largo)
			cuna.CFrame = CFrame.fromMatrix(centro, ejeX, ejeY, ejeZ)
			cuna.Color = tema.ColorCamino
			cuna.Material = materialCamino
			cuna.CustomPhysicalProperties = fisicaCamino
			cuna.Anchored = true
			cuna.Parent = carpeta
		end
	end

	-- Saltos: en esos tramos, el camino y los muros tienen un hueco. Por tramo,
	-- los pedazos que SÍ se construyen (fracciones del tramo).
	local pedazosDe: { [number]: { { number } } } = {}
	local saltos = tema.Saltos
	if saltos then
		for _, salto in saltos do
			local lista = {}
			if salto.Desde > 0 then
				table.insert(lista, { 0, salto.Desde })
			end
			if salto.Hasta < 1 then
				table.insert(lista, { salto.Hasta, 1 })
			end
			pedazosDe[salto.Tramo] = lista
		end
	end

	-- Camino.
	local materialCamino = material(tema.MaterialCamino)
	for i = 1, cantidad do
		if enCurva(i) then
			continue
		end
		local a, b = punto(i), punto(i + 1)
		-- Cada tramo se alarga un poco en cada punta (Solape) para tapar rendijas,
		-- salvo en la punta donde cambia la pendiente: ahí el pedazo de más
		-- sobresale por encima del tramo vecino y forma un escalón (de 0,1 studs,
		-- pero alcanza para frenar en seco a una mulita, que no tiene roce). Como
		-- la pendiente solo cambia en rectas (ver ConfiguracionPista), ahí los
		-- dos tramos se juntan justo en el borde de arriba y no queda rendija.
		local direccion = (b - a).Unit
		local atras = if math.abs(pendiente(i - 1) - pendiente(i)) < 1e-6 then Pista.Solape / 2 else 0
		local adelante = if math.abs(pendiente(i + 1) - pendiente(i)) < 1e-6 then Pista.Solape / 2 else 0
		local desde, hasta = a - direccion * atras, b + direccion * adelante
		-- Un tramo con salto se arma en pedazos (sin el hueco); los demás, entero.
		local pedazosCamino: { { number } } = pedazosDe[i] or { { 0, 1 } }
		for _, pedazo in pedazosCamino do
			local inicio = if pedazo[1] <= 0 then desde else a:Lerp(b, pedazo[1])
			local fin = if pedazo[2] >= 1 then hasta else a:Lerp(b, pedazo[2])
			local largo = (fin - inicio).Magnitude
			-- lookAt inclina el tramo si a y b están a distinta altura: así salen
			-- solas la rampa y la bajada. Lo bajamos medio grosor para que la cara
			-- de arriba pase justo por los puntos.
			local ubicacion = CFrame.lookAt((inicio + fin) / 2, fin) * CFrame.new(0, -Pista.Grosor / 2, 0)
			local tramo = crearBloque("Tramo" .. i, Vector3.new(Pista.Ancho, Pista.Grosor, largo), ubicacion, tema.ColorCamino, carpeta)
			tramo.Material = materialCamino
		end

		-- En una curva plana, un disco tapa el hueco que dejan los dos tramos.
		-- En los cambios de pendiente no lo ponemos: sobresaldría como un escalón.
		local anterior = punto(i - 1)
		if anterior.Y == a.Y and b.Y == a.Y and not enCurva(i - 1) then
			local diametro = Pista.Ancho * Pista.FactorDiscoCurva
			-- Un cilindro de Roblox está "acostado" sobre el eje X: lo giramos 90°
			-- para que quede como un disco plano.
			local ubicacionDisco = CFrame.new(a - Vector3.new(0, Pista.Grosor / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			local disco = crearBloque("Curva" .. i, Vector3.new(Pista.Grosor, diametro, diametro), ubicacionDisco, tema.ColorCamino, carpeta)
			disco.Shape = Enum.PartType.Cylinder
			disco.Material = materialCamino
			taparEsquina(i, materialCamino)
		end
	end

	-- Muros y decoración encima de los muros.
	local Deco = tema.Decoracion
	local materialMuro = material(tema.MaterialMuro)
	local materialDeco = material(Deco.Material)
	-- Random con semilla fija: la decoración sale igual en cada servidor.
	local azar = Random.new(tema.Semilla)
	local distancia = Pista.Ancho / 2 + Pista.GrosorMuro / 2
	local altoTotal, subida = medidasMuro()
	-- Un muro recto de "a" a "b" (en el borde del tramo i), con su barrera
	-- invisible encima y la decoración.
	local function construirMuro(i: number, a: Vector3, b: Vector3)
		local largo = (b - a).Magnitude
		local ubicacion = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, subida, 0)
		local muro = crearBloque("Muro" .. i, Vector3.new(Pista.GrosorMuro, altoTotal, largo), ubicacion, tema.ColorMuro, carpeta)
		muro.Material = materialMuro

		-- Barrera invisible sobre el muro: lo choca la mulita (para que un
		-- salto no la saque de la pista). Ojo: CanQuery = false no alcanza
		-- para que los rayos no la vean, porque Roblox solo lo respeta en
		-- piezas que no chocan (visto en Studio). El manejo ignora sus caras
		-- paradas porque no cuentan como suelo (ver ReglasVuelco).
		local altoBarrera = Pista.AlturaBarrera - Pista.AlturaMuro
		local ubicacionBarrera = CFrame.lookAt((a + b) / 2, b)
			* CFrame.new(0, (Pista.AlturaMuro + Pista.AlturaBarrera) / 2, 0)
		local barrera = crearBloque("Barrera" .. i, Vector3.new(Pista.GrosorMuro, altoBarrera, largo), ubicacionBarrera, tema.ColorMuro, carpeta)
		barrera.Transparency = 1
		barrera.CanTouch = false
		barrera.CanQuery = false

		-- Una pieza cada Separacion studs, sobre el muro (sin chocar).
		local piezas = math.floor(largo / Deco.Separacion)
		for k = 1, piezas do
			local tamano = azar:NextNumber(Deco.TamanoMinimo, Deco.TamanoMaximo)
			local base = a:Lerp(b, (k - 0.5) / piezas) + Vector3.new(0, Pista.AlturaMuro, 0)
			local color = Deco.Colores[azar:NextInteger(1, #Deco.Colores)]
			local adorno: BasePart
			if Deco.Tipo == "Arbusto" then
				local bola = crearBloque("Arbusto", Vector3.new(tamano, tamano, tamano), CFrame.new(base + Vector3.new(0, tamano / 3, 0)), color, carpeta)
				bola.Shape = Enum.PartType.Ball
				adorno = bola
			elseif Deco.Tipo == "Cristal" then
				-- Cuña alta y angosta, un poco torcida: parece un cristal de hielo.
				local giro = CFrame.Angles(0, azar:NextNumber(0, 2 * math.pi), math.rad(azar:NextNumber(-15, 15)))
				local cuna = Instance.new("WedgePart")
				adorno = cuna
				adorno.Size = Vector3.new(tamano / 3, tamano, tamano / 2)
				adorno.CFrame = CFrame.new(base + Vector3.new(0, tamano / 2, 0)) * giro
				adorno.Color = color
				adorno.Anchored = true
				adorno.Name = "Cristal"
				adorno.Parent = carpeta
			else
				-- "Roca": un bloque torcido al azar.
				local giro = CFrame.Angles(azar:NextNumber(0, math.pi), azar:NextNumber(0, math.pi), 0)
				adorno = crearBloque("Roca", Vector3.new(tamano, tamano * 0.8, tamano), CFrame.new(base + Vector3.new(0, tamano / 3, 0)) * giro, color, carpeta)
			end
			adorno.Material = materialDeco
			hacerFantasma(adorno)
		end
	end

	-- Donde llega o sale un atajo, el muro tiene un hueco del ancho del puente
	-- (y nada más: quien no toma el atajo sigue con su muro). Se guarda por
	-- "tramo:lado" el punto del puente y su ancho.
	local huecos: { [string]: { punto: Vector3, ancho: number } } = {}
	local atajosHuecos = tema.Atajos
	if atajosHuecos then
		for _, atajo in atajosHuecos do
			for _, extremo in { { tramo = atajo.TramoSalida, aqui = atajo.Desde, alla = atajo.Hasta }, { tramo = atajo.TramoLlegada, aqui = atajo.Hasta, alla = atajo.Desde } } do
				-- El lado del tramo que mira hacia el otro extremo del puente.
				local derecha = derechaDe(aplanar(punto(extremo.tramo + 1) - punto(extremo.tramo)))
				local lado = if derecha:Dot(extremo.alla - extremo.aqui) > 0 then 1 else -1
				huecos[extremo.tramo .. ":" .. lado] = { punto = tema.Origen + extremo.aqui, ancho = atajo.Ancho }
			end
		end
	end

	for i = 1, cantidad do
		if enCurva(i) then
			continue
		end
		for _, lado in { -1, 1 } do
			local a = puntoDelBorde(i, lado, distancia)
			local b = puntoDelBorde(i + 1, lado, distancia)
			local hueco = huecos[i .. ":" .. lado]
			local pedazos = pedazosDe[i]
			if pedazos then
				-- Tramo con salto: muro solo donde hay camino.
				for _, pedazo in pedazos do
					construirMuro(i, a:Lerp(b, pedazo[1]), a:Lerp(b, pedazo[2]))
				end
			elseif hueco then
				-- Dos pedazos de muro, uno a cada lado del puente.
				local direccion = (b - a).Unit
				local donde = (hueco.punto - a):Dot(direccion)
				construirMuro(i, a, a + direccion * (donde - hueco.ancho / 2))
				construirMuro(i, a + direccion * (donde + hueco.ancho / 2), b)
			else
				construirMuro(i, a, b)
			end
		end
	end

	-- Las curvas con peralte (solo el Óvalo): camino inclinado y sus muros.
	if tema.Peralte then
		ConstruirPeralte.construir(tema, carpeta, materialCamino, materialMuro, fisicaCamino)
	end

	-- Atajos: un puente angosto, sin muros, a la altura del camino. Va de centro
	-- a centro de los dos tramos que une (la parte que queda encima del camino
	-- es del mismo color y material, así no se nota). Las franjas de lava en
	-- los bordes son solo para avisar el peligro: no chocan.
	-- Un pedazo de puente entre dos distancias (studs desde "desde").
	local function pedazoPuente(numero: number, atajo: any, desde: Vector3, direccion: Vector3, inicio: number, fin: number)
		local a, b = desde + direccion * inicio, desde + direccion * fin
		local ubicacion = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -Pista.Grosor / 2, 0)
		local puente = crearBloque("Atajo" .. numero, Vector3.new(atajo.Ancho, Pista.Grosor, fin - inicio), ubicacion, tema.ColorCamino, carpeta)
		puente.Material = materialCamino
		for _, lado in { -1, 1 } do
			local franja = crearBloque(
				"BordeAtajo" .. numero,
				Vector3.new(Pista.AnchoBordeAtajo, 0.1, fin - inicio),
				ubicacion * CFrame.new(lado * (atajo.Ancho / 2 - Pista.AnchoBordeAtajo / 2), Pista.Grosor / 2 + 0.05, 0),
				Pista.ColorBordeAtajo,
				carpeta
			)
			franja.Material = Enum.Material.CrackedLava
			hacerFantasma(franja)
		end
	end
	local atajos = tema.Atajos
	if atajos then
		for numero, atajo in atajos do
			local desde, hasta = tema.Origen + atajo.Desde, tema.Origen + atajo.Hasta
			local largo = (hasta - desde).Magnitude
			local direccion = (hasta - desde).Unit
			-- Las franjas no van sobre el camino: solo entre los dos muros.
			local adentro = Pista.Ancho / 2
			local rampa = atajo.Rampa
			if rampa == nil then
				pedazoPuente(numero, atajo, desde, direccion, adentro, largo - adentro)
			else
				-- Puente, rampa que sube, hueco y puente otra vez (más abajo
				-- que la punta de la rampa: se sale volando y se cae en él).
				local punta = largo * rampa.Centro
				pedazoPuente(numero, atajo, desde, direccion, adentro, punta - rampa.Largo)
				local pie = desde + direccion * (punta - rampa.Largo)
				local arriba = desde + direccion * punta + Vector3.new(0, rampa.Alto, 0)
				local ubicacion = CFrame.lookAt((pie + arriba) / 2, arriba) * CFrame.new(0, -Pista.Grosor / 2, 0)
				local rampaAtajo = crearBloque("RampaAtajo" .. numero, Vector3.new(atajo.Ancho, Pista.Grosor, (arriba - pie).Magnitude), ubicacion, tema.ColorCamino, carpeta)
				rampaAtajo.Material = materialCamino
				-- Franjas amarillas en la punta: avisan dónde termina.
				local aviso = crearBloque("PuntaRampa" .. numero, Vector3.new(atajo.Ancho, 0.1, 1.5),
					CFrame.lookAt(arriba, arriba + (arriba - pie)) * CFrame.new(0, 0.05, 1), Color3.fromRGB(255, 210, 40), carpeta)
				hacerFantasma(aviso)
				pedazoPuente(numero, atajo, desde, direccion, punta + rampa.Hueco, largo - adentro)
			end
			-- Del puente hasta el centro de cada tramo: camino sin franjas.
			for _, punta in { { 0, adentro }, { largo - adentro, largo } } do
				local a, b = desde + direccion * punta[1], desde + direccion * punta[2]
				local ubicacion = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -Pista.Grosor / 2, 0)
				local tapa = crearBloque("Atajo" .. numero, Vector3.new(atajo.Ancho, Pista.Grosor, punta[2] - punta[1]), ubicacion, tema.ColorCamino, carpeta)
				tapa.Material = materialCamino
			end
			-- Atajo de la última vuelta: una puerta en cada hueco del muro.
			-- Chocan con todos, menos con las mulitas del grupo "UltimaVuelta"
			-- (ver ControlAtajoFinal). El color lo cambia cada cliente.
			if atajo.SoloUltimaVuelta then
				for _, extremo in { { desde, direccion }, { hasta, -direccion } } do
					local centroPuerta = extremo[1] + extremo[2] * (Pista.Ancho / 2 + Pista.GrosorMuro / 2)
					local alto = Pista.AlturaBarrera + Pista.Grosor
					local puerta = crearBloque("PuertaAtajo", Vector3.new(atajo.Ancho, alto, Pista.GrosorMuro),
						CFrame.lookAt(centroPuerta, centroPuerta + extremo[2]) * CFrame.new(0, alto / 2 - Pista.Grosor, 0),
						Pista.ColorPuertaAtajo, carpeta)
					puerta.Material = Enum.Material.ForceField
					puerta.CanQuery = false
					puerta.CollisionGroup = Nombres.GruposChoque.PuertaAtajo
				end
			end
		end
	end

	-- Vientos: lo que se ve (una columna que brilla y rayitas que suben). El
	-- empuje lo calcula el manejo con las mismas medidas (VientosPista).
	for numero, zona in VientosPista.dePista(tema.Nombre) do
		local columna = crearBloque("Viento" .. numero, zona.mitad * 2, zona.ubicacion, Pista.ColorViento, carpeta)
		columna.Material = Enum.Material.Neon
		columna.Transparency = Pista.TransparenciaViento
		columna.CastShadow = false
		hacerFantasma(columna)
		local rayitas = Instance.new("ParticleEmitter")
		rayitas.Name = "Rayitas"
		rayitas.Color = ColorSequence.new(Pista.ColorViento)
		rayitas.LightEmission = 0.4
		rayitas.Transparency = NumberSequence.new(0.2, 1)
		rayitas.Size = NumberSequence.new(1, 0.3)
		rayitas.Lifetime = NumberRange.new(0.8, 1.2)
		rayitas.Speed = NumberRange.new(25, 40)
		rayitas.Rate = Pista.RayitasViento
		rayitas.EmissionDirection = Enum.NormalId.Top
		rayitas.Shape = Enum.ParticleEmitterShape.Box
		rayitas.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		rayitas.Orientation = Enum.ParticleOrientation.VelocityParallel
		rayitas.Parent = columna
	end

	-- Checkpoints.
	local checkpoints: { CFrame } = {}
	for indice, lugar in tema.Checkpoints do
		local ubicacion = cframeEnPista(lugar.Segmento, lugar.Fraccion)
		table.insert(checkpoints, ubicacion)
		if Pista.MostrarCheckpoints then
			local tamano = Vector3.new(Pista.Ancho + 2 * Pista.MargenCheckpoint, Pista.AlturaCheckpoint, 1)
			local pared = crearBloque(
				"Checkpoint" .. indice,
				tamano,
				ubicacion * CFrame.new(0, Pista.AlturaCheckpoint / 2, 0),
				Pista.ColorCheckpoint,
				carpeta
			)
			pared.Transparency = Pista.TransparenciaCheckpoint
			hacerFantasma(pared)
		end
	end

	-- Línea de salida a cuadros (el primer checkpoint) y el arco encima.
	construirSalida(checkpoints[1], tema.Nombre, carpeta)

	-- Parrilla: dos columnas detrás de la línea de salida.
	local Parrilla = Pista.Parrilla
	local parrilla: { CFrame } = {}
	for i = 1, Parrilla.Lugares do
		local filaParrilla = math.ceil(i / 2) - 1 -- 0, 0, 1, 1, 2, 2…
		local lado = if i % 2 == 1 then -1 else 1 -- izquierda, derecha, izquierda…
		-- En el espacio de la línea, +Z es "detrás".
		local desplazamiento = Vector3.new(
			lado * Parrilla.SeparacionLateral,
			Parrilla.AlturaAparicion,
			Parrilla.DistanciaPrimeraFila + filaParrilla * Parrilla.SeparacionFilas
		)
		table.insert(parrilla, checkpoints[1] * CFrame.new(desplazamiento))
	end

	-- Línea central (para la IA).
	local centro: { Vector3 } = {}
	for i = 1, cantidad do
		table.insert(centro, punto(i))
	end

	-- Cajas de poderes: en cada fila, varias cajas a lo ancho del camino.
	local Cajas = ConfiguracionPoderes.Cajas
	local cajas: { Vector3 } = {}
	for _, filaCajas in tema.CajasPoder do
		local desde, hasta = punto(filaCajas.Tramo), punto(filaCajas.Tramo + 1)
		local derecha = derechaDe(aplanar(hasta - desde))
		local base = desde:Lerp(hasta, filaCajas.Fraccion)
		for _, lateral in Cajas.Laterales do
			local lugarCaja = base + derecha * lateral
			local altura = ConstruirPeralte.alturaEn(tema, lugarCaja)
			table.insert(cajas, lugarCaja + Vector3.new(0, altura + Cajas.Altura, 0))
		end
	end

	-- El paisaje de abajo (suelo, árboles, rocas o hielos), lejos del camino.
	PaisajePista.construir(tema, centro, carpeta)

	-- Tribunas, luces y pantalla gigante (solo el Óvalo).
	if tema.Estadio then
		EstadioPista.construir(tema, punto, cantidad, checkpoints[1], carpeta)
	end

	return {
		nombre = tema.Nombre,
		tema = tema,
		checkpoints = checkpoints,
		parrilla = parrilla,
		centro = centro,
		cajas = cajas,
	}
end

-- ── Lobby ───────────────────────────────────────────────────────────────────

-- Un cartel con dos renglones de texto en las dos caras (se lee de los dos
-- lados).
local function textoEnCartel(cartel: BasePart, titulo: string, subtitulo: string, color: Color3)
	for _, cara in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local pantalla = Instance.new("SurfaceGui")
		pantalla.Face = cara
		pantalla.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		pantalla.PixelsPerStud = 20
		pantalla.LightInfluence = 0
		pantalla.Parent = cartel
		-- Cada renglón: texto, letra, dónde empieza y cuánto alto ocupa (en
		-- fracción del cartel).
		local renglones = {
			{ texto = titulo, letra = Enum.Font.GothamBlack, desde = 0.08, alto = 0.6 },
			{ texto = subtitulo, letra = Enum.Font.GothamBold, desde = 0.68, alto = 0.24 },
		}
		for _, r in renglones do
			local texto = Instance.new("TextLabel")
			texto.BackgroundTransparency = 1
			texto.Position = UDim2.fromScale(0.04, r.desde)
			texto.Size = UDim2.fromScale(0.92, r.alto)
			texto.Font = r.letra
			texto.TextScaled = true
			texto.TextColor3 = color
			texto.Text = r.texto
			texto.Parent = pantalla
		end
	end
end

-- Adornos del lobby para que parezca un corral: ruedo de tierra, postes sobre el
-- muro, cartel con el título, fardos de pasto y banderas. "centro" es el centro
-- del piso, al nivel de arriba.
local function decorarLobby(centro: Vector3, carpeta: Folder)
	local Lobby = Pista.Lobby
	local adornos = Instance.new("Folder")
	adornos.Name = "AdornosLobby"

	-- Ruedo: un disco de tierra apenas encima del piso. No choca, así no hay
	-- escalón.
	local ruedo = crearBloque("Ruedo", Vector3.new(0.1, Lobby.DiametroRuedo, Lobby.DiametroRuedo),
		CFrame.new(centro + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2), Lobby.ColorRuedo, adornos)
	ruedo.Shape = Enum.PartType.Cylinder
	ruedo.Material = Enum.Material.Sand
	hacerFantasma(ruedo)

	-- Postes y travesaño sobre los cuatro muros.
	local arriba = Pista.AlturaMuro
	-- Cada muro: su centro (desde el centro del lobby), hacia dónde va y su largo.
	local lados = {
		{ medio = Vector3.new(0, 0, -Lobby.Largo / 2), direccion = Vector3.xAxis, largo = Lobby.Ancho },
		{ medio = Vector3.new(0, 0, Lobby.Largo / 2), direccion = Vector3.xAxis, largo = Lobby.Ancho },
		{ medio = Vector3.new(-Lobby.Ancho / 2, 0, 0), direccion = Vector3.zAxis, largo = Lobby.Largo },
		{ medio = Vector3.new(Lobby.Ancho / 2, 0, 0), direccion = Vector3.zAxis, largo = Lobby.Largo },
	}
	for _, lado in lados do
		local medio, direccion, largo = lado.medio, lado.direccion, lado.largo
		local postes = math.floor(largo / Lobby.SeparacionPostes)
		for k = 0, postes do
			local donde = centro + medio + direccion * (-largo / 2 + k * largo / postes) + Vector3.new(0, arriba + Lobby.AltoPostes / 2, 0)
			local poste = crearBloque("Poste", Vector3.new(0.8, Lobby.AltoPostes, 0.8), CFrame.new(donde), Lobby.ColorPostes, adornos)
			poste.Material = Enum.Material.Wood
			hacerFantasma(poste)
		end
		local altoTravesano = arriba + Lobby.AltoPostes - 0.3
		local travesano = crearBloque("Travesano", Vector3.new(0.5, 0.5, largo),
			CFrame.lookAt(centro + medio + Vector3.new(0, altoTravesano, 0), centro + medio + direccion + Vector3.new(0, altoTravesano, 0)),
			Lobby.ColorPostes, adornos)
		travesano.Material = Enum.Material.Wood
		hacerFantasma(travesano)
	end

	-- Cartel con el título, afuera del muro del frente (las mulitas aparecen
	-- mirando hacia -Z).
	local zCartel = centro.Z - Lobby.Largo / 2 - 4
	for _, lado in { -1, 1 } do
		local x = lado * (Lobby.AnchoCartel / 2 - 2)
		local alto = Lobby.AltoPatasCartel + Lobby.AltoCartel
		local pata = crearBloque("PataCartel", Vector3.new(1.2, alto, 1.2),
			CFrame.new(centro.X + x, centro.Y + alto / 2, zCartel), Lobby.ColorPostes, adornos)
		pata.Material = Enum.Material.Wood
		hacerFantasma(pata)
	end
	local cartel = crearBloque("Cartel", Vector3.new(Lobby.AnchoCartel, Lobby.AltoCartel, 0.8),
		CFrame.new(centro.X, centro.Y + Lobby.AltoPatasCartel + Lobby.AltoCartel / 2, zCartel), Lobby.ColorCartel, adornos)
	cartel.Material = Enum.Material.WoodPlanks
	hacerFantasma(cartel)
	textoEnCartel(cartel, Lobby.Titulo, Lobby.Subtitulo, Lobby.ColorTextoCartel)

	-- En cada esquina: fardos de pasto adentro y una bandera afuera.
	local esquinas = { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1) }
	for indice, e in esquinas do
		local adentro = centro + Vector3.new(e.X * (Lobby.Ancho / 2 - 6), 0, e.Z * (Lobby.Largo / 2 - 5))
		for k, corrida in { Vector3.new(0, 1.75, 0), Vector3.new(-e.X * 6.5, 1.75, 0), Vector3.new(-e.X * 3.2, 5.25, 0) } do
			local fardo = crearBloque("Fardo", Vector3.new(6, 3.5, 4), CFrame.new(adentro + corrida) * CFrame.Angles(0, math.rad((k - 2) * 4), 0),
				Lobby.ColorFardo, adornos)
			fardo.Material = Enum.Material.Grass
		end
		local afuera = centro + Vector3.new(e.X * (Lobby.Ancho / 2 + 3), 0, e.Z * (Lobby.Largo / 2 + 3))
		local mastil = crearBloque("Mastil", Vector3.new(0.6, Lobby.AltoMastil, 0.6), CFrame.new(afuera + Vector3.new(0, Lobby.AltoMastil / 2, 0)),
			Color3.fromRGB(230, 230, 235), adornos)
		hacerFantasma(mastil)
		local color = Lobby.ColoresBanderas[((indice - 1) % #Lobby.ColoresBanderas) + 1]
		local bandera = crearBloque("Bandera", Vector3.new(0.2, 3.5, 6),
			CFrame.new(afuera + Vector3.new(0, Lobby.AltoMastil - 2, 3.3)), color, adornos)
		bandera.Material = Enum.Material.Fabric
		hacerFantasma(bandera)
	end

	adornos.Parent = carpeta
end

local function construirLobby(carpeta: Folder): { CFrame }
	local Lobby = Pista.Lobby
	local centro = Pista.Origen + Lobby.Centro

	crearBloque(
		"PisoLobby",
		Vector3.new(Lobby.Ancho, Pista.Grosor, Lobby.Largo),
		CFrame.new(centro - Vector3.new(0, Pista.Grosor / 2, 0)),
		Pista.ColorLobby,
		carpeta
	)

	-- Cuatro muros alrededor: {desplazamiento del centro, tamaño}.
	local altoTotal, subida = medidasMuro()
	local muros = {
		{ Vector3.new(0, subida, -Lobby.Largo / 2), Vector3.new(Lobby.Ancho, altoTotal, Pista.GrosorMuro) },
		{ Vector3.new(0, subida, Lobby.Largo / 2), Vector3.new(Lobby.Ancho, altoTotal, Pista.GrosorMuro) },
		{ Vector3.new(-Lobby.Ancho / 2, subida, 0), Vector3.new(Pista.GrosorMuro, altoTotal, Lobby.Largo) },
		{ Vector3.new(Lobby.Ancho / 2, subida, 0), Vector3.new(Pista.GrosorMuro, altoTotal, Lobby.Largo) },
	}
	for _, muro in muros do
		local bloque = crearBloque("MuroLobby", muro[2], CFrame.new(centro + muro[1]), Pista.ColorMuroLobby, carpeta)
		bloque.Material = Enum.Material.WoodPlanks
	end

	decorarLobby(centro, carpeta)

	-- Lugares en filas, centrados en la plataforma, mirando hacia -Z.
	local lugares: { CFrame } = {}
	local filas = math.ceil(Lobby.Lugares / Lobby.Columnas)
	for i = 1, Lobby.Lugares do
		local columna = (i - 1) % Lobby.Columnas
		local filaLobby = math.floor((i - 1) / Lobby.Columnas)
		local x = (columna - (Lobby.Columnas - 1) / 2) * Lobby.Separacion
		local z = (filaLobby - (filas - 1) / 2) * Lobby.Separacion
		table.insert(lugares, CFrame.new(centro + Vector3.new(x, Lobby.AlturaAparicion, z)))
	end
	return lugares
end

-- Construye todo y devuelve los datos. Se llama una sola vez.
function ConstruirPista.construir(): Mundo
	-- La plantilla de Roblox trae un piso gris enorme (Baseplate) y un lugar de
	-- aparición (SpawnLocation). No se usan (no hay personajes: cada uno maneja
	-- su mulita) y el piso gris se veía debajo de las pistas, tapando el paisaje.
	for _, nombre in { "Baseplate", "SpawnLocation" } do
		local sobra = Workspace:FindFirstChild(nombre)
		if sobra ~= nil then
			sobra:Destroy()
		end
	end

	-- Los grupos de choque del atajo de la última vuelta (las puertas los
	-- usan al construirse; ControlAtajoFinal pone las mulitas en el suyo).
	for _, grupo in Nombres.GruposChoque do
		if not PhysicsService:IsCollisionGroupRegistered(grupo) then
			PhysicsService:RegisterCollisionGroup(grupo)
		end
	end
	PhysicsService:CollisionGroupSetCollidable(Nombres.GruposChoque.PuertaAtajo, Nombres.GruposChoque.UltimaVuelta, false)
	-- Los adornos no chocan con nada: ni con el mundo ("Default"), ni con
	-- los otros grupos, ni entre ellos.
	local adornos = Nombres.GruposChoque.Adornos
	PhysicsService:CollisionGroupSetCollidable(adornos, "Default", false)
	for _, grupo in Nombres.GruposChoque do
		PhysicsService:CollisionGroupSetCollidable(adornos, grupo, false)
	end

	local carpeta = Instance.new("Folder")
	carpeta.Name = "Pistas"

	local lobby = construirLobby(carpeta)
	local pistas: { DatosPista } = {}
	for _, tema in Pista.Pistas do
		table.insert(pistas, construirUnaPista(tema, carpeta))
	end

	-- La ponemos en el mundo al final, de una sola vez: así los jugadores no ven
	-- las pistas armándose pieza por pieza.
	carpeta.Parent = Workspace

	return {
		pistas = pistas,
		lobby = lobby,
		alturaCaida = Pista.Origen.Y - Pista.AlturaCaida,
	}
end

return ConstruirPista
