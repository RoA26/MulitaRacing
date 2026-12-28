--!strict
-- PedidoPractica
-- Une la fila "Práctica" de Opciones con PracticaCliente: Opciones pide
-- repetir la práctica y PracticaCliente la empieza (si se puede).

local PedidoPractica = {}

local oyentes: { () -> () } = {}

-- Pide empezar la práctica (lo llama Opciones).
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
