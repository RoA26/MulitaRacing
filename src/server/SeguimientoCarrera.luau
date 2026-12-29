--!strict
-- SeguimientoCarrera
-- Sigue a cada corredor durante la carrera: qué checkpoints cruzó, en qué vuelta
-- va y cuándo terminó.
-- Regla anti-atajos: solo se revisa el SIGUIENTE checkpoint de cada corredor.
-- Si alguien corta camino y se saltea uno, los que vienen después no le cuentan
-- hasta que vuelva a buscar el que le falta. Así una vuelta solo vale si pasó
-- por todos, en orden.
--
-- Cómo se cuenta: "cruces" es cuántos checkpoints cruzó en orden desde la
-- largada. Con 8 checkpoints, 8 cruces = 1 vuelta, 16 = 2 vueltas, etc.
-- El checkpoint 1 es la línea de meta; al largar se está DETRÁS de ella, así que
-- el primero que hay que cruzar es el 2 (cruzar la línea al salir no cuenta).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionCarrera = require(ReplicatedStorage.Compartido.ConfiguracionCarrera)
local ConfiguracionEventos = require(ReplicatedStorage.Compartido.ConfiguracionEventos)
local ConfiguracionPista = require(ReplicatedStorage.Compartido.ConfiguracionPista)
local Autorizaciones = require(script.Parent.Autorizaciones)
local ConstruirPeralte = require(script.Parent.ConstruirPeralte)
local ConstruirPista = require(script.Parent.ConstruirPista)
local ReglasCarrera = require(script.Parent.ReglasCarrera)
local Pilotos = require(script.Parent.Pilotos)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local SeguimientoCarrera = {}

export type Corredor = {
	piloto: Piloto,
	-- Su lugar en la parrilla (1 a 8).
	lugarSalida: number,
	-- Checkpoints cruzados en orden desde la largada.
	cruces: number,
	-- Última posición NUEVA que llegó de la mulita (nil = recién teletransportado)
	-- y la hora en que llegó.
	posicionAnterior: Vector3?,
	tiempoAnterior: number,
	-- La pieza de la mulita en la revisión anterior. Si cambia, la mulita se
	-- recreó en otro lugar y hay que olvidar la posición anterior.
	mulitaAnterior: BasePart?,
	terminado: boolean,
	-- Segundos que tardó en terminar (nil si todavía no terminó).
	tiempoFinal: number?,
	-- Dónde reaparece si se cae o se atasca: su lugar de parrilla al principio,
	-- y después un poco más adelante de su último checkpoint.
	ultimoPunto: CFrame,
	-- Segundos seguidos que lleva casi quieto (para detectar si está atascado).
	tiempoQuieto: number,
}

-- Estado de la carrera actual. Solo hay una carrera a la vez.
local datos: ConstruirPista.DatosPista? = nil
local corredores: { Corredor } = {}
local inicioCarrera = 0

-- ── Cuentas ─────────────────────────────────────────────────────────────────

-- Las cuentas (vueltas, siguiente checkpoint, orden) viven en ReglasCarrera,
-- que se prueba fuera de Studio. Aquí solo les pasamos los datos.
-- Vueltas de la pista actual (el Óvalo tiene más: ConfiguracionCarrera).
local function vueltas(): number
	local d = datos
	return ConfiguracionCarrera.vueltasDe(if d ~= nil then d.nombre else nil)
end

local function cantidadCheckpoints(): number
	local d = datos
	return if d ~= nil then #d.checkpoints else 1
end

-- Vuelta en la que va (1, 2, 3), sin pasarse del total.
function SeguimientoCarrera.vueltaActual(corredor: Corredor): number
	return ReglasCarrera.vueltaActual(corredor.cruces, cantidadCheckpoints(), vueltas())
end

-- ¿Está en el tramo final (la última vuelta)? Para el aviso grande y la
-- música más rápida.
function SeguimientoCarrera.tramoFinal(corredor: Corredor): boolean
	return ReglasCarrera.tramoFinal(
		corredor.cruces,
		cantidadCheckpoints(),
		vueltas(),
		ConfiguracionEventos.TramoFinal.FraccionUnaVuelta
	)
end

local function siguienteCheckpoint(corredor: Corredor): number
	return ReglasCarrera.siguienteCheckpoint(corredor.cruces, cantidadCheckpoints())
end

