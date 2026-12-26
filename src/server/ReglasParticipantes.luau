--!strict
-- ReglasParticipantes
-- Elige quién corre la próxima carrera cuando hay más candidatos que lugares.
-- Regla: primero los que corrieron MENOS carreras; si empatan, los que llegaron
-- antes al servidor (el orden de la lista). Así, con 10 jugadores y 8 lugares,
-- los que se quedaron afuera corren en la siguiente y todos corren lo mismo.
-- Quien llega nuevo empieza con el mínimo de los demás: si empezara en 0,
-- tendría prioridad durante muchas carreras seguidas.
-- Lógica pura (sin Roblox): se prueba en pruebas/ReglasParticipantes.prueba.luau.

local ReglasParticipantes = {}

-- La menor cantidad de carreras entre los candidatos que ya tienen cuenta.
local function minimo<T>(candidatos: { T }, corridas: { [T]: number }): number
	local menor: number? = nil
	for _, candidato in candidatos do
		local cuenta = corridas[candidato]
		if cuenta ~= nil and (menor == nil or cuenta < menor) then
			menor = cuenta
		end
	end
	return menor or 0
end

-- <T> = "funciona con cualquier tipo de candidato" (jugadores en el juego,
-- textos en la prueba).
-- "corridas" dice cuántas carreras corrió cada candidato.
function ReglasParticipantes.elegir<T>(candidatos: { T }, corridas: { [T]: number }, cupo: number): { T }
	local base = minimo(candidatos, corridas)
	local llegada: { [T]: number } = {}
	for indice, candidato in candidatos do
		llegada[candidato] = indice
	end
	local ordenados = table.clone(candidatos)
	table.sort(ordenados, function(a: T, b: T): boolean
		local cuentaA = corridas[a] or base
		local cuentaB = corridas[b] or base
		if cuentaA ~= cuentaB then
			return cuentaA < cuentaB
		end
		return llegada[a] < llegada[b]
	end)

	local elegidos: { T } = {}
	for indice = 1, math.min(cupo, #ordenados) do
		table.insert(elegidos, ordenados[indice])
	end
	return elegidos
end

-- Después de elegir: los elegidos suman una carrera. Devuelve la tabla nueva,
-- solo con los candidatos de ahora (los que se fueron desaparecen solos).
function ReglasParticipantes.actualizarCorridas<T>(candidatos: { T }, elegidos: { T }, corridas: { [T]: number }): { [T]: number }
	local base = minimo(candidatos, corridas)
	local nueva: { [T]: number } = {}
	for _, candidato in candidatos do
		local cuenta = corridas[candidato] or base
		nueva[candidato] = if table.find(elegidos, candidato) then cuenta + 1 else cuenta
	end
	return nueva
end

return ReglasParticipantes
