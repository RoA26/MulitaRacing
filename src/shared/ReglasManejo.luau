--!strict
-- ReglasManejo
-- Qué hace cada tecla según la opción "Manejo" y si estás en un duelo de
-- flechas:
--   - Fuera del duelo, WASD y las flechas manejan las dos (y la cruz del
--     mando gira).
--   - En un duelo, las teclas elegidas en "Manejo" solo manejan y las otras
--     solo responden: con "WASD" (la de siempre) las flechas responden; con
--     "Flechas", responde WASD. La cruz del mando responde (la palanca sigue
--     manejando).
-- Además se ocupa de las teclas que quedaron apretadas cuando cambia el
-- papel de las teclas (empieza o termina un duelo, o cambias la opción): una
-- tecla así no cuenta (ni como respuesta ni para manejar) hasta que la
-- sueltes. Si no, una flecha apretada al empezar el duelo dejaría la mulita
-- girando, o una que respondía seguiría girando al terminar.
-- Las teclas van por su nombre (el de Enum.KeyCode: "W", "Up", "DPadLeft"...)
-- para poder probarlo fuera de Roblox (pruebas/ReglasManejo.prueba.luau).

local ReglasManejo = {}

export type Opcion = "WASD" | "Flechas"
export type Papel = "maneja" | "responde"
-- "apretadas": nombre de tecla → si está apretada ahora.
export type Apretadas = { [string]: boolean }
export type Estado = {
	-- Teclas que no cuentan hasta que se suelten.
	bloqueadas: { [string]: boolean },
	-- La opción y el duelo del último cuadro (para notar cuándo cambian).
	opcion: Opcion?,
	enDuelo: boolean,
}

ReglasManejo.Opciones = table.freeze({ "WASD", "Flechas" } :: { Opcion })
ReglasManejo.PorDefecto = "WASD" :: Opcion

-- Cada grupo de teclas y la dirección de cada una.
local GRUPO: { [string]: string } = {
	W = "WASD",
	A = "WASD",
	S = "WASD",
	D = "WASD",
	Up = "Flechas",
	Left = "Flechas",
	Down = "Flechas",
	Right = "Flechas",
	DPadUp = "Cruz",
	DPadLeft = "Cruz",
	DPadDown = "Cruz",
	DPadRight = "Cruz",
}
local DIRECCION: { [string]: string } = {
	W = "Arriba",
	Up = "Arriba",
	DPadUp = "Arriba",
	A = "Izquierda",
	Left = "Izquierda",
	DPadLeft = "Izquierda",
	S = "Abajo",
	Down = "Abajo",
	DPadDown = "Abajo",
	D = "Derecha",
	Right = "Derecha",
	DPadRight = "Derecha",
}

-- Todas las teclas que se miran (para leerlas cada cuadro).
local TECLAS: { string } = {}
for tecla in GRUPO do
	table.insert(TECLAS, tecla)
end
table.sort(TECLAS)
ReglasManejo.Teclas = table.freeze(TECLAS)

-- Lo guardado o lo que llegó, limpio: si no es una opción que existe, la de
-- siempre.
function ReglasManejo.normalizar(valor: any): Opcion
	if valor == "Flechas" then
		return "Flechas" :: Opcion
	end
	return "WASD" :: Opcion
end

-- La otra opción (el botón de Opciones va alternando).
function ReglasManejo.siguiente(opcion: Opcion): Opcion
	return if opcion == "WASD" then "Flechas" :: Opcion else "WASD" :: Opcion
end

-- Hacia dónde apunta una tecla ("Arriba", "Izquierda"...), o nil.
function ReglasManejo.direccion(tecla: string): string?
	return DIRECCION[tecla]
end

