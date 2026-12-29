--!strict
-- FilasOpciones
-- Las opciones que se pueden cambiar tocando una fila: qué hace cada una al
-- tocarla y qué texto muestra. Las usan el panel de Opciones (arriba a la
-- derecha) y la pantalla "Opciones" del menú (MenuPrincipal). ¿Por qué un
-- módulo aparte? Para que las dos muestren siempre lo mismo: si se agrega o
-- cambia una opción, se toca solo aquí.
-- (El contador de cuadros y "Práctica: repetir" quedan solo en el panel de
-- Opciones: dependen de cosas de ese panel.)

local CalidadGrafica = require(script.Parent.CalidadGrafica)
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
end

return FilasOpciones
