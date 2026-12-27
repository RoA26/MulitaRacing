--!strict
-- Prueba
-- Ayudante común para las pruebas con luau: cuenta los fallos y al final corta el
-- programa con error() si hubo alguno (así comprobar.sh se detiene).

local Prueba = {}

export type Prueba = {
	comprobar: (condicion: boolean, mensaje: string) -> (),
	igual: (obtenido: any, esperado: any, mensaje: string) -> (),
	cerca: (obtenido: number, esperado: number, tolerancia: number, mensaje: string) -> (),
	terminar: () -> (),
}

function Prueba.nueva(nombre: string): Prueba
	local fallos = 0
	local total = 0

	local function comprobar(condicion: boolean, mensaje: string)
		total += 1
		if not condicion then
			fallos += 1
			print("FALLA [" .. nombre .. "]: " .. mensaje)
		end
	end

	local function igual(obtenido: any, esperado: any, mensaje: string)
		comprobar(
			obtenido == esperado,
			mensaje .. " (esperaba " .. tostring(esperado) .. ", salió " .. tostring(obtenido) .. ")"
		)
	end

	-- Para números con decimales: iguales salvo una diferencia chica.
	local function cerca(obtenido: number, esperado: number, tolerancia: number, mensaje: string)
		comprobar(
			math.abs(obtenido - esperado) <= tolerancia,
			mensaje .. " (esperaba " .. tostring(esperado) .. ", salió " .. tostring(obtenido) .. ")"
		)
	end

	local function terminar()
		if fallos > 0 then
			error(nombre .. ": " .. fallos .. " de " .. total .. " comprobaciones fallaron")
		end
		print(nombre .. ": " .. total .. " comprobaciones pasaron.")
	end

	return { comprobar = comprobar, igual = igual, cerca = cerca, terminar = terminar }
end

return Prueba
