--!strict
-- ConfiguracionMulita
-- Aquí viven todos los números que deciden cómo se mueve una mulita.
-- ¿Por qué en un archivo aparte? Para ajustar el juego cambiando un número aquí,
-- sin tener que buscar y tocar la lógica (donde es fácil romper algo).
-- Está en "shared" porque lo necesitan el servidor (para validar) y el cliente
-- (para los controles).

local ConfiguracionMulita = {
	-- Velocidad caminando, en studs por segundo.
	-- 16 es la velocidad por defecto de los personajes de Roblox: así caminar se
	-- siente "normal" y lo especial es la bola.
	VelocidadCaminando = 16,

	-- Velocidad máxima enrollada en bola, en studs por segundo.
	-- Mucho más alta que caminando porque es la recompensa por ir en bola,
	-- que será más difícil de controlar.
	VelocidadEnBola = 40,

	-- Segundos que tarda en enrollarse.
	-- No es instantáneo a propósito: si lo fuera, siempre convendría ir en bola
	-- y elegir cuándo enrollarse dejaría de importar.
	TiempoParaEnrollarse = 0.4,

	-- Segundos de espera, después de desenrollarse, antes de poder enrollarse otra vez.
	-- Evita que alguien apriete el botón sin parar para tener lo mejor de los dos modos.
	EsperaEntreEnrollados = 1,
}

-- table.freeze "congela" la tabla: ningún otro script puede cambiar estos valores
-- mientras el juego corre. Así, si algún script intenta modificarlos por error,
-- Roblox muestra un error en vez de cambiar la velocidad de todos en silencio.
return table.freeze(ConfiguracionMulita)
