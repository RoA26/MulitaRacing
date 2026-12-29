--!strict
-- PedidoPractica
-- Une la fila "Práctica" de OPCIONES (FilasOpciones, en el menú) con
-- PracticaCliente: OPCIONES pide repetir la práctica y PracticaCliente la
-- empieza (si se puede).

local PedidoPractica = {}

local oyentes: { () -> () } = {}

-- Pide empezar la práctica (lo llama FilasOpciones).
function PedidoPractica.pedir()
	for _, oyente in oyentes do
		task.spawn(oyente)
	end
end

-- Escucha los pedidos (lo usa PracticaCliente).
function PedidoPractica.alPedir(oyente: () -> ())
	table.insert(oyentes, oyente)
end

return PedidoPractica
