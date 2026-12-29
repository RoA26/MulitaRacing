--!strict
-- NombresPoderes
-- El nombre que se ve de cada poder sale SOLO de ConfiguracionPoderes (su
-- campo Nombre). Los textos lo piden con {nombre} (como está) o {NOMBRE}
-- (en mayúsculas, con tildes): así se cambia en un solo lugar.
--
-- Uso:
--   NombresPoderes.nombre("Vacio")                         --> "Vacío"
--   NombresPoderes.rellenar("¡{NOMBRE}! ¡QUÍTATE!", "Vacio") --> "¡VACÍO! ¡QUÍTATE!"

local ConfiguracionPoderes = require(script.Parent.ConfiguracionPoderes)

local NombresPoderes = {}

-- string.upper no sabe de tildes ni de la ñ (son de más de un byte).
local TILDES: { [string]: string } = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ñ"] = "Ñ", ["ü"] = "Ü" }

function NombresPoderes.mayusculas(texto: string): string
	local resultado = string.upper(texto)
	for chica, grande in TILDES do
		resultado = string.gsub(resultado, chica, grande)
	end
	return resultado
end

function NombresPoderes.nombre(clave: string): string
	local datos = (ConfiguracionPoderes :: any)[clave]
	if typeof(datos) == "table" and typeof(datos.Nombre) == "string" then
		return datos.Nombre
	end
	return clave
end

function NombresPoderes.rellenar(texto: string, clave: string): string
	local nombre = NombresPoderes.nombre(clave)
	-- gsub usa % como especial en el reemplazo: un nombre con % no rompe nada.
	local seguro = string.gsub(nombre, "%%", "%%%%")
	local grande = string.gsub(NombresPoderes.mayusculas(nombre), "%%", "%%%%")
	local r = string.gsub(texto, "{nombre}", seguro)
	r = string.gsub(r, "{NOMBRE}", grande)
	return r
end

return NombresPoderes
