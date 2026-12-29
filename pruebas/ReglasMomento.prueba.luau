--!strict
-- Prueba de ReglasMomento (las curvas de la cámara de Vive200).

local Prueba = require("./Prueba")
local ReglasMomento = require("../src/shared/ReglasMomento")
local ConfiguracionPoderes = require("../.herramientas/pruebas/ConfiguracionPoderes")

local prueba = Prueba.nueva("ReglasMomento")
local M = ConfiguracionPoderes.Vive200.Momento

local function cerca(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- Tensión: al final de los 0,2 s la cámara está a 14 (18 - 4), el campo
-- 8 grados más cerrado, colores apagados y tono más grave.
local tension = ReglasMomento.valores(M.Tension - 1e-4, "Normal", M)
prueba.comprobar(math.abs(tension.distancia - M.DistanciaTension) < 0.01, "tensión: la cámara se pega")
prueba.comprobar(math.abs(tension.campo - M.CampoTension) < 0.01, "tensión: el campo se cierra")
prueba.comprobar(tension.color > 0.3 and tension.tono < 0.9, "tensión: menos color y tono más grave")
prueba.igual(tension.estirar, 0, "en la tensión no se estira")

-- Disparo: al final de la ida, la cámara atrás (24), el campo abierto y la
-- imagen estirada 12 %; color y tono de vuelta.
local disparo = ReglasMomento.valores(M.Tension + M.Ida - 1e-4, "Normal", M)
prueba.comprobar(math.abs(disparo.distancia - M.DistanciaDisparo) < 0.05, "disparo: la cámara se queda atrás")
prueba.comprobar(math.abs(disparo.campo - M.CampoDisparo) < 0.1, "disparo: el campo se abre")
prueba.comprobar(math.abs(disparo.estirar - M.Estirar) < 0.01, "disparo: se estira")
prueba.comprobar(disparo.color < 0.01 and math.abs(disparo.tono - 1) < 0.01, "disparo: vuelven color y sonido")

-- La vuelta: con un rebote chico para el otro lado, y al final todo en 0.
local menor = 1
for i = 0, 100 do
	menor = math.min(menor, ReglasMomento.vuelta(i / 100, M.Rebote))
end
prueba.comprobar(menor < 0 and menor >= -M.Rebote - 1e-6, "la vuelta rebota un poco, sin pasarse")
prueba.comprobar(cerca(ReglasMomento.vuelta(1, M.Rebote), 0), "la vuelta termina en 0")
local fin = ReglasMomento.valores(ReglasMomento.duracion("Normal", M), "Normal", M)
prueba.comprobar(fin.distancia == 0 and fin.campo == 0 and fin.estirar == 0 and fin.tono == 1, "después del momento, nada")
prueba.comprobar(cerca(ReglasMomento.duracion("Normal", M), 0.95), "el momento normal dura 0,95 s")

-- Estirón: más grande que el normal, con líneas, y tarda 0,9 s en volver.
local estiron = ReglasMomento.valores(M.Tension + M.Ida - 1e-4, "Estiron", M)
prueba.comprobar(estiron.distancia > disparo.distancia and estiron.campo > disparo.campo, "el estirón se aleja más")
prueba.comprobar(math.abs(estiron.estirar - M.EstirarEstiron) < 0.01, "el estirón deforma 25 %")
prueba.comprobar(estiron.lineas > 0.9, "el estirón tiene líneas de velocidad")
prueba.comprobar(ReglasMomento.duracion("Estiron", M) > ReglasMomento.duracion("Normal", M), "el estirón dura más")
prueba.comprobar(18 + M.DistanciaEstiron <= 30, "la cámara no pasa de 30 studs")

-- Pique: al 40 %, sin deformación.
local pique = ReglasMomento.valores(M.Tension + M.Ida - 1e-4, "Pique", M)
prueba.comprobar(math.abs(pique.distancia - disparo.distancia * M.FactorPique) < 0.01, "pique: al 40 %")
prueba.igual(pique.estirar, 0, "pique: sin deformación")

prueba.terminar()
