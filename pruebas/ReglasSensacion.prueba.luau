--!strict
-- Prueba de ReglasSensacion con la configuración real.

local Prueba = require("./Prueba")
local ReglasSensacion = require("../src/shared/ReglasSensacion")
local ConfiguracionSensacion = require("../.herramientas/pruebas/ConfiguracionSensacion")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasSensacion")
local S = ConfiguracionSensacion
local maxima = ConfiguracionMulita.Manejo.VelocidadMaxima
local Camara = ConfiguracionMulita.Camara

-- La intensidad crece con la velocidad, de 0 a 1.
prueba.igual(ReglasSensacion.intensidad(0, maxima, S), 0, "quieto: nada")
prueba.igual(ReglasSensacion.intensidad(maxima * S.Desde, maxima, S), 0, "hasta Desde: nada")
prueba.igual(ReglasSensacion.intensidad(maxima * 3, maxima, S), 1, "con turbo: lo más fuerte")
local anterior = -1
for v = 0, maxima * 2, 2 do
	local i = ReglasSensacion.intensidad(v, maxima, S)
	prueba.comprobar(i >= anterior and i >= 0 and i <= 1, "crece de a poco")
	anterior = i
end
-- A la máxima normal todavía queda lugar: con turbo se siente más.
prueba.comprobar(ReglasSensacion.intensidad(maxima, maxima, S) < 1, "el turbo se siente más que la máxima")

-- El campo de visión: más abierto cuanto más rápido, nunca de más.
local base = Camara.CampoVisionNormal
prueba.comprobar(ReglasSensacion.campo(base, 1, false, 1, false, S) > base, "rápido: más abierto")
prueba.igual(ReglasSensacion.campo(base, 0, false, 1, false, S), base, "despacio: igual")
for _, b in { Camara.CampoVisionNormal, Camara.CampoVisionTurbo, Camara.CampoVisionSuperTurbo + Camara.RespiracionSuperTurbo, Camara.PrimeraPersona.CampoVisionSuperTurbo } do
	prueba.comprobar(ReglasSensacion.campo(b, 1, true, 1, false, S) <= S.CampoMaximo, "nunca pasa del máximo")
end
prueba.comprobar(S.CampoMaximo <= 110, "el máximo no marea")
-- El súper turbo abre más que todo lo demás.
local super = ReglasSensacion.campo(Camara.CampoVisionSuperTurbo, 1, true, 1, false, S)
local turbo = ReglasSensacion.campo(Camara.CampoVisionTurbo, 1, false, 1, false, S)
prueba.comprobar(super > turbo, "el súper turbo se ve distinto (más abierto)")
-- La opción Cámara lo achica; con efectos reducidos, nada.
local quieta = Camara.FactorMovimiento.Quieta
prueba.comprobar(ReglasSensacion.campo(base, 1, false, quieta, false, S) - base < 1, "cámara quieta: casi nada")
prueba.comprobar(ReglasSensacion.campo(base, 1, false, Camara.FactorMovimiento.Suave, false, S) < ReglasSensacion.campo(base, 1, false, 1, false, S), "cámara suave: menos")
prueba.igual(ReglasSensacion.campo(base, 1, true, 1, true, S), base, "efectos reducidos: nada")

-- Líneas y polvo: según calidad y opciones.
local alta = ReglasSensacion.cantidad(S.Lineas, S.LineasSuperTurbo, 1, false, "Alta", false, S)
prueba.igual(alta, S.Lineas, "alta, a toda velocidad: todas")
prueba.cerca(ReglasSensacion.cantidad(S.Lineas, S.LineasSuperTurbo, 1, false, "Media", false, S), S.Lineas * S.FactorMedia, 1e-9, "media: menos")
prueba.igual(ReglasSensacion.cantidad(S.Lineas, S.LineasSuperTurbo, 1, true, "Baja", false, S), 0, "baja: ninguna")
prueba.igual(ReglasSensacion.cantidad(S.Lineas, S.LineasSuperTurbo, 1, true, "Alta", true, S), 0, "efectos reducidos: ninguna")
prueba.igual(ReglasSensacion.cantidad(S.Lineas, S.LineasSuperTurbo, 0, false, "Alta", false, S), 0, "despacio: ninguna")
prueba.comprobar(ReglasSensacion.cantidad(S.Lineas, S.LineasSuperTurbo, 0.2, true, "Alta", false, S) > alta, "súper turbo: más que nunca")
prueba.comprobar(S.PolvoSuperTurbo > S.Polvo, "súper turbo: más polvo")

-- Sin destellos ni tapar la pista.
prueba.comprobar(S.TransparenciaLineas >= 0.4, "las líneas dejan ver la pista")
prueba.comprobar(S.PeriodoColor >= 4, "los colores del súper turbo cambian despacio")
prueba.comprobar(S.SaturacionSuperTurbo <= 0.6, "los colores no son chillones")
prueba.comprobar(S.VidaLineas >= 0.2, "las líneas no parpadean")
prueba.comprobar(S.GrosorLineas <= 0.3, "las líneas son finas")

prueba.terminar()
