--!strict
-- Prueba de ReglasVelocidad: nadie es castigado por moverse legítimamente
-- (turbo, súper turbo, bajadas, choques, golpes y empujones de poderes,
-- reapariciones) y las trampas sí se castigan.
-- Simula una mulita cuadro a cuadro con las mismas reglas de rapidez que
-- ManejoArcade y la configuración real.

local Prueba = require("./Prueba")
local ReglasVelocidad = require("../src/server/ReglasVelocidad")
local ConfiguracionMulita = require("../.herramientas/pruebas/ConfiguracionMulita")
local ConfiguracionPoderes = require("../.herramientas/pruebas/ConfiguracionPoderes")
local ReglasPoderes = require("../src/server/ReglasPoderes")
local ConfiguracionDuelo = require("../.herramientas/pruebas/ConfiguracionDuelo")

local prueba = Prueba.nueva("ReglasVelocidad")
local Manejo = ConfiguracionMulita.Manejo
local Galope = ConfiguracionMulita.Galope
local Validacion = ConfiguracionMulita.ValidacionVelocidad
local DT = 1 / 60
local GRAVEDAD = 196.2

-- La bajada más empinada que permite la prueba de las pistas (1 de alto cada
-- 4 de largo), como seno del ángulo. La del Volcán (12 en 60) es algo menos.
local PENDIENTE_MAXIMA = 0.25 / math.sqrt(1 + 0.25 ^ 2)

local function acercar(valor: number, objetivo: number, paso: number): number
	if valor < objetivo then
		return math.min(valor + paso, objetivo)
	end
	return math.max(valor - paso, objetivo)
end

-- Una mulita simulada.
type Simulada = {
	t: number,
	x: number,
	z: number,
	-- Rapidez a lo largo de la dirección de marcha, y ángulo de marcha.
	rapidez: number,
	angulo: number,
	-- Velocidad extra de costado (empujones), que el manejo va absorbiendo.
	costadoX: number,
	costadoZ: number,
	turboHasta: number,
	turboExtra: number,
	sinControlHasta: number,
	autorizaciones: { ReglasVelocidad.Autorizacion },
	estado: ReglasVelocidad.Estado<number>,
	castigos: number,
	ultimoMotivo: string?,
}

local function nueva(): Simulada
	return {
		t = 1000,
		x = 0,
		z = 0,
		rapidez = 0,
		angulo = 0,
		costadoX = 0,
		costadoZ = 0,
		turboHasta = 0,
		turboExtra = 0,
		sinControlHasta = 0,
		autorizaciones = {},
		estado = ReglasVelocidad.nuevoEstado(),
		castigos = 0,
		ultimoMotivo = nil,
	}
end

-- Avanza un cuadro. "pendiente": seno del ángulo de la bajada (positivo = baja).
-- "giro": radianes por segundo que dobla.
local function paso(m: Simulada, pendiente: number, giro: number)
	m.t += DT
	if m.t >= m.sinControlHasta then
		-- Con control: aceleran hacia la máxima (o la del turbo), y el agarre
		-- absorbe el empujón de costado convirtiéndolo en rapidez (como el
		-- derrape de ManejoArcade, que conserva el largo de la velocidad).
		local costado = math.sqrt(m.costadoX ^ 2 + m.costadoZ ^ 2)
		if costado > 0 then
			m.rapidez = math.sqrt(m.rapidez ^ 2 + costado ^ 2)
			m.costadoX, m.costadoZ = 0, 0
		end
		if m.t < m.turboHasta then
			m.rapidez = acercar(m.rapidez, Manejo.VelocidadMaxima + m.turboExtra, Galope.AceleracionTurbo * DT)
		else
			m.rapidez = acercar(m.rapidez, Manejo.VelocidadMaxima, Manejo.Aceleracion * DT)
		end
		m.rapidez += GRAVEDAD * pendiente * Manejo.EmpujePendientes * DT
		m.angulo += giro * DT
	end
	-- Sin control (empujada por el servidor): sigue con la velocidad que tiene.
	local vx = -math.sin(m.angulo) * m.rapidez + m.costadoX
	local vz = -math.cos(m.angulo) * m.rapidez + m.costadoZ
	m.x += vx * DT
	m.z += vz * DT

	local sinMargen = ReglasVelocidad.velocidadSinMargen(
		Manejo.VelocidadMaxima,
		m.turboHasta,
		m.turboExtra,
		m.autorizaciones,
		m.t,
		Validacion
	)
	local permitida = ReglasVelocidad.permitida(sinMargen, Validacion)
	local motivo = ReglasVelocidad.revisar(m.estado, m.t, DT, m.x, m.z, vx, vz, 0, permitida, Validacion)
	if motivo ~= nil then
		m.castigos += 1
		m.ultimoMotivo = motivo
		m.estado = ReglasVelocidad.nuevoEstado()
	end