-- ¿Cruzó el checkpoint al moverse de "desde" a "hasta"?
-- Pasamos las dos posiciones al "punto de vista" del checkpoint
-- (PointToObjectSpace). Ahí, adelante es -Z: cruzar es pasar de Z positivo
-- (detrás) a Z negativo o cero (delante), y hacerlo por dentro del marco.
local function cruzo(checkpoint: CFrame, desde: Vector3, hasta: Vector3): boolean
	local a = checkpoint:PointToObjectSpace(desde)
	local b = checkpoint:PointToObjectSpace(hasta)
	if not (a.Z > 0 and b.Z <= 0) then
		return false
	end
	-- Punto exacto donde cruzó el plano del checkpoint.
	local fraccion = a.Z / (a.Z - b.Z)
	local cruce = a:Lerp(b, fraccion)
	local medioAncho = ConfiguracionPista.Ancho / 2 + ConfiguracionPista.MargenCheckpoint
	local dentroDelAncho = math.abs(cruce.X) <= medioAncho
	local dentroDelAlto = cruce.Y >= -ConfiguracionPista.MargenCheckpoint and cruce.Y <= ConfiguracionPista.AlturaCheckpoint
	return dentroDelAncho and dentroDelAlto
end

-- Punto de reaparición junto a un checkpoint: un poco más adelante, corrido
-- hacia un costado según el lugar de salida. Así dos corredores que caen a la
-- vez no aparecen uno dentro del otro.
local function puntoJuntoACheckpoint(checkpoint: CFrame, lugarSalida: number): CFrame
	local Reaparicion = ConfiguracionPista.Reaparicion
	local centro = (ConfiguracionPista.Parrilla.Lugares + 1) / 2
	local lateral = (lugarSalida - centro) * Reaparicion.SeparacionLateral
	-- En el espacio del checkpoint, -Z es "adelante".
	local punto = checkpoint * CFrame.new(lateral, Reaparicion.AlturaAparicion, -Reaparicion.AdelantoCheckpoint)
	-- En un peralte, correrse de costado cambia la altura del camino: la
	-- volvemos a calcular en el lugar exacto (si no, del lado alto quedaría
	-- enterrada en la curva).
	local d = datos
	if d ~= nil and d.tema.Peralte ~= nil then
		local altura = d.tema.Origen.Y + ConstruirPeralte.alturaEn(d.tema, punto.Position) + Reaparicion.AlturaAparicion
		punto = punto.Rotation + Vector3.new(punto.X, altura, punto.Z)
	end
	return punto
end

-- ── Ciclo de la carrera ─────────────────────────────────────────────────────

-- Prepara una carrera nueva con estos participantes.
-- "participantes" dice el lugar de parrilla de cada piloto ({[Piloto]: número}).
-- Es un mapa y no una lista porque si alguien se fue durante la cuenta regresiva
-- hay un hueco, y cada uno debe conservar SU lugar (de ahí sale dónde reaparece).
function SeguimientoCarrera.empezar(
	datosPista: ConstruirPista.DatosPista,
	participantes: { [Piloto]: number? },
	inicio: number
)
	datos = datosPista
	inicioCarrera = inicio
	corredores = {}
	for piloto, lugar in participantes do
		if lugar == nil then
			continue
		end
		table.insert(corredores, {
			piloto = piloto,
			lugarSalida = lugar,
			cruces = 0,
			posicionAnterior = nil,
			tiempoAnterior = inicio,
			mulitaAnterior = nil,
			terminado = false,
			tiempoFinal = nil,
			ultimoPunto = datosPista.parrilla[lugar],
			tiempoQuieto = 0,
		})
	end
end

-- Revisa si un corredor está atascado y, si es así, lo hace reaparecer.
local function revisarAtascado(corredor: Corredor, mulita: BasePart, dt: number)
	local velocidad = mulita.AssemblyLinearVelocity
	local horizontal = Vector3.new(velocidad.X, 0, velocidad.Z).Magnitude
	if horizontal < ConfiguracionCarrera.UmbralAtascado then
		corredor.tiempoQuieto += dt
	else
		corredor.tiempoQuieto = 0
	end
	if corredor.tiempoQuieto > ConfiguracionCarrera.TiempoAtascado then
		corredor.tiempoQuieto = 0
		ServicioMulitas.reaparecer(corredor.piloto)
	end
end

