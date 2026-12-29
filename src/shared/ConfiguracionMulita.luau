--!strict
-- ConfiguracionMulita
-- Aquí viven todos los números que deciden cómo se mueve una mulita y cómo
-- funciona su galope.
-- ¿Por qué en un archivo aparte? Para ajustar el juego cambiando un número aquí,
-- sin tener que buscar y tocar la lógica (donde es fácil romper algo).
-- Está en "shared" porque lo necesitan el servidor (para crear las mulitas y
-- validar el galope) y el cliente (para los controles y la pantalla).

-- Un "tipo" es un molde: dice qué campos debe tener una tabla y de qué clase es
-- cada uno. Lo usamos porque hay dos turbos (perfecto y débil) que deben tener
-- exactamente los mismos campos. Si a uno le falta un campo o tiene un nombre mal
-- escrito, --!strict lo marca en rojo antes de jugar.
type Turbo = {
	-- Studs por segundo que se suman a la velocidad máxima mientras dura.
	VelocidadExtra: number,
	-- Segundos que dura el turbo.
	Duracion: number,
}

-- ── Manejo ──────────────────────────────────────────────────────────────────
-- Manejo arcade: no simulamos patas ni ruedas. Calculamos directamente qué
-- velocidad debería tener la mulita, porque así se siente ágil y predecible.
local Manejo = {
	-- Velocidad máxima hacia adelante, en studs por segundo.
	VelocidadMaxima = 45,

	-- Velocidad máxima marcha atrás. Baja a propósito: retroceder sirve para
	-- salir de un choque, no para correr.
	VelocidadMaximaReversa = 15,

	-- Cuánta velocidad gana por segundo con W apretada (studs/s²).
	-- Con 30 tarda un segundo y medio en llegar a la velocidad máxima.
	Aceleracion = 30,

	-- Cuánta velocidad pierde por segundo al apretar S mientras va hacia adelante.
	-- Es más alto que Aceleracion porque frenar tiene que sentirse firme.
	Frenado = 60,

	-- Cuánta velocidad pierde por segundo sin apretar nada (el "roce" con el suelo).
	-- Sin esto la mulita seguiría deslizando para siempre al soltar W.
	Friccion = 12,

	-- Grados por segundo que gira con A/D a buena velocidad.
	-- 120 = media vuelta en un segundo y medio.
	VelocidadGiro = 120,

	-- Debajo de esta velocidad la mulita gira menos, y quieta no gira.
	-- Así no puede dar vueltas en el lugar como un trompo.
	VelocidadParaGiroCompleto = 10,

	-- Qué tan rápido la mulita deja de deslizar y vuelve a ir hacia donde apunta.
	-- Número alto = casi no derrapa; número bajo = derrapa mucho.
	-- Con 5, el derrape de una curva se va en poco más de medio segundo: se nota,
	-- pero no te saca de la pista.
	Agarre = 5,

	-- Cuánto la empujan las bajadas (y la frenan las subidas).
	-- 0 = las pendientes no afectan; 1 = las siente con toda la fuerza.
	EmpujePendientes = 0.5,

	-- ── Peraltes (curvas inclinadas de costado, solo el Óvalo del Pelero) ──
	-- En una curva inclinada, la mulita (que no tiene roce) resbalaría hacia
	-- abajo. Con 1 se descuenta todo ese resbalón; con 0 se resbala como antes.
	CompensacionPeralte = 1,
	-- Solo se corrige la subida de costado si el suelo es al menos así de
	-- "plano" (normal.Y; 0,3 ≈ 72°): con algo más parado que eso (un muro
	-- que tocó el rayo) dividir por normal.Y daría números enormes.
	NormalMinimaPeralte = 0.3,
	-- La parte alta (muy inclinada) da velocidad extra: hasta esto (studs/s)
	-- con una inclinación de costado de PeralteInclinacionCompleta o más (es
	-- el seno del ángulo: 0,5 = 30°). Menos inclinada, menos extra.
	PeralteVelocidadExtra = 8,
	PeralteInclinacionCompleta = 0.5,
	-- El extra sube rápido en la curva (studs/s por segundo) y, al salir, se
	-- pierde de a poco: así por arriba se sale más rápido a la recta.
	PeralteSubida = 12,
	PeralteDecaimiento = 2,

	-- Cuántos studs por debajo de las patas buscamos el suelo.
	-- Si no hay suelo a esa distancia, la mulita está en el aire y no se puede
	-- acelerar ni girar (no hay de dónde empujar).
	DistanciaSuelo = 1.5,

	-- Para decidir si va hacia adelante o marcha atrás, miramos qué parte de su
	-- velocidad va en la dirección en que apunta. Si esa parte es menor que esta
	-- proporción (0,5 = la mitad), está yendo de costado (derrapando) y mantenemos
	-- el sentido que traía. Sin esto, un derrape fuerte podía confundirse con
	-- marcha atrás y dar vuelta la mulita de golpe.
	ProporcionCambioSentido = 0.5,

	-- Por debajo de esta velocidad (studs/s) consideramos que la mulita está
	-- quieta: su dirección de movimiento no es confiable (podría apuntar a
	-- cualquier lado por un temblor de la física).
	VelocidadCasiQuieta = 0.1,

	-- Si al mezclar dos direcciones el resultado mide menos que esto, es que eran
	-- opuestas y se anularon: se usa directamente la dirección nueva.
	LargoMinimoDireccion = 0.001,
}

