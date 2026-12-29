--!strict
-- Formato
-- Convierte números en textos para la pantalla.
-- Está aparte porque lo usan varias pantallas (la de carrera y la final) y así
-- todos los tiempos se ven igual.

local Formato = {}

-- 83.456 segundos → "1:23.45" (minutos:segundos.centésimas).
function Formato.tiempo(segundos: number): string
	-- Primero cortamos a centésimas. Si no, 59,999 se redondearía a "0:60.00".
	local centesimas = math.floor(segundos * 100)
	local minutos = math.floor(centesimas / 6000)
	local resto = (centesimas - minutos * 6000) / 100
	-- %05.2f = número con 2 decimales, rellenado con ceros hasta 5 caracteres
	-- (así 3,5 segundos se ve "03.50" y no "3.50").
	return string.format("%d:%05.2f", minutos, resto)
end

-- 1 → "1º", 2 → "2º"…
function Formato.ordinal(numero: number): string
	return tostring(numero) .. "º"
end

-- string.upper solo cambia las letras sin tilde ("Cañón" → "CAñóN"): las de
-- tilde y la ñ se cambian aparte.
local TILDES: { [string]: string } = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ñ"] = "Ñ", ["ü"] = "Ü" }
function Formato.mayusculas(texto: string): string
	local resultado = string.upper(texto)
	for chica, grande in TILDES do
		resultado = string.gsub(resultado, chica, grande)
	end
	return resultado
end

return Formato
