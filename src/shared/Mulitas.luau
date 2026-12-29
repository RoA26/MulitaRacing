--!strict
-- Mulitas
-- Funciones chicas para encontrar la mulita de un jugador.
-- ¿Por qué un módulo? Porque varios scripts (servidor y clientes) necesitan
-- encontrar mulitas. Si cada uno armara el nombre a su manera y un día lo
-- cambiáramos en uno solo, los demás dejarían de encontrarla. Aquí la regla del
-- nombre vive en un único lugar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reloj = require(ReplicatedStorage.Compartido.Reloj)

local Mulitas = {}

-- Nombre de la carpeta del mundo donde viven todas las mulitas.
-- Tenerlas juntas facilita, por ejemplo, que el rayo que busca el suelo las ignore.
Mulitas.NombreCarpeta = "Mulitas"

-- Nombre de la mulita de un jugador.
-- Usamos su UserId (un número único que nunca cambia) y no su nombre visible,
-- porque dos jugadores podrían mostrar nombres parecidos.
function Mulitas.nombreDe(jugador: Player): string
	return Mulitas.nombreDeId(tostring(jugador.UserId))
end

-- Nombre de la mulita de un piloto (jugador o IA) a partir de su id: el UserId
-- de un jugador o "IA_1", "IA_2"… para las mulitas de IA.
function Mulitas.nombreDeId(id: string): string
	return "Mulita_" .. id
end

-- Lee el turbo que el servidor (ControlGalope) escribió en la mulita:
-- devuelve hasta qué hora dura y cuánta velocidad extra da (0 y 0 si no hay).
-- typeof comprueba que cada atributo exista y sea un número antes de usarlo.
function Mulitas.leerTurbo(mulita: BasePart): (number, number)
	local hasta = mulita:GetAttribute("TurboHasta")
	local extra = mulita:GetAttribute("TurboVelocidadExtra")
	return if typeof(hasta) == "number" then hasta else 0, if typeof(extra) == "number" then extra else 0
end

-- ¿Tiene turbo ahora? Devuelve sí o no y la velocidad extra.
function Mulitas.turboActivo(mulita: BasePart): (boolean, number)
	local hasta, extra = Mulitas.leerTurbo(mulita)
	return Reloj.ahora() < hasta, extra
end

-- ¿Sigue activo un efecto que dura "hasta" la hora guardada en un atributo?
-- (Lo escribe el servidor; por ejemplo SuenoHasta o ProtegidaHasta.)
function Mulitas.efectoActivo(mulita: BasePart, atributo: string): boolean
	local hasta = mulita:GetAttribute(atributo)
	return typeof(hasta) == "number" and Reloj.ahora() < hasta
end

-- ¿La protege la gorra del difunto Pupi? Entonces ningún poder de otro la toca.
-- También la protege el comienzo de un duelo de flechas, mientras las franjas
-- grandes tapan la pantalla (atributo TapadoHasta, lo pone ControlDuelo): no
-- ves la pista, así que no te pueden pegar. Al destaparse, sí (antes estaba
-- protegida todo el duelo; ver decisiones, tanda 26).
function Mulitas.protegida(mulita: BasePart): boolean
	return Mulitas.efectoActivo(mulita, "ProtegidaHasta") or Mulitas.efectoActivo(mulita, "TapadoHasta")
end

return Mulitas