-- Revisa a todos los corredores. Se llama en cada cuadro durante la carrera.
-- "ahora" es la hora del reloj compartido (GetServerTimeNow) y "dt" los
-- segundos desde la revisión anterior.
function SeguimientoCarrera.actualizar(ahora: number, dt: number)
	local d = datos
	if d == nil then
		return
	end

	for _, corredor in corredores do
		if corredor.terminado then
			continue
		end

		local mulita = ServicioMulitas.obtener(corredor.piloto)
		if mulita == nil or mulita.Anchored then
			-- Sin mulita o anclada (reapareciendo): olvidamos la posición anterior
			-- para que el salto del teletransporte no cuente como cruce.
			corredor.posicionAnterior = nil
			corredor.tiempoQuieto = 0
			continue
		end

		revisarAtascado(corredor, mulita, dt)

		-- Mulita nueva (se recreó en otro lugar): el salto desde la vieja no es un
		-- movimiento real.
		if mulita ~= corredor.mulitaAnterior then
			corredor.mulitaAnterior = mulita
			corredor.posicionAnterior = nil
		end

		local posicion = mulita.Position
		local anterior = corredor.posicionAnterior
		if anterior == nil then
			corredor.posicionAnterior = posicion
			corredor.tiempoAnterior = ahora
			continue
		end
		-- Sin posición nueva (con lag pueden pasar varios cuadros así): esperamos.
		-- No actualizamos la hora, para que el próximo salto se compare con todo
		-- el tiempo que pasó.
		if posicion == anterior then
			continue
		end
		local transcurrido = ahora - corredor.tiempoAnterior
		corredor.posicionAnterior = posicion
		corredor.tiempoAnterior = ahora
		-- La mayor velocidad legítima de ESTA mulita ahora: incluye su turbo (o
		-- súper turbo) y los empujones de poderes que autorizó el servidor.
		local velocidadTope = Autorizaciones.velocidadSinMargen(corredor.piloto, mulita)
		local avancePermitido = ReglasCarrera.avancePermitido(transcurrido, velocidadTope, ConfiguracionCarrera)
		if (posicion - anterior).Magnitude > avancePermitido then
			-- Demasiado lejos para tan poco tiempo: teletransporte o trampa.
			continue
		end

		local indice = siguienteCheckpoint(corredor)
		if cruzo(d.checkpoints[indice], anterior, posicion) then
			corredor.cruces += 1
			corredor.ultimoPunto = puntoJuntoACheckpoint(d.checkpoints[indice], corredor.lugarSalida)
			if ReglasCarrera.termino(corredor.cruces, cantidadCheckpoints(), vueltas()) then
				corredor.terminado = true
				corredor.tiempoFinal = ahora - inicioCarrera
			end
		end
	end
end

-- Devuelve los corredores ordenados del 1º al último (reglas en
-- ReglasCarrera.vaAntes).
function SeguimientoCarrera.ordenados(): { Corredor }
	local d = datos
	if d == nil then
		return {}
	end
	local total = #d.checkpoints
	return ReglasCarrera.ordenar(corredores, function(corredor: Corredor): ReglasCarrera.Avance
		local progreso = -math.huge -- sin mulita (reapareciendo): último entre los de su avance
		local mulita = ServicioMulitas.obtener(corredor.piloto)
		if mulita ~= nil then
			local desde = d.checkpoints[ReglasCarrera.checkpointAnterior(corredor.cruces, total)].Position
			local hacia = d.checkpoints[ReglasCarrera.siguienteCheckpoint(corredor.cruces, total)].Position
			local p = mulita.Position
			progreso = ReglasCarrera.progresoEnTramo(p.X, p.Z, desde.X, desde.Z, hacia.X, hacia.Z)
		end
		return {
			terminado = corredor.terminado,
			tiempoFinal = corredor.tiempoFinal,
			cruces = corredor.cruces,
			progreso = progreso,
		}
	end)
end

-- Saca a un corredor (por ejemplo, si se fue del juego).
function SeguimientoCarrera.quitar(piloto: Piloto)
	for indice, corredor in corredores do
		if corredor.piloto == piloto then
			table.remove(corredores, indice)
			return
		end
	end
end

function SeguimientoCarrera.obtener(piloto: Piloto): Corredor?
	for _, corredor in corredores do
		if corredor.piloto == piloto then
			return corredor
		end
	end
	return nil
end

-- Qué parte de la carrera lleva hecha (0 = largada, 1 = meta), contando
-- checkpoints. Lo usa el evento de duelo para caer en la mitad de la carrera.
function SeguimientoCarrera.fraccion(corredor: Corredor): number
	local total = cantidadCheckpoints() * vueltas()
	return math.clamp(corredor.cruces / math.max(total, 1), 0, 1)
end

-- La pista de la carrera en curso (nil entre carreras). La usa el pique para
-- buscar un tramo despejado.
function SeguimientoCarrera.pista(): ConstruirPista.DatosPista?
	return datos
end

-- Cuántas vueltas tiene la carrera en curso.
function SeguimientoCarrera.vueltasTotales(): number
	return vueltas()
end

function SeguimientoCarrera.lista(): { Corredor }
	return corredores
end

-- Borra la carrera terminada.
function SeguimientoCarrera.terminar()
	datos = nil
	corredores = {}
end

return SeguimientoCarrera
