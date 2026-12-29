--!strict
-- Prueba de ReglasPique con los números reales.

local Prueba = require("./Prueba")
local ReglasPique = require("../src/server/ReglasPique")
local ReglasEstamina = require("../src/server/ReglasEstamina")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")

local prueba = Prueba.nueva("ReglasPique")
local P = ConfiguracionMulita.Pique
local E = ConfiguracionMulita.Estamina
local G = ConfiguracionMulita.Galope

-- Suma varios galopes seguidos (en t) y devuelve el estado y cuántas veces
-- se activó.
local function galopes(estado: ReglasPique.Estado, lista: { string }, t: number): (ReglasPique.Estado, number, boolean)
	local activaciones, pelero = 0, false
	for _, r in lista do
		local nuevo, activo, fuePelero = ReglasPique.sumar(estado, r, t, P)
		estado = nuevo
		if activo then
			activaciones += 1
			pelero = fuePelero
		end
	end
	return estado, activaciones, pelero
end

-- Perfectos: 4 de 25 lo llenan, y es "pelero".
local e, n, pelero = galopes(ReglasPique.nuevo(), { "Perfecto", "Perfecto", "Perfecto" }, 0)
prueba.igual(e.carga, 75, "tres perfectos = 75")
prueba.igual(n, 0, "con 75 no se activa")
e, n, pelero = galopes(e, { "Perfecto" }, 0)
prueba.igual(n, 1, "el cuarto perfecto lo activa")
prueba.comprobar(pelero, "todos perfectos = pelero")
prueba.igual(e.carga, 0, "al activarse la carga vuelve a 0")
prueba.comprobar(ReglasPique.activo(e, P.Duracion - 0.01), "dura Duracion")
prueba.comprobar(not ReglasPique.activo(e, P.Duracion), "termina a los Duracion s")

-- Débiles: 12 cada uno, hacen falta 9; no es pelero.
e, n, pelero = galopes(ReglasPique.nuevo(), table.create(8, "Debil"), 0)
prueba.igual(e.carga, 96, "ocho débiles = 96")
e, n, pelero = galopes(e, { "Debil" }, 0)
prueba.igual(n, 1, "el noveno débil lo activa")
prueba.comprobar(not pelero, "con débiles no es pelero")

-- Mezcla: un débil entre perfectos quita el pelero.
e, n, pelero = galopes(ReglasPique.nuevo(), { "Perfecto", "Debil", "Perfecto", "Perfecto", "Perfecto" }, 0)
prueba.igual(n, 1, "mezcla se activa al pasar 100")
prueba.comprobar(not pelero, "mezcla no es pelero")

-- Perdido no suma ni resta, ni quita el pelero.
e = galopes(ReglasPique.nuevo(), { "Perfecto", "Perdido", "Perdido" }, 0)
prueba.igual(e.carga, 25, "perdido no suma")
e, n, pelero = galopes(e, { "Perfecto", "Perfecto", "Perfecto" }, 0)
prueba.comprobar(n == 1 and pelero, "perdidos en el medio siguen siendo pelero")

-- Se activa una sola vez al pasar de 100, y no carga mientras está activo.
e, n = galopes(ReglasPique.nuevo(), table.create(10, "Perfecto"), 0)
prueba.igual(n, 1, "una sola activación mientras está activo")
prueba.igual(e.carga, 0, "no carga mientras está activo")
-- Al terminar empieza otra vez desde 0.
e, n = galopes(e, { "Perfecto" }, P.Duracion + 1)
prueba.igual(e.carga, 25, "después de terminar vuelve a cargar desde 0")

-- La espera y la recarga con el pique activo.
prueba.igual(ReglasPique.espera(G.EsperaEntreGalopes, true, P), G.EsperaEntreGalopes / 2, "espera a la mitad")
prueba.igual(ReglasPique.espera(G.EsperaEntreGalopes, false, P), G.EsperaEntreGalopes, "espera normal")
prueba.igual(ReglasPique.factorRecarga(true, P), 2, "recarga al doble")

-- El tiempo real entre galopes queda en la mitad: después del turbo (que no
-- cambia) hay que esperar la espera Y que vuelva a alcanzar la estamina;
-- esa parte, que es la que se siente, baja a la mitad.
local function entreGalopes(activo: boolean): number
	local estamina = E.CostoGalope -- justo alcanza
	estamina = ReglasEstamina.cobrar(estamina, E)
	local t = 0 -- desde que termina el turbo
	local listoEspera = t + ReglasPique.espera(G.EsperaEntreGalopes, activo, P)
	local dt = 1 / 60
	while not (t >= listoEspera and ReglasEstamina.alcanza(estamina, E)) do
		estamina = ReglasEstamina.recargar(estamina, dt * ReglasPique.factorRecarga(activo, P), false, E)
		t += dt
	end
	return t
end
local sin, con = entreGalopes(false), entreGalopes(true)
prueba.comprobar(math.abs(con - sin / 2) < 0.05, string.format("con pique la espera después del turbo baja a la mitad (%.2f s contra %.2f s)", con, sin))

prueba.terminar()
