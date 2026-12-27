--!strict
-- Prueba de EstilosCarreta con la configuración real: cada parte tiene su
-- estilo por defecto, las skins pueden cambiar una parte, y lo que no existe
-- vuelve al estilo por defecto (una skin rota no rompe la carreta).

local Prueba = require("./Prueba")
local EstilosCarreta = require("../src/shared/EstilosCarreta")
local ConfiguracionCarreta = require("../.herramientas/pruebas/ConfiguracionCarreta")
local ConfiguracionTienda = require("../.herramientas/pruebas/ConfiguracionTienda")

local prueba = Prueba.nueva("EstilosCarreta")
local C = ConfiguracionCarreta :: any

-- Las ocho partes pedidas, cada una con su estilo por defecto.
local PEDIDAS = { "Carroceria", "Ruedas", "Varas", "Arnes", "Asiento", "Toldo", "Adornos", "Estela" }
for _, parte in PEDIDAS do
	prueba.comprobar(table.find(C.Partes, parte) ~= nil, "falta la parte " .. parte)
	local porDefecto = C.PorDefecto[parte]
	prueba.comprobar(porDefecto ~= nil and C.Estilos[parte][porDefecto] ~= nil, parte .. ": sin estilo por defecto")
end

-- Un estilo solo trae campos de aspecto.
local PERMITIDOS = { Nombre = true, Color = true, ColorDetalle = true, Material = true, Visible = true }
for parte, estilos in C.Estilos do
	for nombre, estilo in estilos do
		for campo in estilo do
			prueba.comprobar(PERMITIDOS[campo] == true, parte .. "." .. nombre .. ": campo no cosmético " .. campo)
		end
		prueba.comprobar(typeof(estilo.Material) == "string", parte .. "." .. nombre .. ": material por nombre")
	end
end

-- Sin skin: todo por defecto.
local base = EstilosCarreta.resolver(C, nil)
for _, parte in PEDIDAS do
	prueba.comprobar(base[parte] == C.Estilos[parte][C.PorDefecto[parte]], parte .. ": no quedó el estilo por defecto")
end
-- El toldo no se ve por defecto (taparía la cámara).
prueba.comprobar(base.Toldo.Visible == false, "el toldo se ve por defecto")

-- Una skin cambia solo la parte que elige.
local dorada = EstilosCarreta.resolver(C, { Ruedas = "Dorada" })
prueba.comprobar(dorada.Ruedas == C.Estilos.Ruedas.Dorada, "no cambió las ruedas")
prueba.comprobar(dorada.Carroceria == base.Carroceria, "cambió la carrocería sin pedirlo")

-- Nombres que no existen (una skin vieja o con un error): estilo por defecto.
local rota = EstilosCarreta.resolver(C, { Ruedas = "NoExiste", Alas = "Grandes" } :: any)
prueba.comprobar(rota.Ruedas == base.Ruedas, "una rueda inexistente rompió la carreta")
prueba.comprobar(rota.Alas == nil, "apareció una parte que no existe")
prueba.comprobar(not EstilosCarreta.valida(C, { Ruedas = "NoExiste" }), "aceptó un estilo inexistente")
prueba.comprobar(EstilosCarreta.valida(C, { Ruedas = "Dorada", Toldo = "Lona" }), "rechazó estilos que existen")

-- Las skins de la tienda: si eligen partes, que existan.
for id, skin in ConfiguracionTienda.Skins :: any do
	if skin.Partes ~= nil then
		prueba.comprobar(EstilosCarreta.valida(C, skin.Partes), id .. ": elige una parte o estilo que no existe")
	end
end

prueba.terminar()
