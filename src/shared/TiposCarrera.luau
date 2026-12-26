--!strict
-- TiposCarrera
-- Tipos que comparten el servidor y los clientes.
-- ¿Por qué un módulo solo para tipos? Si el servidor manda los resultados con un
-- formato y la pantalla los lee con otro, nada falla al escribir pero todo falla
-- al jugar. Con el tipo en un solo lugar, --!strict avisa si alguno se desvía.

-- Una fila de los resultados de una carrera.
export type Resultado = {
	Nombre: string,
	Posicion: number,
	-- Segundos que tardó; nil si no llegó a terminar.
	Tiempo: number?,
	-- Monedas que ganó (solo los jugadores; nil para las IA).
	Monedas: number?,
}

-- Un módulo siempre tiene que devolver algo; aquí no hay nada más que los tipos.
return {}