end

local function correr(m: Simulada, segundos: number, pendiente: number?, giro: number?)
	for _ = 1, math.floor(segundos / DT) do
		paso(m, pendiente or 0, giro or 0)
	end
end

-- Lo que hace el servidor al dar un turbo (ControlGalope).
local function turbo(m: Simulada, extra: number, duracion: number)
	m.turboHasta = m.t + duracion
	m.turboExtra = extra
end

-- Lo que hace el servidor al empujar (ServicioMulitas.aplicarImpulso):
-- autoriza y suma la velocidad. (vx, vz) horizontal, vy vertical.
local function empujar(m: Simulada, vx: number, vy: number, vz: number, duracion: number)
	local largo = math.sqrt(vx * vx + vy * vy + vz * vz)
	ReglasVelocidad.autorizar(m.autorizaciones, largo, duracion + Validacion.MargenTrasImpulso, m.t, Validacion)
	m.sinControlHasta = m.t + duracion
	m.costadoX += vx
	m.costadoZ += vz
end

local function sinCastigo(m: Simulada, mensaje: string)
	prueba.comprobar(m.castigos == 0, mensaje .. ": castigada (" .. tostring(m.ultimoMotivo) .. ")")
end

-- ── Movimiento legítimo: nunca se castiga ─────────────────────────────────────

do -- A toda velocidad, en recta y en curva cerrada, un buen rato.
	local m = nueva()
	correr(m, 30)
	correr(m, 30, 0, math.rad(Manejo.VelocidadGiro))
	sinCastigo(m, "manejo normal")
end

do -- Galopes perfectos seguidos, todo lo seguido que permite la espera.
	local m = nueva()
	correr(m, 5)
	for _ = 1, 20 do
		turbo(m, Galope.Perfecto.VelocidadExtra, Galope.Perfecto.Duracion)
		correr(m, Galope.Perfecto.Duracion + Galope.EsperaEntreGalopes)
	end
	sinCastigo(m, "galopes perfectos")
end

do -- Turbo que termina en plena bajada (frena más lento) y bajada larga.
	local m = nueva()
	correr(m, 5)
	turbo(m, Galope.Perfecto.VelocidadExtra, Galope.Perfecto.Duracion)
	correr(m, Galope.Perfecto.Duracion)
	correr(m, 10, 0.15)
	sinCastigo(m, "turbo en bajada")
end

do -- Turbo que termina en la bajada más empinada permitida, y la bajada sigue: ahí una mulita pasada de velocidad frena lo
	-- más lento posible.
	local m = nueva()
	correr(m, 5)
	turbo(m, Galope.Perfecto.VelocidadExtra, Galope.Perfecto.Duracion)
	correr(m, Galope.Perfecto.Duracion)
	correr(m, 10, PENDIENTE_MAXIMA)
	sinCastigo(m, "turbo en la bajada más empinada")
end

do -- Súper turbos de distintos tamaños: el servidor los escribe como un turbo.
	for extra = 20, 140, 20 do
		local m = nueva()
		correr(m, 5)
		turbo(m, extra, 4)
		correr(m, 15)
		sinCastigo(m, "súper turbo de " .. extra)
	end
end

do -- El súper turbo real: con alfalfa, dos perfectos y el súper turbo, en
	-- recta y terminando en la bajada.
	local Super = ConfiguracionMulita.SuperTurbo
	for _, pendiente in { 0, 0.15 } do
		local m = nueva()
		correr(m, 5)
		turbo(m, Galope.Perfecto.VelocidadExtra, Galope.Perfecto.Duracion)
		correr(m, Galope.Perfecto.Duracion + Galope.EsperaEntreGalopes + Galope.DuracionAnillo)
		turbo(m, Galope.Perfecto.VelocidadExtra, Galope.Perfecto.Duracion)
		correr(m, Galope.Perfecto.Duracion + Galope.EsperaEntreGalopes + Galope.DuracionAnillo)
		turbo(m, Super.VelocidadExtra, Super.Duracion)
		correr(m, Super.Duracion)
		correr(m, 10, pendiente)
		sinCastigo(m, "súper turbo real, pendiente " .. pendiente)
	end
