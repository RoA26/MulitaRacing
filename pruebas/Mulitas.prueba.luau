--!strict
-- Prueba de ConfiguracionMulitas: 4 mulitas de distinto aspecto y MISMO
-- rendimiento (ningún modelo puede traer campos que cambien la física).

local Prueba = require("./Prueba")
local ConfiguracionMulitas = require("../.herramientas/pruebas/ConfiguracionMulitas")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("Mulitas")
local Modelos = ConfiguracionMulitas.Modelos :: any

-- Los únicos campos permitidos en un modelo: todos son de aspecto.
local PERMITIDOS = {
	Nombre = true, Colores = true, LargoOrejas = true, AltoCrin = true,
	LargoCola = true, Manchas = true, Lucero = true,
}
local PARTES = { "Cuerpo", "Crin", "Patas", "Hocico", "Manchas" }

prueba.comprobar(#ConfiguracionMulitas.Orden >= 4, "hay menos de 4 mulitas")
prueba.comprobar(Modelos[ConfiguracionMulitas.PorDefecto] ~= nil, "la mulita por defecto no existe")

local cantidadModelos = 0
for _ in Modelos do
	cantidadModelos += 1
end
prueba.igual(cantidadModelos, #ConfiguracionMulitas.Orden, "el orden lista todas las mulitas")

local firmas: { [string]: string } = {}
local medio = ConfiguracionMulita.Apariencia.Tamano
for _, nombre in ConfiguracionMulitas.Orden do
	local modelo = Modelos[nombre]
	prueba.comprobar(modelo ~= nil, "falta el modelo " .. nombre)
	if modelo == nil then
		continue
	end
	for campo in modelo do
		prueba.comprobar(PERMITIDOS[campo] == true, nombre .. ": el campo " .. campo .. " no es de aspecto")
	end
	for _, parte in PARTES do
		prueba.comprobar(modelo.Colores[parte] ~= nil, nombre .. ": falta el color " .. parte)
	end
	prueba.comprobar(modelo.LargoOrejas > 0 and modelo.LargoOrejas <= 3, nombre .. ": orejas")
	prueba.comprobar(modelo.AltoCrin > 0 and modelo.AltoCrin <= 1.5, nombre .. ": crin")
	prueba.comprobar(modelo.LargoCola > 0 and modelo.LargoCola <= 3, nombre .. ": cola")
	-- Las manchas van sobre el cuerpo, dentro de la caja de choque.
	for _, m in modelo.Manchas do
		prueba.comprobar(math.abs(m.Posicion.X) <= medio.X / 2 and math.abs(m.Posicion.Z) <= medio.Z / 2, nombre .. ": mancha fuera")
	end
	-- "Firma" del aspecto: dos mulitas no pueden verse iguales.
	local c = modelo.Colores.Cuerpo
	local firma = string.format("%.2f %.2f %.2f %d %s", c.R, c.G, c.B, #modelo.Manchas, tostring(modelo.Lucero))
	prueba.comprobar(firmas[firma] == nil, nombre .. " se ve igual que " .. tostring(firmas[firma]))
	firmas[firma] = nombre
end

-- Las patas llegan justo al piso de la caja de choque.
local Pata = ConfiguracionMulitas.Piezas.Pata
prueba.comprobar(math.abs((Pata.Posicion.Y - Pata.Tamano.Y / 2) + medio.Y / 2) < 1e-6, "las patas no tocan el piso de la caja")

prueba.terminar()
