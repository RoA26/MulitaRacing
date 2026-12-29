--!strict
-- SacudidaCamara
-- Un temblor suave de la cámara cuando a tu mulita le pasa algo fuerte (un
-- golpe, un choque, un aterrizaje). Lo pide ImpactoCarrera y lo aplica
-- CamaraMulita al final de cada cuadro.
-- Con "efectos reducidos" no tiembla nada.
-- El temblor usa math.noise (ruido suave) en vez de números al azar: así la
-- cámara se mueve de forma continua y no a saltos, que marea más.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionImpacto = require(ReplicatedStorage.Compartido.ConfiguracionImpacto)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local SacudidaCamara = {}

local fuerza = 0
local desde = 0

-- Empieza un temblor de "amplitud" studs. Si ya había uno más fuerte, queda el
-- más fuerte (no se suman: así nunca se dispara).
function SacudidaCamara.sacudir(amplitud: number)
	if PreferenciasEfectos.reducidos() then
		return
	end
	local ahora = os.clock()
	if amplitud >= SacudidaCamara.fuerzaActual(ahora) then
		fuerza = amplitud
		desde = ahora
	end
end

-- Fuerza que le queda al temblor: baja en línea recta hasta 0.
function SacudidaCamara.fuerzaActual(ahora: number): number
	local duracion = ConfiguracionImpacto.DuracionSacudida
	local pasado = ahora - desde
	if pasado >= duracion then
		return 0
	end
	return fuerza * (1 - pasado / duracion)
end

-- ── Empujón ──
-- Un envión corto hacia adelante (al meter el pique): la cámara se acerca
-- "studs" a la mulita y vuelve, con forma de loma (seno) para que no salte.
local empujonFuerza = 0
local empujonDesde = 0
local empujonDura = 0

function SacudidaCamara.empujar(studs: number, duracion: number)
	if PreferenciasEfectos.reducidos() then
		return
	end
	empujonFuerza = studs
	empujonDesde = os.clock()
	empujonDura = math.max(duracion, 0.01)
end

-- Cuántos studs hacia adelante en este cuadro (0 si no hay empujón).
function SacudidaCamara.empujon(): number
	local t = (os.clock() - empujonDesde) / empujonDura
	if t >= 1 or PreferenciasEfectos.reducidos() then
		return 0
	end
	return empujonFuerza * math.sin(t * math.pi)
end

-- Cuánto correr la cámara en este cuadro (en studs, en el espacio del mundo).
function SacudidaCamara.desplazamiento(): Vector3
	local ahora = os.clock()
	local f = SacudidaCamara.fuerzaActual(ahora)
	if f <= 0 or PreferenciasEfectos.reducidos() then
		return Vector3.zero
	end
	local t = ahora * ConfiguracionImpacto.FrecuenciaSacudida
	return Vector3.new(math.noise(t, 0.3), math.noise(t, 7.1), math.noise(t, 13.7)) * f * 2
end

return SacudidaCamara
