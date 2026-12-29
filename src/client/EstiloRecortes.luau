--!strict
-- EstiloRecortes
-- La base del estilo "papel recortado": letras, colores y las piezas chicas
-- que usan todas las demás (TituloRecortado, EtiquetaInclinada,
-- InsigniaFlecha, TransicionMancha y las pantallas armadas con ellas).
-- Los números están en ConfiguracionRecortes.
--
-- Un "recorte" es un marco con su sombra: un marco vacío (el soporte) que
-- lleva adentro la sombra negra corrida hacia abajo a la derecha y, encima,
-- la cara con su color y su borde blanco. ¿Por qué no poner la sombra como
-- hija de la cara? Porque en Roblox un hijo siempre se dibuja ENCIMA de su
-- padre: la sombra taparía la cara. Como hermanas, se ordenan con ZIndex.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)

local C = ConfiguracionRecortes

local EstiloRecortes = {}

EstiloRecortes.Colores = table.freeze({
	Negro = C.Negro,
	Blanco = C.Blanco,
	Rojo = C.Rojo,
	RojoOscuro = C.RojoOscuro,
	Amarillo = C.Amarillo,
	Gris = C.Gris,
})

-- Las dos letras. Font.new arma la letra con su peso (Bold = negrita).
local BASE = Font.new(C.FuenteBase, Enum.FontWeight.Bold)
local GRITO = Font.new(C.FuenteGrito, Enum.FontWeight.Regular)

function EstiloRecortes.fuente(grito: boolean?): Font
	return if grito then GRITO else BASE
end

-- ¿Efectos reducidos? (sin sacudidas, sin rebotes, sin partículas).
function EstiloRecortes.reducidos(): boolean
	return PreferenciasEfectos.reducidos()
end

-- Un giro al azar entre GiroMinimo y GiroMaximo, a un lado o al otro.
-- "azar" es un Random con semilla: así la misma pantalla sale igual siempre.
function EstiloRecortes.giro(azar: Random): number
	local grados = C.GiroMinimo + azar:NextNumber() * (C.GiroMaximo - C.GiroMinimo)
	return if azar:NextNumber() < 0.5 then -grados else grados
end

-- Un número fijo sacado de un texto (para la semilla de un título): suma
-- los códigos de sus letras, cada uno pesado por su lugar.
function EstiloRecortes.semillaDe(texto: string): number
	local suma = 0
	for i, codigo in utf8.codes(texto) do
		suma = (suma * 31 + codigo + i) % 2147483647
	end
	return suma
end

-- Borde de un marco o de una letra. LineJoinMode.Miter deja las esquinas en
-- punta, como un recorte de tijera (Round las redondearía).
function EstiloRecortes.borde(objeto: GuiObject, color: Color3, grosor: number, deLetra: boolean?): UIStroke
	local trazo = Instance.new("UIStroke")
	trazo.Color = color
	trazo.Thickness = grosor
	trazo.LineJoinMode = Enum.LineJoinMode.Miter
	-- Contextual: en un texto, el borde rodea las letras; Border: el marco.
	trazo.ApplyStrokeMode = if deLetra then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	trazo.Parent = objeto
	return trazo
end

export type Recorte = {
	soporte: Frame,
	sombra: Frame,
	cara: Frame,
}

-- Un recorte: soporte (vacío) con sombra y cara. "tamano" y "posicion" son
-- del soporte; la cara lo llena y la sombra va corrida C.Sombra puntos.
function EstiloRecortes.recorte(nombre: string, color: Color3, tamano: UDim2, padre: Instance?, conBorde: boolean?): Recorte
	local soporte = Instance.new("Frame")
	soporte.Name = nombre
	soporte.Size = tamano
	soporte.BackgroundTransparency = 1
	soporte.BorderSizePixel = 0
	local sombra = Instance.new("Frame")
	sombra.Name = "Sombra"
	sombra.Size = UDim2.fromScale(1, 1)
	sombra.Position = UDim2.fromOffset(C.Sombra, C.Sombra)
	sombra.BackgroundColor3 = C.Negro
	sombra.BorderSizePixel = 0
	sombra.ZIndex = 1
	sombra.Parent = soporte
	local cara = Instance.new("Frame")
	cara.Name = "Cara"
	cara.Size = UDim2.fromScale(1, 1)
	cara.BackgroundColor3 = color
	cara.BorderSizePixel = 0
	cara.ZIndex = 2
	cara.Parent = soporte
	if conBorde ~= false then
		EstiloRecortes.borde(cara, C.Blanco, C.Borde)
	end
	soporte.Parent = padre
	return { soporte = soporte, sombra = sombra, cara = cara }
end

-- Un texto en el estilo: Oswald negrita, se achica solo hasta entrar.
function EstiloRecortes.texto(nombre: string, texto: string, color: Color3, padre: Instance?, grito: boolean?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = nombre
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = EstiloRecortes.fuente(grito)
	t.Text = texto
	t.TextColor3 = color
	t.TextScaled = true
	t.ZIndex = 3
	t.Parent = padre
	return t
end

-- Una entrada que se pasa un poco y vuelve (Back, Out). Con efectos
-- reducidos, sin rebote: el valor final se pone de una.
function EstiloRecortes.animar(objeto: Instance, duracion: number, propiedades: { [string]: any }): Tween?
	if EstiloRecortes.reducidos() then
		for nombre, valor in propiedades do
			(objeto :: any)[nombre] = valor
		end
		return nil
	end
	local tween = TweenService:Create(objeto, TweenInfo.new(duracion, Enum.EasingStyle.Back, Enum.EasingDirection.Out), propiedades)
	tween:Play()
	return tween
end

-- Una salida rápida y sin rebote (Quad, In): lo que se va no llama la
-- atención. Con efectos reducidos, también de una.
function EstiloRecortes.salir(objeto: Instance, duracion: number, propiedades: { [string]: any }): Tween?
	if EstiloRecortes.reducidos() then
		for nombre, valor in propiedades do
			(objeto :: any)[nombre] = valor
		end
		return nil
	end
	local tween = TweenService:Create(objeto, TweenInfo.new(duracion, Enum.EasingStyle.Quad, Enum.EasingDirection.In), propiedades)
	tween:Play()
	return tween
end

-- Sacudida corta de un marco de la interfaz (nunca de la cámara) cuando cae
-- algo grande. Mueve su posición unos puntos, cada vez menos, y la devuelve
-- a donde estaba. Con efectos reducidos no hace nada.
local sacudiendo: { [GuiObject]: boolean } = {}
function EstiloRecortes.sacudir(marco: GuiObject, fuerza: number?)
	if EstiloRecortes.reducidos() or sacudiendo[marco] then
		return
	end
	sacudiendo[marco] = true
	local original = marco.Position
	local f = fuerza or C.SacudidaFuerza
	task.spawn(function()
		local pasos = 6
		for i = 1, pasos do
			local queda = 1 - (i - 1) / pasos
			local signo = if i % 2 == 0 then -1 else 1
			marco.Position = original + UDim2.fromOffset(signo * f * queda, -signo * f * 0.5 * queda)
			task.wait(C.SacudidaDuracion / pasos)
		end
		marco.Position = original
		sacudiendo[marco] = nil
	end)
end

return EstiloRecortes