end

do -- Choques entre mulitas (sin autorización): un golpe corto de 1,5 veces.
	local m = nueva()
	correr(m, 5)
	for _ = 1, 10 do
		m.costadoX += Manejo.VelocidadMaxima * 0.5
		m.sinControlHasta = m.t + 0.15
		correr(m, 3)
	end
	sinCastigo(m, "choques")
end

do -- Golpes y empujones de poderes: de 10 a 150 studs/s, de costado, hacia
	-- adelante, hacia atrás y hacia arriba, de 0,2 a 2 s sin control, a toda
	-- velocidad y con turbo.
	local direcciones = { { 1, 0, 0 }, { 0, 0, -1 }, { 0, 0, 1 }, { 0.7, 0.7, 0 }, { 0, 1, 0 } }
	for fuerza = 10, 150, 20 do
		for _, d in direcciones do
			for _, duracion in { 0.2, 0.6, 1, 2 } do
				for _, conTurbo in { false, true } do
					local m = nueva()
					correr(m, 5)
					if conTurbo then
						turbo(m, Galope.Perfecto.VelocidadExtra, Galope.Perfecto.Duracion)
						correr(m, 0.5)
					end
					empujar(m, d[1] * fuerza, d[2] * fuerza, d[3] * fuerza, duracion)
					correr(m, 10)
					sinCastigo(m, string.format("empujón %d (%g,%g,%g) %g s turbo=%s", fuerza, d[1], d[2], d[3], duracion, tostring(conTurbo)))
				end
			end
		end
	end
end

do -- Dos golpes casi juntos: las autorizaciones se suman.
	local m = nueva()
	correr(m, 5)
	empujar(m, 60, 0, 0, 0.5)
	correr(m, 0.2)
	empujar(m, 60, 0, 0, 0.5)
	correr(m, 10)
	sinCastigo(m, "dos golpes seguidos")
end

do -- Reaparición: al teletransportar, el servidor empieza la medición de cero.
	local m = nueva()
	correr(m, 5)
	m.estado = ReglasVelocidad.nuevoEstado()
	m.x += 500
	correr(m, 5)
	sinCastigo(m, "reaparición")
end

do -- Los golpes reales de los poderes (con la configuración de los poderes):
	-- a toda velocidad y con turbo, varias veces seguidas.
	local R, H, G = ConfiguracionPoderes.Rebuzno, ConfiguracionPoderes.Penon, ConfiguracionPoderes.Globo
	for _, conTurbo in { false, true } do
		local m = nueva()
		correr(m, 5)
		for _ = 1, 5 do
			if conTurbo then
				turbo(m, Galope.Perfecto.VelocidadExtra, Galope.Perfecto.Duracion)
				correr(m, 0.5)
			end
			-- Rebuzno de alguien que está al costado.
			local rx, ry, rz = ReglasPoderes.empujeRebuzno(5, 0, R.Radio, R.Fuerza, R.Arriba)
			empujar(m, rx or 0, ry, rz, R.SinControl)
			correr(m, 1)
			-- Peñón (como todos los golpes que mandan a volar): frena según
			-- la velocidad que lleva.
			local vz = -m.rapidez
			local hx, hy, hz = ReglasPoderes.golpe(0, vz, H.Frenado, H.Arriba)
			empujar(m, hx, hy, hz, H.SinControl)
			correr(m, 1)
			-- Globo (lo usa ella misma).
			local gx, gy, gz = ReglasPoderes.saltoGlobo(0, -1, G.Adelante, G.Arriba)
			empujar(m, gx, gy, gz, G.SinControl)
			correr(m, 3)
		end
		sinCastigo(m, "golpes de poderes, turbo=" .. tostring(conTurbo))
	end
end