-- ── Estamina ────────────────────────────────────────────────────────────────
-- La estamina es lo que "paga" el galope. Existe para que el turbo sea una
-- decisión (¿lo uso en esta recta o lo guardo?) y no algo que se aprieta sin parar.
local Estamina = {
	-- Estamina con la barra llena.
	Maxima = 100,

	-- Cuánta se recarga por segundo. Con 12, la barra vacía se llena en unos
	-- 8 segundos: alcanza para 2 o 3 galopes por vuelta, no para uno en cada recta.
	RecargaPorSegundo = 12,

	-- Cuánto cuesta cada galope. Se cobra al EMPEZAR (al aparecer el anillo), no
	-- al terminar: si no, alguien podría abrir el anillo y cancelarlo gratis para
	-- practicar el ritmo en medio de la carrera.
	CostoGalope = 35,
}

-- ── Galope ──────────────────────────────────────────────────────────────────
-- Los turbos se escriben como variables con ": Turbo" para que --!strict revise
-- que tengan todos los campos del molde.

-- Turbo al apretar justo a tiempo: la gran recompensa.
local TurboPerfecto: Turbo = {
	VelocidadExtra = 30,
	Duracion = 1.5,
}

-- Turbo al adelantarte o atrasarte: ayuda, pero bastante menos.
-- Debe valer la pena igual; si no, nadie se arriesgaría a galopar.
local TurboDebil: Turbo = {
	VelocidadExtra = 12,
	Duracion = 1,
}

local Galope = {
	-- Segundos que tarda el anillo en cerrarse sobre el círculo.
	-- El momento "perfecto" es justo cuando termina de cerrarse.
	DuracionAnillo = 1,

	-- Cuánto te puedes adelantar o atrasar (en segundos) y que igual cuente como
	-- perfecto. Es generoso a propósito: el servidor mide el tiempo entre dos
	-- mensajes que viajan por internet, y el lag lo puede mover un poco.
	VentanaPerfecta = 0.1,

	-- Segundos que deben pasar desde el primer toque para que el segundo cuente.
	-- Si aprietas antes, el galope se pierde (y la estamina ya se gastó).
	-- Existe para que un doble toque rapidísimo no dé un turbo débil sin esfuerzo:
	-- sin esto, convendría apretar dos veces seguidas siempre.
	TiempoMinimoConfirmacion = 0.4,

	-- Después de que el anillo se cierra, cuántos segundos más tienes para apretar.
	-- Si apretas en ese rato sale un turbo débil; si no aprietas, el galope se pierde
	-- (y la estamina ya se gastó). Así dejar pasar el momento tiene un costo.
	TiempoMaximoAtraso = 0.4,

	-- Segundos de espera desde que termina un turbo hasta poder empezar otro galope.
	-- Evita encadenar turbos uno detrás de otro si tienes mucha estamina.
	EsperaEntreGalopes = 1.5,

	-- Qué tan rápido sube la velocidad al activarse el turbo (studs/s²).
	-- Mucho más alta que la aceleración normal para que el empujón se sienta.
	AceleracionTurbo = 90,

	-- Los dos turbos están definidos arriba.
	Perfecto = table.freeze(TurboPerfecto),
	Debil = table.freeze(TurboDebil),
}

