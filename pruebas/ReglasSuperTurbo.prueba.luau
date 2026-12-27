--!strict
-- Prueba de ReglasSuperTurbo con la configuración real.

local Prueba = require("./Prueba")
local ReglasSuperTurbo = require("../src/server/ReglasSuperTurbo")
local ReglasEstamina = require("../src/server/ReglasEstamina")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")
local ConfiguracionPoderes = require("../.herramientas/pruebas/ConfiguracionPoderes")
local ConfiguracionInterfaz = require("../.herramientas/pruebas/ConfiguracionInterfaz")

local prueba = Prueba.nueva("ReglasSuperTurbo")
local Super = ConfiguracionMulita.SuperTurbo
local Galope = ConfiguracionMulita.Galope
local N = Super.PerfectosNecesarios

-- N perfectos con alfalfa: súper turbo justo en el último.
local cadena = 0
for i = 1, N do
	local dispara
	cadena, dispara = ReglasSuperTurbo.registrar(cadena, true, true, Super)
	prueba.igual(dispara, i == N, "perfecto " .. i)
end
prueba.igual(cadena, 0, "la cadena vuelve a 0 después del súper turbo")

-- Un débil en el medio corta la cadena.
cadena = 0
cadena = ReglasSuperTurbo.registrar(cadena, true, true, Super)
cadena = ReglasSuperTurbo.registrar(cadena, false, true, Super)
prueba.igual(cadena, 0, "un débil corta la cadena")
for i = 1, N - 1 do
	local dispara
	cadena, dispara = ReglasSuperTurbo.registrar(cadena, true, true, Super)
	prueba.igual(dispara, false, "después de cortar, no dispara antes de tiempo " .. i)
end

-- Sin alfalfa no cuenta nada, por más perfectos que haga.
cadena = 0
for _ = 1, 10 do
	local dispara
	cadena, dispara = ReglasSuperTurbo.registrar(cadena, true, false, Super)
	prueba.igual(dispara, false, "sin alfalfa no hay súper turbo")
end

-- Se acaba la alfalfa a mitad de cadena: se corta.
cadena = 0
cadena = ReglasSuperTurbo.registrar(cadena, true, true, Super)
cadena = ReglasSuperTurbo.registrar(cadena, true, false, Super)
prueba.igual(cadena, 0, "se acaba la alfalfa: se corta")

-- La alfalfa dura lo suficiente para N galopes perfectos, con margen para
-- reaccionar (medio segundo por galope).
local minimo = ReglasSuperTurbo.tiempoMinimo(N, Galope.DuracionAnillo, Galope.Perfecto.Duracion, Galope.EsperaEntreGalopes)
local margen = 0.5 * N
prueba.comprobar(minimo + margen <= ConfiguracionPoderes.Alfalfa.Duracion,
	string.format("la alfalfa (%g s) no alcanza para %d galopes (%g s + margen)", ConfiguracionPoderes.Alfalfa.Duracion, N, minimo))

-- La estamina alcanza para N galopes con la barra llena (la alfalfa la llena),
-- recargando mientras tanto.
local Estamina = ConfiguracionMulita.Estamina
local estamina = Estamina.Maxima
for i = 1, N do
	prueba.comprobar(ReglasEstamina.alcanza(estamina, Estamina), "estamina para el galope " .. i)
	estamina = ReglasEstamina.cobrar(estamina, Estamina)
	-- Entre galopes recarga durante la espera (en el turbo no recarga).
	estamina = ReglasEstamina.recargar(estamina, Galope.EsperaEntreGalopes + Galope.DuracionAnillo, false, Estamina)
end

-- Sin destellos: el color da una vuelta cada 4 segundos o más, y el tono
-- avanza de a poco (en un cuadro, muy poco).
local Efectos = ConfiguracionInterfaz.SuperTurbo
prueba.comprobar(Efectos.PeriodoColor >= 4, "el color cambia demasiado rápido")
prueba.comprobar(Efectos.Saturacion <= 0.5, "el tinte es demasiado fuerte")
prueba.comprobar(Efectos.TiempoTransicion >= 0.3, "el tinte aparece de golpe")
local salto = ReglasSuperTurbo.tono(1 / 60, Efectos.PeriodoColor) - ReglasSuperTurbo.tono(0, Efectos.PeriodoColor)
prueba.comprobar(salto < 0.01, "el tono salta mucho en un cuadro")
prueba.comprobar(math.abs(ReglasSuperTurbo.tono(Efectos.PeriodoColor * 2.5, Efectos.PeriodoColor) - 0.5) < 1e-9, "tono a media vuelta")

-- Lo nuevo del súper turbo y del velocímetro tampoco destella: los bordes y
-- el anillo corren los colores una vuelta cada 4 s o más, los bordes dejan
-- ver la pista (la parte fuerte no pasa del 10 % de la pantalla y nunca es
-- opaca), y la cámara se mece despacio y poco.
prueba.comprobar(Efectos.PeriodoBorde >= 4, "los bordes cambian de color demasiado rápido")
prueba.comprobar(ConfiguracionInterfaz.Velocimetro.Anillo.PeriodoArcoiris >= 4, "el anillo cambia de color demasiado rápido")
prueba.comprobar(Efectos.GrosorBorde <= 0.1 and Efectos.TransparenciaBorde >= 0.3, "los bordes tapan demasiado")
prueba.comprobar(Efectos.GrosorBordeSuave <= 0.15 and Efectos.TransparenciaBordeSuave >= 0.6, "el borde suave tapa demasiado")
local Camara = ConfiguracionMulita.Camara
prueba.comprobar(Camara.PeriodoVaiven >= 1.5, "la cámara se mece demasiado rápido")
prueba.comprobar(Camara.InclinacionSuperTurbo <= 10, "la cámara se inclina demasiado")
prueba.comprobar(Camara.TransicionVaiven >= 0.3, "el vaivén empieza de golpe")
prueba.comprobar(Camara.CampoVisionSuperTurbo + Camara.RespiracionSuperTurbo <= 110, "el campo de visión se abre demasiado")

-- Los efectos del galope tampoco destellan: el pulso dura un rato y crece
-- (se desvanece al agrandarse, no parpadea), y el "pop" del mensaje es suave.
local InterfazGalope = ConfiguracionMulita.Interfaz
prueba.comprobar(InterfazGalope.DuracionPulso >= 0.3, "el pulso del galope es un destello")
prueba.comprobar(InterfazGalope.EscalaPulso > 1, "el pulso crece")
prueba.comprobar(InterfazGalope.EscalaPopMensaje <= 1.5, "el pop del mensaje es exagerado")
prueba.comprobar(InterfazGalope.DuracionPopMensaje >= 0.1, "el pop del mensaje es de golpe")

-- La interfaz entra en un celular: ninguna escala la deja ilegible ni la agranda.
local Escala = ConfiguracionInterfaz.Escala
prueba.comprobar(Escala.Minima >= 0.5 and Escala.Minima <= Escala.Maxima, "escala mínima razonable")
prueba.comprobar(Escala.Maxima <= 1, "la escala no agranda")
prueba.comprobar(ConfiguracionInterfaz.PantallaFinal.AltoPanel <= Escala.AltoReferencia, "el podio entra en la pantalla de referencia")

-- El súper turbo entra en la validación de velocidad (ver ReglasVelocidad).
prueba.comprobar(Super.VelocidadExtra <= ConfiguracionMulita.ValidacionVelocidad.ExtraMaximoAutorizado, "súper turbo razonable")

prueba.terminar()
