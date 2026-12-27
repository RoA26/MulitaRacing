--!strict
-- ValidarVelocidad
-- Revisa en cada cuadro que ninguna mulita de jugador vaya más rápido de lo
-- permitido. Hace falta porque cada jugador calcula la física de su propia mulita
-- (para que responda sin retraso): un tramposo podría cambiar ese cálculo y volar.
-- Las cuentas están en ReglasVelocidad (con pruebas); aquí se juntan los datos
-- de Roblox y se aplica el castigo.
--
-- Lo permitido incluye todo movimiento legítimo que decide el servidor: turbo y
-- súper turbo (atributos de la mulita) y empujones o lanzamientos de poderes
-- (Autorizaciones), y que una IA la empuje. Las reapariciones anclan la mulita y la medición empieza de
-- cero; las IA no se revisan (su física la calcula el servidor).
--
-- Castigo: la mulita vuelve a donde estaba al principio de la ventana (antes de
-- la trampa). Frenarla no alcanzaba: la distancia ganada quedaba ganada.
-- Con CastigoActivado = false solo se avisa en el Output.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ConfiguracionMulita = require(ReplicatedStorage.Compartido.ConfiguracionMulita)
local Reloj = require(ReplicatedStorage.Compartido.Reloj)
local Autorizaciones = require(script.Parent.Autorizaciones)
local Pilotos = require(script.Parent.Pilotos)
local ReglasVelocidad = require(script.Parent.ReglasVelocidad)
local ServicioMulitas = require(script.Parent.ServicioMulitas)

type Piloto = Pilotos.Piloto

local Validacion = ConfiguracionMulita.ValidacionVelocidad

local ValidarVelocidad = {}

-- Lo que recordamos de cada jugador (las IA no se revisan).
type Estado = {
	-- La pieza que estamos midiendo. Si cambia (la mulita se recreó), empezamos
	-- de cero: el salto de la vieja a la nueva no es un movimiento real.
	mulita: BasePart,
	-- Quién calculaba su física en el cuadro anterior (el jugador, o nil = el
	-- servidor, durante el golpe de un poder).
	dueno: Player?,
	-- Las muestras guardan el CFrame, para poder devolver la mulita ahí.
	reglas: ReglasVelocidad.Estado<CFrame>,
}

local estados: { [Piloto]: Estado? } = {}

-- ¿La está tocando una IA? Una IA pegada la puede arrastrar a su velocidad o
-- lanzarla al chocar (ver ReglasVelocidad.anotarEmpuje), y eso no es trampa. Solo cuentan las IA: su velocidad la calcula el servidor, así que es
-- confiable. La de otro jugador no: dos tramposos podrían "empujarse".
local function revisarEmpujes(piloto: Piloto, mulita: BasePart)
	for _, otro in Pilotos.lista() do
		if not Pilotos.esIA(otro) then
			continue
		end
		local otra = ServicioMulitas.obtener(otro)
		if otra == nil or (otra.Position - mulita.Position).Magnitude > Validacion.DistanciaEmpuje then
			continue
		end
		-- Lo que la IA va de más (la arrastra a su velocidad), más un extra fijo
		-- por el choque mismo, que puede lanzarla aunque la IA vaya despacio.
		local v = otra.AssemblyLinearVelocity
		local deMas = math.max(Vector3.new(v.X, 0, v.Z).Magnitude - ConfiguracionMulita.Manejo.VelocidadMaxima, 0)
		Autorizaciones.autorizarEmpuje(piloto, deMas + Validacion.ExtraChoque, Validacion.DuracionEmpuje)
	end
end

-- Devuelve la mulita a la posición más vieja que recordamos.
local function castigar(piloto: Piloto, estado: Estado, motivo: string, ahora: number)
	local primera = estado.reglas.muestras[1]
	-- Olvidamos las muestras: se empieza a medir de nuevo (si no, con el castigo
	-- apagado avisaría en cada cuadro).
	estados[piloto] = nil
	if not Validacion.CastigoActivado then
		-- warn escribe un aviso en el Output de Studio.
		warn(string.format("%s: %s. (Castigo apagado: no se hace nada.)", piloto.nombre, motivo))
		return
	end
	warn(string.format("%s: %s. Vuelve %.1f s atrás.", piloto.nombre, motivo, ahora - primera.tiempo))
	-- colocar la deja anclada un momento y con velocidad 0.
	ServicioMulitas.colocar(piloto, primera.dato)
end

local function revisar(piloto: Piloto, dt: number)
	local mulita = ServicioMulitas.obtener(piloto)
	-- Anclada = quieta a propósito (cuenta regresiva o teletransporte).
	if mulita == nil or mulita.Anchored then
		estados[piloto] = nil
		return
	end

	-- Seguimos con lo que había, salvo que sea la primera vez o una mulita nueva.
	-- También se empieza de cero cuando cambia quién calcula su física: al
	-- golpearla un poder, el servidor la toma un momento (ver
	-- ServicioMulitas.aplicarImpulso), y en ese cambio llegan posiciones
	-- viejas del jugador junto con la velocidad nueva del servidor (visto en
	-- Studio: hasta 25 studs de diferencia, un castigo sin trampa). No abre
	-- un hueco: mientras el dueño es el servidor, el jugador no la puede mover.
	local dueno = mulita:GetNetworkOwner()
	local anterior = estados[piloto]
	local estado: Estado = if anterior ~= nil and anterior.mulita == mulita and anterior.dueno == dueno
		then anterior
		else { mulita = mulita, dueno = dueno, reglas = ReglasVelocidad.nuevoEstado() }
	estados[piloto] = estado

	local ahora = Reloj.ahora()
	revisarEmpujes(piloto, mulita)
	local permitida = ReglasVelocidad.permitida(Autorizaciones.velocidadSinMargen(piloto, mulita), Validacion)
	local posicion = mulita.Position
	local velocidad = mulita.AssemblyLinearVelocity
	local motivo = ReglasVelocidad.revisar(
		estado.reglas,
		ahora,
		dt,
		posicion.X,
		posicion.Z,
		velocidad.X,
		velocidad.Z,
		mulita.CFrame,
		permitida,
		Validacion
	)
	if motivo ~= nil then
		castigar(piloto, estado, motivo, ahora)
	end
end

local function alPasarCuadro(dt: number)
	-- Solo los jugadores: la física de una IA la calcula el propio servidor,
	-- así que no puede hacer trampa.
	for _, piloto in Pilotos.lista() do
		if piloto.jugador ~= nil then
			revisar(piloto, dt)
		end
	end
end

-- Arranca la validación. Se llama una sola vez, desde Principal.
function ValidarVelocidad.iniciar()
	RunService.Heartbeat:Connect(alPasarCuadro)
	Pilotos.alQuitar(function(piloto: Piloto)
		estados[piloto] = nil
	end)
end

return ValidarVelocidad