-- ── Validación de velocidad (servidor) ──────────────────────────────────────
-- El jugador mueve su propia mulita, así que un tramposo podría ir más rápido.
-- El servidor compara su velocidad (la reportada y la que mide él mismo) con la
-- permitida y, si se pasa, la devuelve a donde estaba antes.
local ValidacionVelocidad = {
	-- Qué hace la validación cuando algo no cuadra:
	--   "Castigar" = la mulita vuelve atrás y se escribe un informe;
	--   "SoloRegistrar" = solo se escribe el informe, sin castigar (para las
	--   primeras pruebas con personas: así un castigo sin trampa no le arruina
	--   la carrera a nadie, y queda anotado para entenderlo).
	-- ANTES DE ABRIR EL JUEGO AL PÚBLICO hay que volver a "Castigar" (ver
	-- docs/para-publicar.md). Cualquier otro texto cuenta como "Castigar".
	Modo = "SoloRegistrar",

	-- El registro (RegistroVelocidad): cuántas cosas recuerda de cada jugador,
	-- de cuántos segundos para atrás las pone en el informe, cuántos segundos
	-- espera para volver a anotar lo mismo (el toque de una IA se repite en
	-- cada cuadro; en la parrilla las vecinas se tocan todo el tiempo),
	-- cuántos segundos espera entre dos informes del mismo jugador (una trampa
	-- sostenida salta cada 0,1 s; las de en medio solo se cuentan) y cuántos
	-- informes guarda para leer desde Studio.
	MaximoEventosRegistro = 12,
	VentanaRegistro = 10,
	EsperaMismoEvento = 2,
	EsperaEntreInformes = 2,
	MaximoInformes = 20,

	-- La velocidad permitida se multiplica por esto, para dejar margen a choques,
	-- bajadas y a que la velocidad que ve el servidor llega con lag y "a saltos".
	MargenProporcional = 1.2,

	-- Y además se le suman estos studs/s, para que a velocidades bajas el margen
	-- no sea ridículamente chico.
	MargenFijo = 8,

	-- Segundos después de terminar un turbo en que se sigue permitiendo toda su
	-- velocidad extra. Igual a VentanaMedicion: la medición promedia los
	-- últimos segundos, que todavía incluyen el turbo. Después, lo permitido
	-- baja de a poco (ver FrenadoMinimo).
	GraciaTrasTurbo = 2,

	-- Studs/s por segundo: lo más lento que frena una mulita que va más rápido
	-- que la máxima (acelerando, en la bajada de la pista: Manejo.Aceleracion
	-- menos el empuje de la bajada, 30 - 14,5). Pasada la gracia, lo permitido
	-- de un turbo o un empujón baja a este ritmo. Más chico = más tolerante.
	FrenadoMinimo = 15,

	-- Segundos seguidos con la velocidad reportada por encima del límite antes
	-- de castigar. Un choque puede lanzar la mulita un instante; eso no es trampa.
	TiempoTolerancia = 0.5,

	-- Si la velocidad reportada pasa de la permitida multiplicada por esto, se
	-- castiga casi al instante. Sirve contra golpes cortísimos de velocidad para
	-- lanzar a otros. Un choque normal no llega al doble.
	FactorExtremo = 2,
	-- ...pero solo si dura más que estos segundos. Visto en Studio: un choque
	-- puede dar un solo cuadro muy rápido (la física separa dos mulitas que se
	-- metieron una en otra) y eso castigaba sin trampa. 0,1 s son unos 6
	-- cuadros: deja pasar ese instante y un tramposo igual cae enseguida.
	TiempoExtremo = 0.1,

	-- Segundos de recorrido sobre los que el servidor mide la velocidad real.
	-- Más largo = menos castigos por error cuando hay lag, pero el tramposo
	-- tarda un poco más en ser descubierto (y vuelve más atrás).
	VentanaMedicion = 2,
	-- Segundos después de un duelo de flechas en que todavía no se castiga
	-- (solo se anota): ver ValidarVelocidad.hayDuelo.
	GraciaTrasDuelo = 2,
	-- Si la posición llega exactamente igual que la anterior y la mulita iba a
	-- más de esto (studs/s), es un dato viejo por conexión lenta: no cuenta
	-- como muestra nueva (ver ReglasVelocidad.revisar).
	RapidezDatoViejo = 1,

	-- ── Autorizaciones ──
	-- Cuando el servidor empuja o lanza una mulita (poderes, golpes), autoriza
	-- que vaya más rápido un rato (ver ReglasVelocidad). Estos son los topes de
	-- una sola autorización: studs/s extra y segundos.
	ExtraMaximoAutorizado = 150,
	DuracionMaximaAutorizacion = 10,
	-- Segundos después de vencer una autorización en que sigue contando entera
	-- (la medición promedia VentanaMedicion segundos). Después baja de a poco,
	-- como la de un turbo (FrenadoMinimo).
	GraciaTrasAutorizacion = 2,
	-- Segundos que se suman a la autorización de un empujón, además de lo que
	-- dura: margen por si la mulita tarda en recuperar el agarre.
	MargenTrasImpulso = 0.5,
	-- Segundos después del último toque de una IA en que su empuje sigue
	-- contando entero (más corta que GraciaTrasAutorizacion: lo que deja un
	-- choque no dura, y así un toque no sirve para ir más rápido un buen rato).
	GraciaTrasEmpuje = 0.5,
	-- Studs que puede moverse una mulita de más, en la ventana de medición,
	-- de lo que explica su propia velocidad (redondeos, la física separando
	-- dos piezas encimadas). Un teletransporte se mueve mucho más.
	MargenTeletransporte = 15,
	-- Empujada por una IA: una IA cuyo centro está a menos de estos studs de
	-- la mulita del jugador la está tocando (la caja mide 3 × 4 × 6), y si va
	-- más rápido que la máxima, la puede arrastrar a su velocidad.
	DistanciaEmpuje = 8,
	-- Segundos que dura esa autorización desde el último cuadro en que se
	-- tocaron (después cuenta GraciaTrasAutorizacion y baja de a poco). Cubre
	-- el vuelo de una cresta: empujada justo antes, no puede frenar en el aire.
	DuracionEmpuje = 1,
	-- Studs/s que se autorizan siempre que una IA la toca, aunque la IA vaya
	-- despacio: el choque mismo puede lanzarla (visto en Studio en la largada:
	-- de 14 a 77 con una IA que recién arrancaba). Se suman a lo que la IA va
	-- de más.
	ExtraChoque = 20,
}

