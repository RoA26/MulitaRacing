--!strict
-- ConfiguracionAyudas
-- Las ayudas de una línea que salen la PRIMERA vez que te toca cada poder o
-- cada duelo, y la práctica para quien entra por primera vez.
-- Lo que ya viste se guarda en tus datos (ServicioDatos): no se repite en la
-- próxima visita. Solo valen las claves de esta lista; el servidor ignora las
-- demás (nunca se confía en lo que dice el cliente).
-- En los textos, {b} es el botón del poder, {q} el de cambiar de poder y {f}
-- cómo se responden las flechas, según con qué juegues (teclado, mando o
-- celular). {nombre} es el nombre del poder, tal como está en
-- ConfiguracionPoderes (ver NombresPoderes): así se cambia en un solo lugar.

-- Una ayuda por poder (el nombre del poder, como en ConfiguracionPoderes),
-- por tipo de duelo y por evento de la carrera (meteorito y rebufo).
local TEXTOS: { [string]: string } = {
	Rebuzno = "Rebuzno: {b} y empujas a los que están cerca",
	Penon = "Peñón: {b} y rueda por la pista hacia los de adelante",
	Pulgas = "Pulgas: {b} y al primero se le da vuelta el volante",
	Globo = "Globo: {b} y das un salto largo hacia adelante",
	Bostezo = "Bostezo: {b} y los de alrededor se duermen",
	Gorra = "La gorra del difunto Pupi: {b} y ningún poder te toca por 5 s",
	Batazo = "Batazo: {b} y un bate volador persigue al de adelante",
	MaxSpeed = "{nombre}: {b} y te tomas un turbo de 3 segundos",
	Varilla = "Varilla: 3 cargas; cada {b} deja una detrás. ¡No la choques tú!",
	Vive200 = "{nombre}: {b} y galopa al ritmo: cada perfecto seguido va más rápido",
	Johnatan = "{nombre}: {b} y el mazo marca al de adelante: si no galopa, le cae un rayo",
	Tapa = "Tapa de olla: {b} y rebota en los muros y en hasta 3 rivales",
	Caldero = "Caldero: {b} y te salva de un golpe",
	Vacio = "{nombre}: {b} y un hueco avanza por tu carril y borra lo que toca",
	Doom = "{nombre}: {b} y caen láseres sobre todos: ¡sal del círculo verde!",
	-- La primera vez que llevas dos poderes.
	DosPoderes = "Llevas dos poderes: {q} los cambia de lugar",
	DueloEvento = "Duelo de todos: {f} hacia donde apunta cada flecha",
	-- Los eventos de la carrera (no son poderes).
	Meteorito = "¡Meteorito! Sal del círculo rojo antes de que caiga",
	Rebufo = "Rebufo: detrás de un rival vas un poco más rápido; ¡pásalo!",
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
	BotonCambiar = table.freeze({ teclado = "Q", mando = "B", tactil = "CAMBIAR" }),
	Flechas = table.freeze({
		mando = "la cruz del mando",
		tactil = "desliza el dedo a la derecha",
	}),
	-- En el teclado responden las teclas que NO manejan (opción "Manejo").
	RespuestaTeclado = table.freeze({
		WASD = "las flechas",
		Flechas = "W A S D",
	}),

	-- Segundos que se ve cada ayuda.
	Duracion = 5,
}

return table.freeze(ConfiguracionAyudas)
