--!strict
-- Prueba de ConfiguracionMulitas: 4 mulitas de distinto aspecto y MISMO
-- rendimiento (ningún modelo puede traer campos que cambien la física).

local Prueba = require("./Prueba")
local ConfiguracionMulitas = require("../.herramientas/pruebas/ConfiguracionMulitas")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")
local ConfiguracionAnimacionMulita = require("../.herramientas/pruebas/ConfiguracionAnimacionMulita")
local ConfiguracionCarreta = require("../.herramientas/pruebas/ConfiguracionCarreta")

local prueba = Prueba.nueva("Mulitas")
local Modelos = ConfiguracionMulitas.Modelos :: any

-- Los únicos campos permitidos en un modelo: todos son de aspecto.
local PERMITIDOS = {
	Nombre = true, Colores = true, Silueta = true, Manchas = true, Lucero = true, ColorManta = true,
}
local P = ConfiguracionMulitas.Piezas :: any
local Oreja = P.Cabeza.Oreja
-- Largo de las orejas de mula.js (ya recortadas): ninguna mulita las tiene
-- más largas.
local OREJA_MULA_JS = Oreja.Base + Oreja.Punta

-- Cuántas piezas arma AparienciaMulita para un modelo (las mismas cuentas):
-- cuerpo invisible, barril, pecho, anca, manta (3), moño, cuello, cabeza,
-- hocico, mechón, quijada, dientes, por lado (fosa, ojo, pupila, párpado,
-- oreja y las dos cuñas de su punta), 4 patas de 3 piezas y la cola (2),
-- más los mechones de crin, las manchas y el lucero.
local function piezasDe(modelo: any): number
	local fijas = 1 + 3 + 3 + 1 + 1 + 1 + 1 + 1 + 2 + 7 * 2 + 4 * 3 + 2
	return fijas + modelo.Silueta.Crin.Mechones + #modelo.Manchas + (if modelo.Lucero then 1 else 0)
end
local PARTES = { "Cuerpo", "Crin", "Patas", "Hocico", "Manchas" }

prueba.comprobar(#ConfiguracionMulitas.Orden >= 4, "hay menos de 4 mulitas")
prueba.comprobar(Modelos[ConfiguracionMulitas.PorDefecto] ~= nil, "la mulita por defecto no existe")

local cantidadModelos = 0
for _ in Modelos do
	cantidadModelos += 1
end
prueba.igual(cantidadModelos, #ConfiguracionMulitas.Orden, "el orden lista todas las mulitas")

local firmas: { [string]: string } = {}
-- Mantas: cada modelo la tiene de otro color, para distinguirlas de lejos.
local mantas: { [string]: string } = {}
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
	local S = modelo.Silueta
	-- Orejas: nunca más largas que las de mula.js (contando el tamaño de la
	-- cabeza, que también las agranda).
	local largoOreja = OREJA_MULA_JS * S.Orejas.Escala * S.Cabeza
	prueba.comprobar(S.Orejas.Escala > 0 and largoOreja <= OREJA_MULA_JS + 1e-6, nombre .. ": orejas más largas que las de mula.js")
	prueba.comprobar(S.Crin.Mechones >= 2 and S.Crin.Mechones <= 4 and S.Crin.Alto > 0 and S.Crin.Alto <= 2, nombre .. ": crin")
	prueba.comprobar(S.Cola.Largo > 0 and S.Cola.Largo <= 1.5, nombre .. ": cola")
	prueba.comprobar(S.Cabeza >= 0.8 and S.Cabeza <= 1.2 and S.Cuello >= 0.8 and S.Cuello <= 1.2, nombre .. ": proporciones")
	-- Piezas: hasta 55 (decisión 121, solo si los cuadros no bajan).
	prueba.comprobar(piezasDe(modelo) <= ConfiguracionMulitas.PiezasMaximo, nombre .. ": demasiadas piezas (" .. piezasDe(modelo) .. ")")
	-- La cola nunca llega al conductor: con la cola lo más levantada posible
	-- (el mínimo de la animación), la punta queda lejos de sus pies, que
	-- asoman ~1,2 studs delante de su cadera.
	local largoTotal = S.Cola.Largo + P.Cola.Mechon.Y * S.Cola.Punta
	local puntaZ = P.Cola.Base.Z + largoTotal * math.cos(math.rad(ConfiguracionAnimacionMulita.Cola.Minimo))
	local piesZ = ConfiguracionCarreta.Enganche.Z + ConfiguracionCarreta.Asiento.Z - 1.2
	prueba.comprobar(puntaZ < piesZ, nombre .. ": la cola llega al conductor (" .. puntaZ .. ")")
	-- Las manchas van sobre el cuerpo, dentro de la caja de choque.
	for _, m in modelo.Manchas do
		prueba.comprobar(math.abs(m.Posicion.X) <= medio.X / 2 and math.abs(m.Posicion.Z) <= medio.Z / 2, nombre .. ": mancha fuera")
	end
	-- "Firma" del aspecto: dos mulitas no pueden verse iguales.
	local c = modelo.Colores.Cuerpo
	local firma = string.format("%.2f %.2f %.2f %d %s", c.R, c.G, c.B, #modelo.Manchas, tostring(modelo.Lucero))
	-- Silueta: dos mulitas no pueden tener la misma (se reconocen sin color).
	local formas = string.format("%.2f %d %.2f %.2f %.2f", S.Orejas.Escala, S.Crin.Mechones, S.Crin.Alto, S.Cola.Largo, S.Cabeza)
	prueba.comprobar(firmas[formas] == nil, nombre .. " tiene la misma silueta que " .. tostring(firmas[formas]))
	firmas[formas] = nombre
	prueba.comprobar(firmas[firma] == nil, nombre .. " se ve igual que " .. tostring(firmas[firma]))
	firmas[firma] = nombre
	local m = modelo.ColorManta
	prueba.comprobar(m ~= nil, nombre .. ": falta el color de la manta")
	if m ~= nil then
		local clave = string.format("%.2f %.2f %.2f", m.R, m.G, m.B)
		prueba.comprobar(mantas[clave] == nil, nombre .. " tiene la manta igual que " .. tostring(mantas[clave]))
		mantas[clave] = nombre
	end
end

-- Los cascos llegan justo al piso de la caja de choque.
local Casco = ConfiguracionMulitas.Piezas.Pata.Casco
prueba.comprobar(math.abs((Casco.Y - Casco.Tamano.Y / 2) + medio.Y / 2) < 1e-6, "los cascos no tocan el piso de la caja")
-- Y la cadena cadera → rodilla → casco lleva justo ahí.
local Pata = ConfiguracionMulitas.Piezas.Pata
prueba.comprobar(math.abs(Pata.CaderaY + Pata.RodillaY + Casco.DesdeRodilla - Casco.Y) < 1e-6, "la pata armada no llega al casco")
-- La mulita más simple cumple la meta de 45 piezas.
local menos = math.huge
for _, nombre in ConfiguracionMulitas.Orden do
	menos = math.min(menos, piezasDe(Modelos[nombre]))
end
prueba.comprobar(menos <= ConfiguracionMulitas.PiezasMeta, "ninguna mulita cumple la meta de piezas")

prueba.terminar()
