--!strict
-- ConfiguracionAyudas
-- Las ayudas de una línea que salen la PRIMERA vez que te toca cada poder o
-- cada duelo, y la práctica para quien entra por primera vez.
-- Lo que ya viste se guarda en tus datos (ServicioDatos): no se repite en la
-- próxima visita. Solo valen las claves de esta lista; el servidor ignora las
-- demás (nunca se confía en lo que dice el cliente).
-- En los textos, {b} es el botón del poder y {f} cómo se responden las flechas,
-- según con qué juegues (teclado, mando o celular).

-- Una ayuda por poder (el nombre del poder, como en ConfiguracionPoderes) y
-- por tipo de duelo.
local TEXTOS: { [string]: string } = {
	Rebuzno = "Rebuzno: {b} y empujas a los que están cerca",
	Herradura = "Herradura: {b} y vuela hacia el de adelante",
	Pulgas = "Pulgas: {b} y al primero se le da vuelta el volante",
	Globo = "Globo: {b} y das un salto largo hacia adelante",
	Alfalfa = "Alfalfa: {b} llena tu estamina; haz 3 perfectos",
	Bostezo = "Bostezo: {b} y los de alrededor se duermen",
	Poncho = "Poncho: {b} y ningún poder te toca por un rato",
	Bate = "Bate: {b} y mandas a volar al de adelante",
	Pique = "¡Pique!: {b} cerca de rivales para retarlos",
	TripleAcierto = "Triple acierto: {b} cuando la aguja pase por lo dorado",
	DueloPique = "Duelo: {f} hacia donde apunta cada flecha",
	DueloEvento = "Duelo de todos: {f} hacia donde apunta cada flecha",
}

-- La práctica de la primera vez.
local PRACTICA = "Practica"

-- Todas las claves que se pueden guardar.
local claves: { string } = { PRACTICA }
for clave in TEXTOS do
	table.insert(claves, clave)
end
table.sort(claves)

local ConfiguracionAyudas = {
	Practica = PRACTICA,
	Textos = table.freeze(TEXTOS),
	Claves = table.freeze(claves),

	-- El botón del poder y las flechas, según con qué se juega.
	BotonPoder = table.freeze({ teclado = "E", mando = "X", tactil = "PODER" }),
	Flechas = table.freeze({
		teclado = "flechas o WASD",
		mando = "la cruz del mando",
		tactil = "desliza el dedo",
	}),

	-- Segundos que se ve cada ayuda.
	Duracion = 5,
}

return table.freeze(ConfiguracionAyudas)
