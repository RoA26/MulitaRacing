--!strict
-- TituloRecortado
-- Un título hecho de letras recortadas, como una nota de revista: cada letra
-- es su propio TextLabel, con su tamaño y su giro un poco distintos. Unas
-- llevan caja (blanca, roja o negra, con borde y sombra) y otras van sueltas,
-- con un borde negro grueso de esquinas en punta.
--
-- La mezcla sale de un Random con semilla fija (sacada del mismo texto): el
-- mismo título se ve SIEMPRE igual, en cada pantalla y en cada partida.
--
-- Uso:
--   local titulo = TituloRecortado.crear("¡PIQUE!", 80, padre)
--   titulo.marco.Position = ...   -- el marco mide titulo.ancho × alto
--   titulo.caer()                 -- las letras caen una por una
--
-- ¿Por qué no un solo TextLabel? Porque cada letra necesita su propio giro y
-- su propia caja, y un TextLabel solo puede girar entero.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local EstiloRecortes = require(script.Parent.EstiloRecortes)

local C = ConfiguracionRecortes
local T = ConfiguracionRecortes.Titulo
local Colores = EstiloRecortes.Colores

local TituloRecortado = {}

export type Titulo = {
	marco: Frame,
	ancho: number,
	alto: number,
	-- Las letras caen una por una (devuelve cuántos segundos tarda).
	-- "entreLetras" cambia la espera entre una y otra (por defecto, la de
	-- ConfiguracionRecortes): un título largo que tiene poco tiempo cae más
	-- seguido.
	caer: (entreLetras: number?) -> number,
	-- Todas a su lugar, de una (sin animación).
	mostrar: () -> (),
	-- Esconde las letras (para volver a hacerlas caer).
	esconder: () -> (),
	destruir: () -> (),
}

-- Letras angostas y anchas (Oswald): para que ninguna quede apretada ni con
-- un hueco enorme en su caja.
local FINAS: { [string]: boolean } = { I = true, ["¡"] = true, ["!"] = true, J = true, ["1"] = true, ["."] = true, [","] = true, ["'"] = true, [":"] = true }
local ANCHAS: { [string]: boolean } = { M = true, W = true }

local function proporcion(letra: string): number
	if letra == " " then
		return T.AnchoEspacio
	elseif FINAS[letra] then
		return T.AnchoFina
	elseif ANCHAS[letra] then
		return T.AnchoAncha
	end
	return T.Ancho
end

-- Las tres cajas posibles: fondo y color de la letra.
local CAJAS = {
	{ fondo = Colores.Blanco, letra = Colores.Negro },
	{ fondo = Colores.Rojo, letra = Colores.Blanco },
	{ fondo = Colores.Negro, letra = Colores.Blanco },
}