-- Qué hace una tecla ahora: "maneja", "responde" o nada (nil).
function ReglasManejo.papel(tecla: string, opcion: Opcion, enDuelo: boolean): Papel?
	local grupo = GRUPO[tecla]
	if grupo == nil then
		return nil
	end
	if grupo == "Cruz" then
		if enDuelo then
			return "responde"
		end
		-- Fuera del duelo la cruz solo gira (arriba y abajo no hacen nada:
		-- se acelera con los gatillos).
		return if tecla == "DPadLeft" or tecla == "DPadRight" then "maneja" else nil
	end
	if not enDuelo then
		return "maneja"
	end
	return if grupo == opcion then "maneja" else "responde"
end

function ReglasManejo.nuevoEstado(): Estado
	return { bloqueadas = {}, opcion = nil, enDuelo = false }
end

-- Se llama cada cuadro, antes de leer el manejo. Si cambió el papel de las
-- teclas, las que están apretadas quedan bloqueadas hasta soltarlas, salvo
-- las que manejaban y siguen manejando (W apretada al empezar un duelo sigue
-- acelerando: soltarla no tendría sentido). Las que se soltaron vuelven a
-- contar.
function ReglasManejo.actualizar(estado: Estado, apretadas: Apretadas, opcion: Opcion, enDuelo: boolean)
	local antes: Opcion? = estado.opcion
	if antes ~= nil and (antes ~= opcion or estado.enDuelo ~= enDuelo) then
		for tecla, apretada in apretadas do
			if apretada then
				local seguia = ReglasManejo.papel(tecla, antes, estado.enDuelo) == "maneja"
					and ReglasManejo.papel(tecla, opcion, enDuelo) == "maneja"
				if not seguia then
					estado.bloqueadas[tecla] = true
				end
			end
		end
	end
	estado.opcion = opcion
	estado.enDuelo = enDuelo
	for tecla in estado.bloqueadas do
		if not apretadas[tecla] then
			estado.bloqueadas[tecla] = nil
		end
	end
end

-- Lo que dicen las teclas para manejar: giro (-1 a 1, + = izquierda, como
-- ManejoArcade), acelerar y frenar. Llama primero a actualizar.
function ReglasManejo.manejo(estado: Estado, apretadas: Apretadas, opcion: Opcion, enDuelo: boolean): (number, boolean, boolean)
	ReglasManejo.actualizar(estado, apretadas, opcion, enDuelo)
	local izquierda, derecha, acelerar, frenar = false, false, false, false
	for tecla, apretada in apretadas do
		if apretada and not estado.bloqueadas[tecla] and ReglasManejo.papel(tecla, opcion, enDuelo) == "maneja" then
			local d = DIRECCION[tecla]
			if d == "Izquierda" then
				izquierda = true
			elseif d == "Derecha" then
				derecha = true
			elseif d == "Arriba" then
				acelerar = true
			elseif d == "Abajo" then
				frenar = true
			end
		end
	end
	-- Izquierda y derecha juntas se anulan (como antes).
	local giro = (if izquierda then 1 else 0) - (if derecha then 1 else 0)
	return giro, acelerar, frenar
end

-- Una tecla recién apretada durante un duelo: la dirección que responde, o
-- nil si esa tecla maneja (o está bloqueada).
function ReglasManejo.respuesta(estado: Estado, tecla: string, opcion: Opcion): string?
	if estado.bloqueadas[tecla] or ReglasManejo.papel(tecla, opcion, true) ~= "responde" then
		return nil
	end
	return DIRECCION[tecla]
end

-- La ayuda suave del duelo: si el jugador no toca la dirección (giro 0), la
-- mulita gira hacia la pista, pero con un tope ("maximo", menos que el giro
-- entero): nunca dobla mejor que alguien que maneja bien. En cuanto el
-- jugador gira, manda él.
function ReglasManejo.ayuda(giroJugador: number, giroPista: number, maximo: number): number
	if giroJugador ~= 0 then
		return giroJugador
	end
	return math.clamp(giroPista, -maximo, maximo)
end

return ReglasManejo