-- ── Súper turbo ─────────────────────────────────────────────────────────────
-- El turbo enorme del premio de GO BEYOND (ControlGalope.darSuperTurbo).
-- MaxSpeed da un turbo más chico (ConfiguracionPoderes.MaxSpeed).
local SuperTurbo = {
	VelocidadExtra = 60,
	Duracion = 4,
	-- La estela arcoíris que deja la mulita (la ven todos).
	AnchoEstela = 2.5,
	DuracionEstela = 0.6,
}

-- ── Pique ───────────────────────────────────────────────────────────────────
-- Una pasiva que se carga galopando (ver ReglasPique). Al llenarse se activa
-- sola y por un rato se puede galopar el doble de seguido.
local Pique = {
	-- La carga va de 0 a Maxima. Cuánto suma cada galope (perdido no suma).
	Maxima = 100,
	PorPerfecto = 25,
	PorDebil = 12,
	-- Segundos que dura activo.
	Duracion = 12,
	-- Con el pique activo: la espera entre galopes se multiplica por esto
	-- (la mitad) y la estamina se recarga por esto otro (el doble). Hay que
	-- cambiar las dos: lo que más demora entre galopes es la estamina (35 de
	-- costo a 12 por segundo son unos 3 s, contra 1,5 s de espera).
	FactorEspera = 0.5,
	FactorRecarga = 2,
}

-- ── Apariencia ──────────────────────────────────────────────────────────────
-- La caja de choque, igual para todas las mulitas (es invisible: lo que se ve son
-- las piezas del modelo elegido, ver ConfiguracionMulitas).
local Apariencia = {
	-- Vector3 guarda tres números: ancho, alto y largo (en studs).
	-- Más largo que ancho para que se note hacia dónde mira.
	Tamano = Vector3.new(3, 4, 6),

	-- Color3 guarda un color. Este es un marrón como el pelo de una mula.
	Color = Color3.fromRGB(120, 80, 50),
}

-- ── Física ──────────────────────────────────────────────────────────────────
local Fisica = {
	-- Qué tan pesada es la mulita por cada stud cúbico (el agua es 1).
	-- Algo liviana para que los choques entre mulitas la desvíen sin frenarla en seco.
	Densidad = 0.7,

	-- Qué tan rápido la mulita gira su cuerpo hacia donde le indicamos.
	-- Alto = responde al instante; bajo = se siente pesada y tarda en girar.
	RespuestaOrientacion = 60,
}

