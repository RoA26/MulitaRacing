--!strict
-- EtiquetaInclinada
-- Un cartel de papel recortado: un recorte torcido (con borde blanco y
-- sombra negra) y un texto adentro. Es la pieza más usada: nombres en las
-- franjas de GO BEYOND, "¡ESO!", el letrero del final, las opciones del menú…
--
-- Uso:
--   local e = EtiquetaInclinada.crear("¡ESO!", { fondo = Rojo, alto = 60, giro = -5 }, padre)
--   e.soporte.Position = ...
--   e.texto.Text = "¡DALE!"

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local EstiloRecortes = require(script.Parent.EstiloRecortes)

local Colores = EstiloRecortes.Colores

local EtiquetaInclinada = {}

export type Opciones = {
	fondo: Color3?,
	letra: Color3?,
	-- Grados; si falta, uno al azar (con semilla sacada del texto).
	giro: number?,
	-- Tamaño: alto en puntos y ancho en puntos o, si falta, según el texto.
	alto: number?,
	ancho: number?,
	-- Tamaño relativo a su padre (Scale): reemplaza alto y ancho.
	escala: Vector2?,
	grito: boolean?,
	-- false = sin borde blanco (por ejemplo, sobre un fondo blanco).
	borde: boolean?,
}

export type Etiqueta = {
	soporte: Frame,
	cara: Frame,
	sombra: Frame,
	texto: TextLabel,
}

function EtiquetaInclinada.crear(texto: string, opciones: Opciones, padre: Instance?): Etiqueta
	local alto = opciones.alto or 48
	-- Ancho estimado: Oswald es angosta, ~0,55 del alto por letra, más un margen.
	local ancho = opciones.ancho or math.floor(alto * 0.55 * math.max(utf8.len(texto) or 1, 2) + alto * 0.6)
	local tamano = if opciones.escala ~= nil
		then UDim2.fromScale(opciones.escala.X, opciones.escala.Y)
		else UDim2.fromOffset(ancho, alto)
	local recorte = EstiloRecortes.recorte("Etiqueta", opciones.fondo or Colores.Negro, tamano, nil, opciones.borde)
	local azar = Random.new(EstiloRecortes.semillaDe(texto))
	recorte.soporte.Rotation = opciones.giro or EstiloRecortes.giro(azar)
	local t = EstiloRecortes.texto("Texto", texto, opciones.letra or Colores.Blanco, recorte.cara, opciones.grito)
	-- Un margen adentro para que la letra no toque el borde.
	t.Size = UDim2.fromScale(0.88, 0.8)
	t.Position = UDim2.fromScale(0.06, 0.1)
	recorte.soporte.Parent = padre
	return { soporte = recorte.soporte, cara = recorte.cara, sombra = recorte.sombra, texto = t }
end

-- Cambia los colores de una etiqueta ya hecha (acierto, fallo, elegida…).
function EtiquetaInclinada.pintar(etiqueta: Etiqueta, fondo: Color3, letra: Color3)
	etiqueta.cara.BackgroundColor3 = fondo
	etiqueta.texto.TextColor3 = letra
end

-- El grosor del borde: lo usa quien quiere que una etiqueta se note más.
EtiquetaInclinada.Borde = ConfiguracionRecortes.Borde

return EtiquetaInclinada
