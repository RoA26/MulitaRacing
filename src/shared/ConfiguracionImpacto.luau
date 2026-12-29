--!strict
-- ConfiguracionImpacto
-- Cómo se mueven las mulitas en pantalla (inclinarse, saltar, encabritarse,
-- tambalearse) y la sacudida de cámara y el polvo de los golpes.
-- Todo es solo de imagen: lo hace cada computadora para sí y no cambia la
-- física ni el resultado de la carrera.
-- Sin destellos: las partículas son polvo y estrellitas que no brillan
-- (LightEmission 0) y se desvanecen despacio; nada cambia el brillo de la
-- pantalla.

local ConfiguracionImpacto = {
	-- ── Inclinación en las curvas ──
	-- Grados de inclinación por cada radián por segundo de giro, y el máximo.
	FactorInclinacion = 7,
	InclinacionMaxima = 12,
	-- Qué tan rápido sigue a la inclinación buscada (más alto = más rápido).
	SuavizadoInclinacion = 8,

	-- ── Trote ──
	-- La mulita sube y baja un poquito al correr: altura del rebote (studs) y
	-- rebotes por cada stud recorrido.
	AlturaTrote = 0.12,
	RebotesPorStud = 0.11,

	-- ── Saltos ──
	-- En el aire levanta la nariz al subir y la baja al caer: grados por cada
	-- stud/s de velocidad vertical, y el máximo.
	FactorCabeceo = 0.8,
	CabeceoMaximo = 15,
	-- Al aterrizar se hunde un poco y levanta polvo, si estuvo en el aire al
	-- menos TiempoMinimoAire segundos (así un escalón no cuenta).
	TiempoMinimoAire = 0.3,
	Hundimiento = 0.35,
	DuracionAterrizaje = 0.3,
	-- Largo del rayo que busca el suelo debajo del centro de la mulita.
	LargoRayoSuelo = 3.5,

	-- ── Golpear (usar rebuzno, peñón, batazo, Johnatan o tapa) ──
	-- Se encabrita: levanta las patas de adelante.
	Encabritado = 20,
	DuracionEncabritado = 0.45,
	PoderesQueGolpean = table.freeze({ Rebuzno = true, Penon = true, Batazo = true, Johnatan = true, Tapa = true, Vacio = true, Doom = true }),

	-- ── Ser golpeada ──
	-- Se tambalea de costado: grados al principio, oscilaciones por segundo y
	-- duración (se va apagando).
	Tambaleo = 22,
	OscilacionesTambaleo = 2.5,
	DuracionTambaleo = 0.8,
	-- Y, para que sea chistoso, la mulita da una vuelta entera de costado
	-- (grados) en el aire, un poco más arriba, rápido: el control vuelve
	-- enseguida (lo decide el servidor, ver SinControl de cada golpe). Con
	-- "efectos reducidos" no da la vuelta.
	Voltereta = 360,
	DuracionVoltereta = 0.6,
	AlturaVoltereta = 1.2,

	-- ── Choque contra un muro (solo tu mulita) ──
	-- Si pierde más de esta velocidad (studs/s) de un cuadro al siguiente,
	-- cuenta como choque.
	PerdidaChoque = 18,

	-- ── Sacudida de cámara (solo cuando le pasa algo a TU mulita) ──
	-- Desplazamiento máximo (studs) y duración. Es un temblor suave que se apaga
	-- solo; con "efectos reducidos" no hay sacudida.
	SacudidaGolpe = 1,
	SacudidaChoque = 0.35,
	SacudidaAterrizaje = 0.2,
	DuracionSacudida = 0.35,
	-- El meteorito: tiembla más cuanto más cerca cayó (entero en el lugar,
	-- nada desde DistanciaSacudidaMeteorito studs).
	SacudidaMeteorito = 1.2,
	DistanciaSacudidaMeteorito = 120,
	-- Qué tan rápido tiembla (cambios por segundo). Bajo a propósito: un temblor
	-- muy rápido marea.
	FrecuenciaSacudida = 9,

	-- ── Polvo y estrellitas ──
	ColorPolvo = Color3.fromRGB(205, 185, 150),
	ColorEstrellas = Color3.fromRGB(255, 220, 90),
	PolvoAterrizaje = 10,
	PolvoGolpe = 12,
	EstrellasGolpe = 12,
	PolvoChoque = 8,

	-- ── Efectos reducidos ──
	-- Las animaciones se hacen más chicas en esta proporción (y no hay sacudida
	-- ni partículas).
	ProporcionReducida = 0.4,
}

return table.freeze(ConfiguracionImpacto)