-- ── Aparición ───────────────────────────────────────────────────────────────
local Aparicion = {
	-- Dónde aparece una mulita si la partida todavía no dijo dónde.
	-- Normalmente no se usa: aparecen en el lobby (ver ConfiguracionPista).
	PosicionDeRespaldo = Vector3.new(0, 110, 0),

	-- Segundos que tarda en volver a aparecer una mulita que se cayó del mapa.
	EsperaReaparicion = 2,

	-- Segundos que la mulita queda anclada (quieta) después de teletransportarla.
	-- Da tiempo a que la nueva posición llegue a la computadora del jugador antes
	-- de devolverle el control; si no, su física podría "pisarla" con la vieja.
	TiempoAncladaAlColocar = 0.5,

	-- Segundos de espera entre dos pedidos de reaparecer (tecla Retroceso, Y o VOLVER).
	-- Sin esto, alguien podría usarla para teletransportarse una y otra vez.
	EsperaReaparicionManual = 5,

	-- Segundos que una mulita puede estar sobre el vacío (sin pista debajo) antes
	-- de reaparecer. Una caída real llega a la altura de caída en ~0,5 s; más
	-- tiempo es alguien que anuló la gravedad para cortar camino por el aire.
	TiempoMaximoSobreVacio = 2,
	-- Lo mismo dentro de un viento (los saltos del Cielo): ahí se vuela de
	-- verdad, más tiempo (a 20 studs/s el salto largo dura ~6 s). Si alguien
	-- queda flotando quieto, reaparece igual.
	TiempoMaximoEnViento = 9,
	-- Cuánto por encima del techo del viento sigue contando como "en el
	-- viento" (las mulitas flotan justo en el techo, entrando y saliendo).
	MargenSobreViento = 30,

	-- Largo máximo del rayo que busca pista debajo de la mulita. Más arriba que
	-- esto sobre la altura de caída no hay nada legítimo: cuenta como vacío.
	LargoMaximoRayoVacio = 1000,
}

-- ── Vuelcos ─────────────────────────────────────────────────────────────────
-- Para que la carromula nunca dé la vuelta ni quede parada de trompa (ver
-- ReglasVuelco y ManejoArcade).
local Vuelco = {
	-- El rayo que busca el suelo solo cuenta como suelo lo que sea al menos así
	-- de "plano" (normal.Y; 0,6 ≈ 53°). Las caras casi paradas que a veces toca
	-- en el borde de una rampa (el extremo de un bloque inclinado) no son
	-- suelo: antes la mulita copiaba esa inclinación y quedaba de trompa. El
	-- peralte más empinado (~33°) da 0,84 y las rampas ~0,97: siguen contando.
	NormalMinimaSuelo = 0.6,
	-- En el aire se endereza sola: mira hacia su rumbo y solo cabecea un poco
	-- según el salto (trompa arriba al subir, abajo al caer), hasta estos
	-- grados.
	InclinacionMaximaAire = 15,
	-- Qué tan rápido se endereza en el aire (como RespuestaOrientacion, pero
	-- más bajo para que sea suave y no un latigazo).
	RespuestaAire = 10,
	-- Red de seguridad (servidor): "volcada" = su arriba apunta menos que esto
	-- hacia el cielo (0,6 ≈ 53° de inclinación). Quieta y derecha (largada,
	-- frenando) nunca cuenta.
	ArribaMinimo = 0.6,
	-- Segundos volcada antes de enderezarla.
	TiempoVolcada = 1.5,
	-- Al enderezarla, cuánto queda por encima del suelo (studs, además de la
	-- mitad de su alto), para no nacer metida en el piso.
	AlturaAlEnderezar = 0.5,
}

