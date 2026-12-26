--!strict
-- Prueba de ReglasLimite (cubeta de fichas) con los límites reales.

local Prueba = require("./Prueba")
local ReglasLimite = require("../src/server/ReglasLimite")
local ConfiguracionRed = require("../.herramientas/pruebas/ConfiguracionRed")

local prueba = Prueba.nueva("ReglasLimite")

local function contarAceptados(limite: ReglasLimite.Limite, mensajes: number, intervalo: number): number
	local cubeta = ReglasLimite.nueva(limite, 0)
	local aceptados = 0
	for i = 0, mensajes - 1 do
		if ReglasLimite.permitir(cubeta, limite, i * intervalo) then
			aceptados += 1
		end
	end
	return aceptados
end

local todos: { [string]: ReglasLimite.Limite } = { PorDefecto = ConfiguracionRed.LimitePorDefecto }
for nombre, limite in ConfiguracionRed.LimitePorRemoto do
	todos[nombre] = limite
end

for nombre, limite in todos do
	-- Una ráfaga de golpe: se aceptan exactamente Rafaga mensajes.
	prueba.igual(contarAceptados(limite, 1000, 0), limite.Rafaga, nombre .. ": ráfaga instantánea")
	-- 1000 mensajes por segundo durante 10 s: se aceptan ~ Rafaga + 10 × PorSegundo.
	local aceptados = contarAceptados(limite, 10000, 0.001)
	local esperado = limite.Rafaga + 10 * limite.PorSegundo
	prueba.comprobar(math.abs(aceptados - esperado) <= 1, nombre .. ": spam sostenido aceptó " .. aceptados .. " (esperaba ~" .. esperado .. ")")
	-- Un jugador normal (a la mitad del ritmo permitido) nunca pierde mensajes.
	prueba.igual(contarAceptados(limite, 100, 2 / limite.PorSegundo), 100, nombre .. ": ritmo normal")
end

-- El galope real: dos toques separados 1 s, cada 3 s. No se pierde ninguno.
local galope = ConfiguracionRed.LimitePorRemoto.IniciarGalope
local cubeta = ReglasLimite.nueva(galope, 0)
local perdidos = 0
for i = 0, 50 do
	if not ReglasLimite.permitir(cubeta, galope, i * 3) then
		perdidos += 1
	end
end
prueba.igual(perdidos, 0, "galope normal")

-- Un reloj que va hacia atrás no regala fichas de más ni rompe nada.
local c = ReglasLimite.nueva({ Rafaga = 1, PorSegundo = 1 }, 10)
prueba.comprobar(ReglasLimite.permitir(c, { Rafaga = 1, PorSegundo = 1 }, 10), "primer mensaje")
prueba.comprobar(not ReglasLimite.permitir(c, { Rafaga = 1, PorSegundo = 1 }, 5), "reloj hacia atrás no recarga")

prueba.terminar()