do -- Duelo de flechas: cámara lenta (si FactorLento < 1, frena de golpe)
	-- durante el aviso y las flechas, y después el premio más fuerte del
	-- evento (súper turbo demencial), en bajada. Y galopes perfectos seguidos
	-- con el pique activo (la espera a la mitad).
	local D = ConfiguracionDuelo
	local m = nueva()
	correr(m, 4)
	local lento = Manejo.VelocidadMaxima * D.FactorLento
	local duracion = D.Evento.Aviso + D.Flechas * (D.TiempoPrimera + D.PausaEntreFlechas)
	for _ = 1, math.floor(duracion / DT) do
		m.rapidez = math.min(m.rapidez, lento)
		paso(m, 0, 0)
		m.rapidez = math.min(m.rapidez, lento)
	end
	local demencial = D.Evento.Premios[1]
	turbo(m, demencial.VelocidadExtra, demencial.Duracion)
	correr(m, demencial.Duracion, 0.3)
	correr(m, 2)
	for _ = 1, 3 do
		turbo(m, Galope.Perfecto.VelocidadExtra, Galope.Perfecto.Duracion)
		correr(m, Galope.Perfecto.Duracion + Galope.EsperaEntreGalopes * ConfiguracionMulita.Pique.FactorEspera, 0.3)
	end
	sinCastigo(m, "duelo: cámara lenta y premios")
end

-- Empujada por una IA en turbo justo antes de una cresta (visto en Studio en
-- la meseta del Volcán): la IA la arrastra a su velocidad y después vuela
-- más de un segundo sin poder frenar. Simula lo que hace ValidarVelocidad:
-- anota el empuje en cada cuadro que siguen pegadas.
local function empujadaYVuela(conEmpuje: boolean): Simulada
	local m = nueva()
	correr(m, 5)
	local velocidadIA = Manejo.VelocidadMaxima + Galope.Perfecto.VelocidadExtra
	for _ = 1, math.floor(0.4 / DT) do
		m.rapidez = velocidadIA
		if conEmpuje then
			local extra = velocidadIA - Manejo.VelocidadMaxima + Validacion.ExtraChoque
			ReglasVelocidad.anotarEmpuje(m.autorizaciones, extra, Validacion.DuracionEmpuje, m.t, Validacion)
		end
		paso(m, 0, 0)
	end
	-- En el aire: sin control, y la bajada le suma un poco.
	m.rapidez = velocidadIA + 3
	m.sinControlHasta = m.t + 1.2
	correr(m, 1.2)
	correr(m, 5)
	return m
end

do
	sinCastigo(empujadaYVuela(true), "empujada por una IA en turbo antes de una cresta")
	-- Sin la autorización del empuje, el mismo caso se castigaba: así se sabe
	-- que la prueba de arriba mira el problema real.
	prueba.comprobar(empujadaYVuela(false).castigos > 0, "sin autorizar el empuje, la víctima se castigaba")
end

do -- Un toque de una IA lenta que la lanza (visto en Studio en la largada:
	-- de 14 a 77 studs/s en un cuadro, la física separando dos mulitas
	-- encimadas), y después no frena (sin teclas, o en el aire). La IA iba
	-- despacio, así que solo cubre el extra fijo del choque.
	local function lanzada(conEmpuje: boolean): Simulada
		local m = nueva()
		correr(m, 1)
		m.rapidez = 14
		if conEmpuje then
			ReglasVelocidad.anotarEmpuje(m.autorizaciones, Validacion.ExtraChoque, Validacion.DuracionEmpuje, m.t, Validacion)
		end
		m.rapidez = 77
		m.sinControlHasta = m.t + 1.2
		correr(m, 1.2)
		correr(m, 5)
		return m
	end
	sinCastigo(lanzada(true), "lanzada por el toque de una IA lenta")
	prueba.comprobar(lanzada(false).castigos > 0, "sin autorizar el toque, la lanzada se castigaba")
end

-- Lo que hace ValidarVelocidad mientras una IA a "velocidadIA" la toca.
local function tocar(m: Simulada, velocidadIA: number)
	local deMas = math.max(velocidadIA - Manejo.VelocidadMaxima, 0)
	ReglasVelocidad.anotarEmpuje(m.autorizaciones, deMas + Validacion.ExtraChoque, Validacion.DuracionEmpuje, m.t, Validacion)
end

do -- Empujón legítimo largo: una IA en turbo la arrastra de costado 2 s
	-- (pegadas, la IA la lleva a su velocidad), y después sigue normal.
	local m = nueva()
	correr(m, 3)
	local velocidadIA = Manejo.VelocidadMaxima + Galope.Perfecto.VelocidadExtra
	for _ = 1, math.floor(2 / DT) do
		tocar(m, velocidadIA)
		m.rapidez = velocidadIA
		paso(m, 0, 0)
	end
	correr(m, 5)
	sinCastigo(m, "arrastrada 2 s por una IA en turbo")
