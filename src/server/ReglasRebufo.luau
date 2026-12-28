--!strict
-- ReglasRebufo
-- Las cuentas del rebufo, puras (sin Roblox), para probarlas en
-- pruebas/ReglasRebufo.prueba.luau. Las usa ControlRebufo.
-- Las posiciones y velocidades llegan como números X y Z (lo de arriba y
-- abajo no importa: se mira el camino desde arriba).

local ReglasRebufo = {}

export type Config = {
	DistanciaMinima: number,
	DistanciaMaxima: number,
	Costado: number,
	VelocidadMinima: number,
	MismaDireccion: number,
	TiempoCarga: number,
	Duracion: number,
}

-- Lo que se recuerda de cada corredor: cuánto lleva detrás de alguien y
-- hasta qué hora le dura el rebufo.
export type Estado = {
	carga: number,
	hasta: number,
}

function ReglasRebufo.nuevoEstado(): Estado
	return { carga = 0, hasta = 0 }
end

-- ¿"a" va en el rebufo de "b"? (a = el de atrás, b = el de adelante.)
-- Los dos rápidos, en la misma dirección, y b delante de a, casi en su línea.
function ReglasRebufo.detras(ax: number, az: number, vax: number, vaz: number, bx: number, bz: number, vbx: number, vbz: number, cfg: Config): boolean
	local rapidezA = math.sqrt(vax * vax + vaz * vaz)
	local rapidezB = math.sqrt(vbx * vbx + vbz * vbz)
	if rapidezA < cfg.VelocidadMinima or rapidezB < cfg.VelocidadMinima then
		return false
	end
	-- Hacia dónde va a (de largo 1).
	local dx, dz = vax / rapidezA, vaz / rapidezA
	-- Misma dirección: el coseno del ángulo entre las dos velocidades.
	if (dx * vbx + dz * vbz) / rapidezB < cfg.MismaDireccion then
		return false
	end
	-- Dónde está b visto desde a: cuánto adelante (producto punto) y cuánto
	-- de costado (producto cruz).
	local rx, rz = bx - ax, bz - az
	local adelante = rx * dx + rz * dz
	local costado = math.abs(rx * dz - rz * dx)
	return adelante >= cfg.DistanciaMinima and adelante <= cfg.DistanciaMaxima and costado <= cfg.Costado
end

-- Un paso de "dt" segundos. "detras" = si ahora va en el rebufo de alguien.
-- Detrás, la carga sube; al llegar a TiempoCarga, el rebufo se activa y
-- dura Duracion más desde la última vez que estuvo detrás. Fuera, la carga
-- vuelve a 0 (hay que volver a cargarlo entero).
-- Devuelve hasta qué hora dura (0 o una hora pasada = no hay rebufo).
function ReglasRebufo.paso(estado: Estado, detras: boolean, dt: number, ahora: number, cfg: Config): number
	if detras then
		estado.carga = math.min(estado.carga + dt, cfg.TiempoCarga)
		-- (Con un margen chiquito: sumar 0,1 ocho veces da 0,7999… y no 0,8.)
		if estado.carga >= cfg.TiempoCarga - 1e-6 then
			estado.hasta = ahora + cfg.Duracion
		end
	else
		estado.carga = 0
	end
	return estado.hasta
end

return ReglasRebufo
