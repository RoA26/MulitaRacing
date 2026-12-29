--!strict
-- FilasOpciones
-- Las opciones que se pueden cambiar tocando una fila: qué hace cada una al
-- tocarla y qué texto muestra. Las muestra la pantalla OPCIONES del menú
-- (MenuPrincipal). Antes también había un panel "Opciones" arriba a la
-- derecha; desde la tanda 28 todo está en el menú (en carrera se cambian la
-- vista con T o el botón VISTA).
-- Incluye "Cuadros por segundo" (si se ve el contador, ContadorFps) y
-- "Práctica: repetir" (la pide a PracticaCliente con PedidoPractica).

local Players = game:GetService("Players")

local CalidadGrafica = require(script.Parent.CalidadGrafica)
local PedidoPractica = require(script.Parent.PedidoPractica)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local PreferenciasManejo = require(script.Parent.PreferenciasManejo)
local PreferenciasSonido = require(script.Parent.PreferenciasSonido)
local PreferenciasVelocimetro = require(script.Parent.PreferenciasVelocimetro)
local PreferenciasVista = require(script.Parent.PreferenciasVista)

export type Fila = {
	nombre: string,
	alTocar: () -> (),
	texto: () -> string,
}

local function porcentaje(valor: number): string
	return if valor <= 0 then "apagado" else tostring(math.round(valor * 100)) .. " %"
end

local FilasOpciones = {}

-- El contador de cuadros: apagado al empezar (sirve para ver si el juego va
-- fluido en un celular). Quien lo muestra (ContadorFps) escucha los cambios.
local contadorVisible = false
local oyentesContador: { () -> () } = {}
function FilasOpciones.contadorVisible(): boolean
	return contadorVisible
end
local function avisarContador()
	for _, oyente in oyentesContador do
		task.spawn(oyente)
	end
end

FilasOpciones.lista = {
	{
		nombre = "Efectos",
		alTocar = PreferenciasEfectos.alternar,
		texto = function(): string
			return if PreferenciasEfectos.reducidos() then "Efectos: reducidos" else "Efectos: completos"
		end,
	},
	{
		nombre = "Sonido",
		alTocar = PreferenciasSonido.siguienteEfectos,
		texto = function(): string
			return "Sonido: " .. porcentaje(PreferenciasSonido.efectos())
		end,
	},
	{
		nombre = "Musica",
		alTocar = PreferenciasSonido.siguienteMusica,
		texto = function(): string
			local musica = PreferenciasSonido.musica()
			return "Música: " .. (if musica <= 0 then "apagada" else porcentaje(musica))
		end,
	},
	{
		nombre = "Chistosos",
		alTocar = PreferenciasSonido.siguienteChistosos,
		texto = function(): string
			local chistosos = PreferenciasSonido.chistosos()
			return "Sonidos chistosos: " .. (if chistosos <= 0 then "apagados" else porcentaje(chistosos))
		end,
	},
	{
		nombre = "Calidad",
		alTocar = CalidadGrafica.siguiente,
		texto = function(): string
			local elegida = CalidadGrafica.elegida()
			-- En automática muestra también en qué nivel va ahora (corto,
			-- para que entre en la fila).
			return if elegida == "Automatica" then "Calidad: Auto · " .. CalidadGrafica.nombre() else "Calidad: " .. elegida
		end,
	},
	{
		nombre = "Vista",
		alTocar = PreferenciasVista.alternarVista,
		texto = function(): string
			return if PreferenciasVista.primeraPersona() then "Vista: 1ª persona" else "Vista: 3ª persona"
		end,
	},
	{
		nombre = "MovimientoCamara",
		alTocar = PreferenciasVista.siguienteMovimiento,
		texto = function(): string
			-- Con efectos reducidos la cámara queda casi quieta igual: se avisa.
			return if PreferenciasEfectos.reducidos()
				then "Cámara: quieta (efectos)"
				else "Cámara: " .. string.lower(PreferenciasVista.movimiento())
		end,
	},
	{
		nombre = "Manejo",
		alTocar = PreferenciasManejo.alternar,
		texto = function(): string
			return "Manejo: " .. PreferenciasManejo.opcion()
		end,
	},
	{
		nombre = "Velocimetro",
		alTocar = PreferenciasVelocimetro.alternar,
		texto = function(): string
			return "Velocímetro: " .. PreferenciasVelocimetro.opcion()
		end,
	},
	{
		nombre = "ContadorFps",
		alTocar = function()
			contadorVisible = not contadorVisible
			avisarContador()
		end,
		texto = function(): string
			return if contadorVisible then "Cuadros por segundo: visible" else "Cuadros por segundo: oculto"
		end,
	},
	{
		nombre = "Practica",
		-- La práctica no se puede mientras corres (en carrera no se ve el
		-- menú, pero por las dudas).
		alTocar = function()
			if Players.LocalPlayer:GetAttribute("Corriendo") ~= true then
				PedidoPractica.pedir()
			end
		end,
		texto = function(): string
			return "Práctica: repetir"
		end,
	},
} :: { Fila }

-- Llama a "funcion" cada vez que cambia cualquiera de estas opciones.
function FilasOpciones.alCambiar(funcion: () -> ())
	PreferenciasEfectos.alCambiar(function()
		funcion()
	end)
	PreferenciasSonido.alCambiar(funcion)
	CalidadGrafica.alCambiar(funcion)
	PreferenciasVista.alCambiar(funcion)
	PreferenciasManejo.alCambiar(funcion)
	PreferenciasVelocimetro.alCambiar(funcion)
	table.insert(oyentesContador, funcion)
end

return FilasOpciones