end

do -- Varios empujones seguidos: 6 choques que la lanzan a 77, cada 1,5 s,
	-- y entre choque y choque no frena (en el aire o sin teclas).
	local m = nueva()
	correr(m, 3)
	for _ = 1, 6 do
		tocar(m, Manejo.VelocidadMaxima)
		m.rapidez = 77
		m.sinControlHasta = m.t + 1
		correr(m, 1.5)
	end
	correr(m, 5)
	sinCastigo(m, "6 empujones seguidos")
	-- Y los empujones no se acumulan: queda una sola autorización.
	local empujes = 0
	for _, autorizacion in m.autorizaciones do
		if autorizacion.empuje then
			empujes += 1
		end
	end
	prueba.comprobar(empujes <= 1, "los empujones seguidos no se acumulan")
end

do -- El empuje se anota en cada cuadro, pero no se suma: sigue valiendo lo
	-- que va de más la IA, no 60 veces eso.
	local lista: { ReglasVelocidad.Autorizacion } = {}
	for i = 1, 60 do
		ReglasVelocidad.anotarEmpuje(lista, 30, 1, 1000 + i * DT, Validacion)
	end
	prueba.igual(#lista, 1, "una sola autorización de empuje")
	prueba.igual(ReglasVelocidad.extraAutorizado(lista, 1001, Validacion), 30, "el empuje no se suma cuadro a cuadro")
	-- Y se termina: pasada la duración, la gracia y la bajada, no queda nada.
	prueba.igual(ReglasVelocidad.extraAutorizado(lista, 1030, Validacion), 0, "el empuje se vence")
	-- Un golpe de poder al mismo tiempo sí se suma (son cosas distintas).
	ReglasVelocidad.anotarEmpuje(lista, 30, 1, 2000, Validacion)
	ReglasVelocidad.autorizar(lista, 20, 1, 2000, Validacion)
	prueba.igual(ReglasVelocidad.extraAutorizado(lista, 2000.5, Validacion), 50, "empuje y golpe de poder se suman")
end

-- ── Trampas: sí se castigan ─────────────────────────────────────────────────

local permitidaNormal = ReglasVelocidad.permitida(Manejo.VelocidadMaxima, Validacion)

do -- Pegado a una IA en turbo todo el tiempo (el empuje renovado en cada
	-- cuadro) no sirve para hacer trampa: a 150 studs/s igual se castiga.
	local m = nueva()
	correr(m, 3)
	local deMas = Galope.Perfecto.VelocidadExtra
	m.rapidez = 150
	m.sinControlHasta = math.huge
	for _ = 1, math.floor(3 / DT) do
		ReglasVelocidad.anotarEmpuje(m.autorizaciones, deMas + Validacion.ExtraChoque, Validacion.DuracionEmpuje, m.t, Validacion)
		paso(m, 0, 0)
	end
	prueba.comprobar(m.castigos > 0, "pegado a una IA, igual se castiga ir a 150")
end

do -- Trampa durante un empujón: teletransportarse 80 studs mientras una IA
	-- la toca. La autorización del empuje no alcanza para esconderlo: su
	-- velocidad no explica ese movimiento.
	local m = nueva()
	correr(m, 3)
	for i = 1, math.floor(3 / DT) do
		tocar(m, Manejo.VelocidadMaxima)
		if i == 60 then
			m.x += 80
		end
		paso(m, 0, 0)
	end
	prueba.comprobar(m.castigos > 0, "teletransporte de 80 studs durante un empujón")
end

do -- Trampa durante un empujón: teletransportarse a pasitos (velocidad
	-- reportada normal, pero la posición avanza de más) pegada a una IA.
	local m = nueva()
	correr(m, 3)
	for _ = 1, math.floor(4 / DT) do
		tocar(m, Manejo.VelocidadMaxima)
		m.z -= 30 * DT
		paso(m, 0, 0)
	end
	prueba.comprobar(m.castigos > 0, "pasitos de teletransporte pegada a una IA")
end

do -- Trampa después de un choque: un toque y después mantener 80 studs/s (un
	-- truco de velocidad) como si fuera el choque. Se castiga enseguida que
	-- vence lo que deja el choque.
	local m = nueva()
	correr(m, 3)
	tocar(m, Manejo.VelocidadMaxima)
	m.rapidez = 80
	m.sinControlHasta = math.huge
	local t0 = m.t
	while m.castigos == 0 and m.t - t0 < 10 do
		paso(m, 0, 0)
	end
	prueba.comprobar(m.castigos > 0 and m.t - t0 < 3, string.format("80 studs/s después de un toque: castigo a los %.1f s", m.t - t0))
end

do -- Cuánto puede ganar un tramposo con un choque: tras un toque, va a la
	-- mayor velocidad que no se castiga. Lo ganado frente a ir a la máxima
	-- normal queda acotado.
	local mejorGanancia = 0
	for velocidad = 50, 120, 2 do
		local m = nueva()
		correr(m, 3)
		tocar(m, Manejo.VelocidadMaxima)
		m.rapidez = velocidad
		m.sinControlHasta = math.huge
		local x0, t0 = m.z, m.t
		correr(m, 6)
		if m.castigos == 0 then
			local ganancia = math.abs(m.z - x0) - Manejo.VelocidadMaxima * (m.t - t0)
			mejorGanancia = math.max(mejorGanancia, ganancia)
		end
	end
	prueba.comprobar(mejorGanancia < 120, string.format("un choque deja ganar a lo sumo %.0f studs", mejorGanancia))
end

do -- Golpe de velocidad enorme sostenido: castigo enseguida (en TiempoExtremo).
	local m = nueva()
	correr(m, 3)
	m.costadoX = permitidaNormal * Validacion.FactorExtremo + 1
	m.sinControlHasta = math.huge
	correr(m, Validacion.TiempoExtremo + 2 * DT)
	prueba.igual(m.castigos, 1, "golpe de velocidad enorme")
end

do -- Sin trampa: un solo cuadro a 242 studs/s en un choque (visto en Studio)
	-- y la posición sigue normal. No se castiga.
	local estado = ReglasVelocidad.nuevoEstado()
	local t, z, castigos = 1000, 0, 0
	for i = 1, math.floor(4 / DT) do
		t += DT
		z -= Manejo.VelocidadMaxima * DT
		local reportada = if i == math.floor(2 / DT) then 242 else Manejo.VelocidadMaxima
		if ReglasVelocidad.revisar(estado, t, DT, 0, z, 0, -reportada, 0, permitidaNormal, Validacion) ~= nil then
			castigos += 1
		end
	end
	prueba.igual(castigos, 0, "un cuadro suelto muy rápido en un choque")
end

-- Conexión lenta: el servidor deja de recibir posiciones un rato (la mulita
-- "se congela" en el mismo lugar, aunque dice que va rápido) y después le
-- llegan todas juntas (salta adelante). Es mal internet, no trampa.
local function conCorte(segundosCorte: number, saltoExtra: number): number
	local estado = ReglasVelocidad.nuevoEstado()
	local t, z, real, castigos = 1000, 0, 0, 0
	local v = Manejo.VelocidadMaxima
	local function revisar(posicion: number)
		if ReglasVelocidad.revisar(estado, t, DT, 0, posicion, 0, -v, 0, permitidaNormal, Validacion) ~= nil then
			castigos += 1
		end
	end
	for _ = 1, math.floor(3 / DT) do
		t += DT
		real -= v * DT
		revisar(real)
	end
	-- Corte: la mulita sigue corriendo en el celular, pero al servidor le
	-- llega siempre la última posición.
	z = real
	for _ = 1, math.floor(segundosCorte / DT) do
		t += DT
		real -= v * DT
		revisar(z)
	end
	-- Vuelve la conexión: salta a donde está de verdad (más un poco, si
	-- "saltoExtra" no es 0: eso ya sería trampa).
	real -= saltoExtra
	for _ = 1, math.floor(3 / DT) do
		t += DT
		real -= v * DT
		revisar(real)
	end
	return castigos
end
prueba.igual(conCorte(0.5, 0), 0, "corte de 0,5 s de conexión")
prueba.igual(conCorte(1.5, 0), 0, "corte de 1,5 s de conexión")
prueba.igual(conCorte(3, 0), 0, "corte de 3 s de conexión")
prueba.igual(conCorte(8, 0), 0, "corte de 8 s de conexión")
-- Pero aprovechar el corte para saltar 400 studs más sigue siendo trampa.
prueba.comprobar(conCorte(1.5, 400) >= 1, "saltar lejos durante un corte")

do -- Quieta de verdad (velocidad 0, misma posición) no es un corte: si
	-- después se mueve sin velocidad, se la ve igual.
	local estado = ReglasVelocidad.nuevoEstado()
	local t, x, castigos = 1000, 0, 0
	for _ = 1, math.floor(3 / DT) do
		t += DT
		ReglasVelocidad.revisar(estado, t, DT, 0, 0, 0, 0, 0, permitidaNormal, Validacion)
	end
	for _ = 1, math.floor(3 / DT) do
		t += DT
		x += permitidaNormal * 1.5 * DT
		if ReglasVelocidad.revisar(estado, t, DT, x, 0, 0, 0, 0, permitidaNormal, Validacion) ~= nil then
			castigos += 1
		end
	end
	prueba.comprobar(castigos >= 1, "quieta y después teletransporte a pasitos")
end

do -- Un poco más rápido de lo permitido, sostenido.
	local m = nueva()
	correr(m, 3)
	-- Hacia adelante (-Z), en la misma dirección en que ya va: así se suma.
	m.costadoZ = -(permitidaNormal - Manejo.VelocidadMaxima + 5)
	m.sinControlHasta = math.huge
	correr(m, Validacion.TiempoTolerancia + 0.2)
	prueba.comprobar(m.castigos >= 1, "velocidad sostenida por encima del límite")
end

do -- Moverse cambiando la posición con la velocidad en 0.
	local m = nueva()
	correr(m, 3)
	for _ = 1, math.floor((Validacion.VentanaMedicion + 0.5) / DT) do
		m.t += DT
		m.x += permitidaNormal * 1.5 * DT
		local motivo = ReglasVelocidad.revisar(m.estado, m.t, DT, m.x, m.z, 0, 0, 0, permitidaNormal, Validacion)
		if motivo ~= nil then
			m.castigos += 1
		end
	end
	prueba.comprobar(m.castigos >= 1, "teletransporte a pasitos con velocidad 0")
end

do -- Seguir rápido cuando la autorización ya venció.
	local m = nueva()
	correr(m, 3)
	empujar(m, 80, 0, 0, 0.5)
	m.sinControlHasta = math.huge -- el tramposo mantiene la velocidad del empujón
	correr(m, 0.5 + Validacion.MargenTrasImpulso + Validacion.GraciaTrasAutorizacion + 80 / Validacion.FrenadoMinimo + 2)
	prueba.comprobar(m.castigos >= 1, "velocidad del empujón mantenida después de la autorización")
end

do -- Topes de una autorización.
	local lista: { ReglasVelocidad.Autorizacion } = {}
	ReglasVelocidad.autorizar(lista, 100000, 100000, 0, Validacion)
	prueba.igual(lista[1].extra, Validacion.ExtraMaximoAutorizado, "tope de velocidad extra")
	prueba.igual(lista[1].hasta, Validacion.DuracionMaximaAutorizacion, "tope de duración")
	ReglasVelocidad.autorizar(lista, -50, -3, 0, Validacion)
	prueba.igual(lista[2].extra, 0, "extra negativo")
	prueba.igual(ReglasVelocidad.extraAutorizado(lista, 0, Validacion), Validacion.ExtraMaximoAutorizado, "suma")
	local vence = Validacion.DuracionMaximaAutorizacion
		+ Validacion.GraciaTrasAutorizacion
		+ Validacion.ExtraMaximoAutorizado / Validacion.FrenadoMinimo
	prueba.igual(ReglasVelocidad.extraAutorizado(lista, vence, Validacion), 0, "vencida")
	prueba.igual(#lista, 0, "las vencidas se borran")
end

do -- Turbo: cuenta durante la gracia, después no.
	local base = Manejo.VelocidadMaxima
	prueba.igual(ReglasVelocidad.velocidadSinMargen(base, 10, 30, {}, 9, Validacion), base + 30, "turbo activo")
	prueba.igual(ReglasVelocidad.velocidadSinMargen(base, 10, 30, {}, 10 + Validacion.GraciaTrasTurbo - 0.01, Validacion), base + 30, "gracia")
	local finGracia = 10 + Validacion.GraciaTrasTurbo
	prueba.igual(ReglasVelocidad.velocidadSinMargen(base, 10, 30, {}, finGracia + 1, Validacion), base + 30 - Validacion.FrenadoMinimo, "baja de a poco")
	prueba.igual(ReglasVelocidad.velocidadSinMargen(base, 10, 30, {}, finGracia + 30 / Validacion.FrenadoMinimo, Validacion), base, "turbo vencido")
end

prueba.terminar()