function TituloRecortado.crear(texto: string, alto: number, padre: Instance?, semilla: number?): Titulo
	local azar = Random.new(semilla or EstiloRecortes.semillaDe(texto))
	local marco = Instance.new("Frame")
	marco.Name = "Titulo"
	marco.BackgroundTransparency = 1
	marco.BorderSizePixel = 0

	type Letra = { soporte: Frame, escala: UIScale }
	local letras: { Letra } = {}
	local x = 0
	local cajaAnterior = 0
	local seguidas = 0
	local conCajaAntes: boolean? = nil
	for _, codigo in utf8.codes(texto) do
		local letra = utf8.char(codigo)
		local ancho = math.floor(alto * proporcion(letra))
		if letra == " " then
			x += ancho
			continue
		end
		local tamano = T.TamanoMinimo + azar:NextNumber() * (T.TamanoMaximo - T.TamanoMinimo)
		local altoLetra = math.floor(alto * tamano)
		local anchoLetra = math.floor(ancho * tamano)
		-- Caja o suelta: al azar, pero nunca más de dos seguidas iguales
		-- (si no, la mezcla deja de verse).
		local conCaja = azar:NextNumber() < T.ConCaja
		if conCaja == conCajaAntes then
			seguidas += 1
			if seguidas >= 2 then
				conCaja = not conCaja
				seguidas = 0
			end
		else
			seguidas = 0
		end
		conCajaAntes = conCaja
		local grito = azar:NextNumber() < T.ConGrito

		local soporte = Instance.new("Frame")
		soporte.Name = "Letra"
		soporte.AnchorPoint = Vector2.new(0.5, 0.5)
		soporte.Position = UDim2.fromOffset(x + anchoLetra / 2, alto / 2 + (azar:NextNumber() - 0.5) * alto * 0.12)
		soporte.Size = UDim2.fromOffset(anchoLetra, altoLetra)
		soporte.Rotation = EstiloRecortes.giro(azar)
		soporte.BackgroundTransparency = 1
		soporte.Parent = marco
		local escala = Instance.new("UIScale")
		escala.Parent = soporte

		if conCaja then
			-- Una caja distinta de la anterior.
			local numero = azar:NextInteger(1, #CAJAS)
			if numero == cajaAnterior then
				numero = numero % #CAJAS + 1
			end
			cajaAnterior = numero
			local caja = CAJAS[numero]
			local sombra = Instance.new("Frame")
			sombra.Name = "Sombra"
			sombra.Size = UDim2.fromScale(1, 1)
			sombra.Position = UDim2.fromOffset(C.BordeChico + 2, C.BordeChico + 2)
			sombra.BackgroundColor3 = Colores.Negro
			sombra.BorderSizePixel = 0
			sombra.ZIndex = 1
			sombra.Parent = soporte
			local cara = Instance.new("Frame")
			cara.Name = "Caja"
			cara.Size = UDim2.fromScale(1, 1)
			cara.BackgroundColor3 = caja.fondo
			cara.BorderSizePixel = 0
			cara.ZIndex = 2
			cara.Parent = soporte
			-- La caja negra lleva borde blanco; las otras, negro (si no, la
			-- blanca se perdería sobre un fondo claro).
			EstiloRecortes.borde(cara, if caja.fondo == Colores.Negro then Colores.Blanco else Colores.Negro, C.BordeChico)
			local t = EstiloRecortes.texto("Texto", letra, caja.letra, cara, grito)
			t.Size = UDim2.fromScale(0.9, 0.92)
			t.Position = UDim2.fromScale(0.05, 0.04)
		else
			-- Suelta: blanca (a veces roja) con borde negro grueso.
			local color = if azar:NextNumber() < 0.3 then Colores.Rojo else Colores.Blanco
			local t = EstiloRecortes.texto("Texto", letra, color, soporte, grito)
			EstiloRecortes.borde(t, Colores.Negro, C.BordeLetra, true)
		end
		table.insert(letras, { soporte = soporte, escala = escala })
		x += anchoLetra + T.Separacion
	end
	local anchoTotal = math.max(x - T.Separacion, 1)
	marco.Size = UDim2.fromOffset(anchoTotal, alto)
	marco.Parent = padre

	local titulo: Titulo
	local corriendo = 0
	titulo = {
		marco = marco,
		ancho = anchoTotal,
		alto = alto,
		caer = function(entreLetras: number?): number
			corriendo += 1
			local este = corriendo
			if EstiloRecortes.reducidos() then
				titulo.mostrar()
				return 0
			end
			local cada = entreLetras or T.EntreLetras
			for i, l in letras do
				l.soporte.Visible = false
				task.delay((i - 1) * cada, function()
					if este ~= corriendo or l.soporte.Parent == nil then
						return
					end
					l.soporte.Visible = true
					l.escala.Scale = T.EscalaCaida
					TweenService:Create(l.escala, TweenInfo.new(T.DuracionCaida, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end)
			end
			return (#letras - 1) * cada + T.DuracionCaida
		end,
		mostrar = function()
			corriendo += 1
			for _, l in letras do
				l.soporte.Visible = true
				l.escala.Scale = 1
			end
		end,
		esconder = function()
			corriendo += 1
			for _, l in letras do
				l.soporte.Visible = false
			end
		end,
		destruir = function()
			corriendo += 1
			marco:Destroy()
		end,
	}
	return titulo
end

return TituloRecortado