-- ── Interfaz del galope ─────────────────────────────────────────────────────
-- Tamaños en píxeles de pantalla.
local Interfaz = {
	-- Barra de estamina. Va dentro del cartel del velocímetro (su posición
	-- está en ConfiguracionInterfaz.Velocimetro), así que debe caber en él.
	AnchoBarra = 110,
	AltoBarra = 14,

	-- Círculo fijo (la meta) y anillo que se cierra sobre él.
	TamanoCirculo = 90,
	-- El anillo empieza este número de veces más grande que el círculo.
	EscalaInicialAnillo = 3,
	GrosorLinea = 5,
	-- Separación entre el borde de arriba del velocímetro y el círculo. El
	-- círculo se mide desde abajo (no como fracción de la pantalla) para que en
	-- una pantalla baja, como la de un celular, no quede encima del velocímetro.
	SeparacionCirculo = 24,

	-- Mensaje del resultado ("¡Galope perfecto!").
	TamanoTexto = 32,
	-- Caja del mensaje: más ancha y alta que el texto para que no se corte.
	AnchoMensaje = 400,
	AltoMensaje = 42,
	TiempoMensaje = 1.2,
	-- Al acertar un galope, el círculo suelta un "pulso": un aro que crece y se
	-- desvanece. Es lento y suave (no un destello) y no aparece con efectos
	-- reducidos.
	DuracionPulso = 0.45,
	EscalaPulso = 1.8,
	-- El mensaje aparece un poco más grande y se acomoda a su tamaño ("pop").
	EscalaPopMensaje = 1.3,
	DuracionPopMensaje = 0.2,

	-- Colores. Verde para "listo / perfecto", gris para "todavía no".
	ColorFondoBarra = Color3.fromRGB(40, 40, 40),
	ColorEstamina = Color3.fromRGB(90, 200, 90),
	ColorEstaminaInsuficiente = Color3.fromRGB(130, 130, 130),
	ColorCirculo = Color3.fromRGB(255, 255, 255),
	ColorAnillo = Color3.fromRGB(255, 200, 60),
	ColorPerfecto = Color3.fromRGB(90, 230, 90),
}

