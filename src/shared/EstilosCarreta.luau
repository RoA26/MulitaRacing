--!strict
-- EstilosCarreta
-- Decide qué estilo lleva cada parte de la carreta. Las skins pueden elegir
-- un estilo por parte ({ Ruedas = "Dorada" }); lo que no eligen, o lo que no
-- existe (un nombre viejo, un error), queda con el estilo por defecto. Así una
-- skin rota nunca deja una carreta a medio armar.
-- Sin Roblox: se puede probar fuera del juego (por eso la configuración
-- llega como argumento).

-- Lo que se usa de ConfiguracionCarreta.
export type Config = {
	Partes: { string },
	Estilos: { [string]: { [string]: any } },
	PorDefecto: { [string]: string },
}

local EstilosCarreta = {}

-- Devuelve { [parte]: Estilo } con TODAS las partes.
function EstilosCarreta.resolver(
	C: Config,
	elegidos: { [string]: string }?
): { [string]: any }
	local resultado: { [string]: any } = {}
	for _, parte in C.Partes do
		local estilos = C.Estilos[parte]
		local nombre = if elegidos ~= nil then elegidos[parte] else nil
		local estilo = if typeof(nombre) == "string" then estilos[nombre] else nil
		resultado[parte] = estilo or estilos[C.PorDefecto[parte]]
	end
	return resultado
end

-- ¿Es válida una elección de partes? (para revisar las skins en las pruebas)
function EstilosCarreta.valida(C: Config, elegidos: { [string]: string }): boolean
	for parte, nombre in elegidos do
		local estilos = C.Estilos[parte]
		if estilos == nil or estilos[nombre] == nil then
			return false
		end
	end
	return true
end

return EstilosCarreta
