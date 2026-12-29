--!strict
-- Prueba de ColaTarjetas: las tarjetas del pique salen una tras otra, cada
-- una el tiempo que le toca, y las que esperaron demasiado se descartan.

local Prueba = require("./Prueba")
local ColaTarjetas = require("../src/shared/ColaTarjetas")
local ConfiguracionInterfaz = require("../.herramientas/pruebas/ConfiguracionInterfaz")

local prueba = Prueba.nueva("ColaTarjetas")
local T = ConfiguracionInterfaz.Tarjetas

-- Los números de la configuración tienen sentido.
prueba.comprobar(T.Duracion <= 1.5, "cada tarjeta dura como mucho 1,5 s")
prueba.comprobar(T.Vejez >= T.Duracion, "una tarjeta puede esperar al menos a que salga la anterior")
prueba.comprobar(T.Ancho * T.Alto < 0.15, "la tarjeta ocupa menos del 15 % de la pantalla")

-- Una sola: entra y se queda su tiempo.
do
	local cola = ColaTarjetas.nueva(3, 4)
	prueba.igual(ColaTarjetas.siguiente(cola, 0, 1.5), nil, "vacía: nada")
	ColaTarjetas.agregar(cola, "A", 10)
	local t = ColaTarjetas.siguiente(cola, 10, 1.5)
	prueba.igual(if t ~= nil then t.datos else nil, "A", "entra la primera")
	prueba.igual(ColaTarjetas.siguiente(cola, 11, 1.5), nil, "mientras se muestra, nada nuevo")
	prueba.comprobar(ColaTarjetas.mostrando(cola, 11), "se está mostrando")
	prueba.comprobar(not ColaTarjetas.mostrando(cola, 11.6), "a los 1,5 s ya no")
end

-- Varias: una tras otra, en orden.
do
	local cola = ColaTarjetas.nueva(3, 4)
	ColaTarjetas.agregar(cola, "A", 0)
	ColaTarjetas.agregar(cola, "B", 0.2)
	local a = ColaTarjetas.siguiente(cola, 0.2, 1.5)
	prueba.igual(if a ~= nil then a.datos else nil, "A", "primero A")
	prueba.igual(ColaTarjetas.siguiente(cola, 1, 1.5), nil, "B espera")
	local b = ColaTarjetas.siguiente(cola, 1.7, 1.5)
	prueba.igual(if b ~= nil then b.datos else nil, "B", "después B")
end

-- Las viejas se descartan: si una esperó más que la vejez, no sale.
do
	local cola = ColaTarjetas.nueva(2, 4)
	ColaTarjetas.agregar(cola, "A", 0)
	ColaTarjetas.agregar(cola, "B", 0)
	ColaTarjetas.agregar(cola, "C", 3)
	local a = ColaTarjetas.siguiente(cola, 0, 1.5)
	prueba.igual(if a ~= nil then a.datos else nil, "A", "sale A")
	-- A las 3,5 s, B esperó 3,5 s (más que 2): se descarta y sale C.
	local c = ColaTarjetas.siguiente(cola, 3.5, 1.5)
	prueba.igual(if c ~= nil then c.datos else nil, "C", "B era vieja: sale C")
end

-- Como mucho "maximo" esperando: se van las más viejas.
do
	local cola = ColaTarjetas.nueva(10, 2)
	ColaTarjetas.agregar(cola, "A", 0)
	ColaTarjetas.agregar(cola, "B", 0)
	ColaTarjetas.agregar(cola, "C", 0)
	local primera = ColaTarjetas.siguiente(cola, 0, 1)
	prueba.igual(if primera ~= nil then primera.datos else nil, "B", "A se fue por el máximo")
end

prueba.terminar()