-- ── Cámara ──────────────────────────────────────────────────────────────────
-- Dos vistas: tercera persona (desde atrás y arriba, la de siempre) y primera
-- persona (desde los ojos del conductor). Se cambia con T, R1 del mando o el
-- botón VISTA, y en Opciones.
local Camara = {
	-- Tercera persona: studs detrás de la mulita y por encima de ella. Alta y
	-- mirando un poco hacia abajo para que tu mulita se vea por encima de la
	-- carreta y del conductor (con 21 y 8,5, visto en Studio, solo se veían
	-- las orejas).
	Distancia = 18,
	Altura = 12.5,
	-- Durante la cuenta regresiva (en la parrilla), más cerca: así el
	-- carromula de la fila de atrás queda detrás de la cámara.
	DistanciaCuenta = 12,
	-- El punto al que mira la cámara: esta altura sobre la mulita y estos
	-- studs por delante de ella (así la mulita queda en la parte de abajo de
	-- la pantalla y se ve más pista).
	AlturaMirada = 1,
	AdelanteMirada = 6,
	-- Qué tan rápido la cámara alcanza su lugar. Bajo = más suave pero más
	-- atrasada en las curvas; alto = pegada a la mulita pero más brusca.
	Suavizado = 8,
	-- Campo de visión en grados. Se abre durante el turbo para que se SIENTA la
	-- velocidad (un truco clásico de los juegos de carreras).
	CampoVisionNormal = 70,
	CampoVisionTurbo = 85,
	-- Durante el súper turbo, más abierto todavía (con efectos reducidos se
	-- queda en el del turbo normal).
	CampoVisionSuperTurbo = 95,
	-- Súper turbo: la cámara se mece de un lado al otro (inclinación en
	-- grados) y el campo de visión "respira" (más y menos grados). Un vaivén
	-- lento (PeriodoVaiven segundos ida y vuelta), sin sacudidas. Con efectos
	-- reducidos no hay nada de esto.
	InclinacionSuperTurbo = 6,
	RespiracionSuperTurbo = 4,
	PeriodoVaiven = 2.4,
	-- Segundos que tarda el vaivén en aparecer y en irse.
	TransicionVaiven = 0.6,
	-- Si la cámara queda más lejos que esto de su lugar ideal (porque la mulita
	-- se teletransportó), salta directo en vez de viajar suavemente.
	DistanciaSalto = 80,
	-- Si la mirada aplanada mide menos que esto, la mulita apunta casi recto
	-- arriba o abajo: usamos una dirección fija para no girar la cámara al azar.
	LargoMinimoMirada = 0.01,
	-- Si hay una pared entre la mulita y el lugar ideal de la cámara (en las
	-- curvas con muros altos), la cámara se pone delante de la pared, a esta
	-- distancia de ella, para no quedar adentro del muro.
	MargenPared = 1,
	-- Suavizado propio del campo de visión: más bajo que el de la posición, para
	-- que la apertura del turbo se sienta como un empujón suave y no un salto.
	SuavizadoCampoVision = 4,

	-- Primera persona: desde los ojos del conductor.
	PrimeraPersona = table.freeze({
		-- Dónde van los ojos, en el espacio de la mulita (X al costado, Y
		-- arriba, Z hacia atrás). Medido en Studio: la cabeza del conductor
		-- queda en (0, 2,3, 5,5); los ojos, un poco más arriba y adelante
		-- (más arriba que 2,8 ya no se ven las manos).
		Ojos = Vector3.new(0, 2.8, 5),
		-- Cabeceo hacia abajo (grados): así se ven las manos, las riendas, el
		-- lomo y las orejas, y la pista por encima.
		Cabeceo = 9,
		-- Campos de visión: más abierto que en tercera persona (de cerca se ve
		-- menos alrededor) y un poco más en el turbo y en el súper turbo.
		CampoVisionNormal = 80,
		CampoVisionTurbo = 88,
		CampoVisionSuperTurbo = 94,
		-- La cabeza sigue la dirección de la mulita con este suavizado: alto
		-- = pegada (no se marea con el atraso), pero sin tirones.
		SuavizadoGiro = 10,
		-- La vista cambia de dirección como mucho a esta velocidad (grados
		-- por segundo): en un golpe o una caída la mulita gira de golpe, y la
		-- cámara la sigue sin un latigazo.
		GiroMaximo = 220,
		-- Movimiento de la cabeza al correr: un sube y baja chico (studs)
		-- según la velocidad, y una inclinación chica en las curvas (grados).
		-- Se multiplican por el "movimiento de cámara" de Opciones.
		Rebote = 0.08,
		RebotesPorStud = 0.12,
		InclinacionCurva = 3,
		-- La cabeza, el cuello, la crin y las orejas de TU mulita se ven medio
		-- transparentes en primera persona (solo en tu pantalla): tapaban justo
		-- el pasillo de adelante, donde van los rivales, y la primera persona
		-- veía la mitad de rivales que la tercera. Así se siguen viendo las
		-- orejas, pero no esconden a nadie.
		PiezasAclaradas = { "Cabeza", "Cuello", "Crin", "Oreja" },
		TransparenciaPiezas = 0.55,
	}),

	-- Mirar atrás (R, L1 del mando o el botón ATRÁS, mientras se mantiene).
	MirarAtras = table.freeze({
		-- En tercera persona, la cámara se pone delante de la mulita, a esta
		-- distancia y altura, mirando hacia atrás.
		Distancia = 14,
		Altura = 6,
	}),

	-- Movimiento de cámara (Opciones): cuánto de los movimientos que no son
	-- necesarios (rebote y curva en primera persona, vaivén del súper turbo,
	-- temblores) se usa. Con "Efectos reducidos" se usa siempre "Quieta".
	Movimientos = table.freeze({ "Normal", "Suave", "Quieta" }),
	FactorMovimiento = table.freeze({ Normal = 1, Suave = 0.45, Quieta = 0.05 }),

	-- Un carromula que queda casi pegado a tu cámara (por ejemplo, el de
	-- atrás en la parrilla) se vuelve transparente solo en tu pantalla.
	TransparenciaCercano = table.freeze({
		Distancia = 9,
		Transparencia = 0.75,
	}),
}

-- table.freeze solo congela la tabla de afuera, no las de adentro.
-- Por eso congelamos también cada sección por separado.
local ConfiguracionMulita = {
	Interfaz = table.freeze(Interfaz),
	Camara = table.freeze(Camara),
	Manejo = table.freeze(Manejo),
	Estamina = table.freeze(Estamina),
	Galope = table.freeze(Galope),
	ValidacionVelocidad = table.freeze(ValidacionVelocidad),
	SuperTurbo = table.freeze(SuperTurbo),
	Pique = table.freeze(Pique),
	Apariencia = table.freeze(Apariencia),
	Fisica = table.freeze(Fisica),
	Aparicion = table.freeze(Aparicion),
	Vuelco = table.freeze(Vuelco),
}

return table.freeze(ConfiguracionMulita)
