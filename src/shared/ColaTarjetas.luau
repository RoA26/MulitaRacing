--!strict
-- ColaTarjetas
-- La fila de tarjetas chicas del borde de la pantalla ("¡PIQUE!", "¡FULANO
-- METIÓ EL PIQUE!"): las ven los que NO están en el duelo, para enterarse
-- sin que nada les tape la pista.
-- Si hay varias, salen una tras otra. Una tarjeta que esperó demasiado ya
-- no sirve (habla de algo que pasó hace rato): se descarta sin mostrarla.
-- Sin nada de Roblox: la usa DueloCliente y la prueba
-- pruebas/ColaTarjetas.prueba.luau.

local ColaTarjetas = {}

export type Tarjeta<T> = {
	datos: T,
	-- Cuándo llegó (os.clock del cliente: solo sirve para dibujar).
	llego: number,
}

export type Cola<T> = {
	esperando: { Tarjeta<T> },
	-- La que se está mostrando y hasta cuándo.
	actual: Tarjeta<T>?,
	hasta: number,
	-- Una tarjeta que esperó más que esto se descarta; como mucho, cuántas
	-- pueden esperar (las más viejas se van primero).
	vejez: number,
	maximo: number,
}

function ColaTarjetas.nueva<T>(vejez: number, maximo: number): Cola<T>
	return { esperando = {}, actual = nil, hasta = 0, vejez = vejez, maximo = maximo }
end

-- Pone una tarjeta al final de la fila.
function ColaTarjetas.agregar<T>(cola: Cola<T>, datos: T, ahora: number)
	table.insert(cola.esperando, { datos = datos, llego = ahora })
	while #cola.esperando > cola.maximo do
		table.remove(cola.esperando, 1)
	end
end

-- Lo que hay que mostrar ahora. Devuelve la tarjeta NUEVA que tiene que
-- entrar (o nil si sigue la de antes o no hay ninguna). "dura": cuántos
-- segundos se muestra cada una.
function ColaTarjetas.siguiente<T>(cola: Cola<T>, ahora: number, dura: number): Tarjeta<T>?
	if cola.actual ~= nil and ahora < cola.hasta then
		return nil
	end
	cola.actual = nil
	while #cola.esperando > 0 do
		local tarjeta = table.remove(cola.esperando, 1) :: Tarjeta<T>
		if ahora - tarjeta.llego <= cola.vejez then
			cola.actual = tarjeta
			cola.hasta = ahora + dura
			return tarjeta
		end
	end
	return nil
end

-- ¿Se está mostrando alguna?
function ColaTarjetas.mostrando<T>(cola: Cola<T>, ahora: number): boolean
	return cola.actual ~= nil and ahora < cola.hasta
end

return ColaTarjetas
