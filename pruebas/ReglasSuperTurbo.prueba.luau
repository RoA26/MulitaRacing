--!strict
-- Prueba de ReglasSuperTurbo con la configuración real.

local Prueba = require("./Prueba")
local ReglasSuperTurbo = require("../src/server/ReglasSuperTurbo")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")
local ConfiguracionInterfaz = require("../.herramientas/pruebas/ConfiguracionInterfaz")

local prueba = Prueba.nueva("ReglasSuperTurbo")
local Super = ConfiguracionMulita.SuperTurbo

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
