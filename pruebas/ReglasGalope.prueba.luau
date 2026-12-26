--!strict
-- Prueba de ReglasGalope, fuera de Studio, con el programa "luau".
-- La corre scripts/comprobar.sh, que le pasa los números reales de
-- ConfiguracionMulita.Galope como argumentos (en este orden):
--   DuracionAnillo VentanaPerfecta TiempoMinimoConfirmacion TiempoMaximoAtraso
-- Si algo falla, error() corta el programa y comprobar.sh se detiene.

local ReglasGalope = require("../src/server/ReglasGalope")

-- "..." son los argumentos que recibe el script.
local argumentos = { ... }
local function leer(indice: number): number
	local valor = tonumber(argumentos[indice])
	if valor == nil then
		error("Falta el argumento " .. indice .. " (ver el comentario de arriba)")
	end
	return valor
end

local tiempos: ReglasGalope.Tiempos = {
	DuracionAnillo = leer(1),
	VentanaPerfecta = leer(2),
	TiempoMinimoConfirmacion = leer(3),
	TiempoMaximoAtraso = leer(4),
}

local fallos = 0
local function comprobar(condicion: boolean, mensaje: string)
	if not condicion then
		fallos += 1
		print("FALLA: " .. mensaje)
	end
end

-- Recorremos todos los tiempos de 0 a 2 segundos, de milésima en milésima.
local paso = 0.001
local t = 0
while t <= 2 do
	local resultado = ReglasGalope.clasificar(t, tiempos)
	local texto = string.format("%.3f s → %s", t, resultado)

	-- 1. Antes del tiempo mínimo (doble toque): siempre perdido, nunca turbo.
	if t < tiempos.TiempoMinimoConfirmacion then
		comprobar(resultado == "Perdido", "doble toque dio turbo: " .. texto)
	end
	-- 2. Perfecto solo dentro de la ventana.
	if resultado == "Perfecto" then
		comprobar(math.abs(t - tiempos.DuracionAnillo) <= tiempos.VentanaPerfecta, "perfecto fuera de la ventana: " .. texto)
	end
	-- 3. Pasado el atraso máximo: perdido.
	if t > tiempos.DuracionAnillo + tiempos.TiempoMaximoAtraso then
		comprobar(resultado == "Perdido", "turbo demasiado tarde: " .. texto)
	end
	t += paso
end

-- 4. El perfecto tiene que poder lograrse (el tiempo mínimo no lo tapa).
comprobar(
	tiempos.TiempoMinimoConfirmacion < tiempos.DuracionAnillo - tiempos.VentanaPerfecta,
	"el tiempo mínimo tapa la ventana perfecta"
)
comprobar(ReglasGalope.clasificar(tiempos.DuracionAnillo, tiempos) == "Perfecto", "apretar justo no da perfecto")

-- 5. Un doble toque real tarda ~0,15–0,25 s. Aunque el lag separe los dos
-- mensajes 0,1 s más, sigue siendo perdido.
for _, dobleToque in { 0.05, 0.15, 0.25 } do
	comprobar(ReglasGalope.clasificar(dobleToque + 0.1, tiempos) == "Perdido", "doble toque de " .. dobleToque .. " s con lag dio turbo")
end

if fallos > 0 then
	error(fallos .. " comprobaciones fallaron")
end
print("ReglasGalope: todas las comprobaciones pasaron.")
