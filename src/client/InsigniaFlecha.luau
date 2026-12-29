--!strict
-- InsigniaFlecha
-- Una flecha del duelo como insignia recortada: un cuadrado torcido con la
-- flecha (o la letra W A S D, según la opción "Manejo") y, en la flecha que
-- toca, un aro de puntitos que se apagan uno a uno mostrando el tiempo que
-- queda.
--
-- Estados:
--   "actual"    grande y blanca, con el aro;
--   "siguiente" chica y negra;
--   "acierto"   roja;
--   "fallo"     gris (también si se cerró sin respuesta).
--
-- ¿Por qué un aro de puntitos y no un círculo que se recorta? Para recortar
-- un círculo hace falta ClipsDescendants, y ClipsDescendants no recorta bien
-- cuando algún marco de más arriba está girado (y aquí todo va torcido).
-- Los puntitos se pueden girar sin problema.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionRecortes = require(ReplicatedStorage.Compartido.ConfiguracionRecortes)
local EstiloRecortes = require(script.Parent.EstiloRecortes)

local C = ConfiguracionRecortes
local Colores = EstiloRecortes.Colores

local InsigniaFlecha = {}

export type Estado = "actual" | "siguiente" | "acierto" | "fallo"

export type Insignia = {
	soporte: Frame,
	escala: UIScale,
	fijar: (simbolo: string, estado: Estado) -> (),
	-- 0 = se acabó el tiempo, 1 = recién sale.
	aro: (fraccion: number) -> (),
}

local PUNTOS = 20

function InsigniaFlecha.crear(nombre: string, tamano: number, giro: number, padre: Instance?): Insignia
	local recorte = EstiloRecortes.recorte(nombre, Colores.Negro, UDim2.fromOffset(tamano, tamano), nil)
	local soporte = recorte.soporte
	soporte.AnchorPoint = Vector2.new(0.5, 0.5)
	soporte.Rotation = giro
	local escala = Instance.new("UIScale")
	escala.Parent = soporte
	local borde = recorte.cara:FindFirstChildOfClass("UIStroke") :: UIStroke

	-- La flecha: los triángulos salen de GothamBlack (Oswald no los tiene);
	-- las letras W A S D, de Oswald.
	local texto = EstiloRecortes.texto("Simbolo", "", Colores.Blanco, recorte.cara)
	texto.Size = UDim2.fromScale(0.8, 0.8)
	texto.Position = UDim2.fromScale(0.1, 0.1)

	-- El aro: puntitos en círculo, un poco por fuera del cuadrado.
	local aro = Instance.new("Frame")
	aro.Name = "Aro"
	aro.AnchorPoint = Vector2.new(0.5, 0.5)
	aro.Position = UDim2.fromScale(0.5, 0.5)
	aro.Size = UDim2.fromScale(1, 1)
	aro.BackgroundTransparency = 1
	aro.ZIndex = 4
	aro.Visible = false
	aro.Parent = soporte
	local puntos: { Frame } = {}
	local radio = 0.5 * 1.32
	for i = 1, PUNTOS do
		-- Empieza arriba y va en el sentido del reloj.
		local angulo = (i - 1) / PUNTOS * math.pi * 2
		local p = Instance.new("Frame")
		p.Name = "Punto" .. i
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Position = UDim2.fromScale(0.5 + math.sin(angulo) * radio, 0.5 - math.cos(angulo) * radio)
		p.Size = UDim2.fromScale(0.1, 0.1)
		p.Rotation = math.deg(angulo)
		p.BackgroundColor3 = Colores.Amarillo
		p.BorderSizePixel = 0
		p.ZIndex = 4
		p.Parent = aro
		EstiloRecortes.borde(p, Colores.Negro, 1)
		table.insert(puntos, p)
	end
	local encendidos = PUNTOS

	local insignia: Insignia = {
		soporte = soporte,
		escala = escala,
		fijar = function(simbolo: string, estado: Estado)
			local flecha = utf8.len(simbolo) == 1 and string.byte(simbolo) > 127
			texto.FontFace = if flecha then Font.fromEnum(Enum.Font.GothamBlack) else EstiloRecortes.fuente()
			texto.Text = simbolo
			if estado == "actual" then
				recorte.cara.BackgroundColor3 = Colores.Blanco
				texto.TextColor3 = Colores.Negro
				borde.Color = Colores.Negro
				borde.Thickness = C.Borde
			elseif estado == "siguiente" then
				recorte.cara.BackgroundColor3 = Colores.Negro
				texto.TextColor3 = Colores.Blanco
				borde.Color = Colores.Blanco
				borde.Thickness = C.BordeChico
			elseif estado == "acierto" then
				recorte.cara.BackgroundColor3 = Colores.Rojo
				texto.TextColor3 = Colores.Blanco
				borde.Color = Colores.Blanco
				borde.Thickness = C.Borde
			else
				recorte.cara.BackgroundColor3 = Colores.Gris
				texto.TextColor3 = Colores.Negro
				borde.Color = Colores.Negro
				borde.Thickness = C.BordeChico
			end
			aro.Visible = estado == "actual"
		end,
		aro = function(fraccion: number)
			-- Solo se toca lo que cambia: casi siempre, nada.
			local cuantos = math.clamp(math.ceil(fraccion * PUNTOS), 0, PUNTOS)
			if cuantos == encendidos then
				return
			end
			encendidos = cuantos
			for i, p in puntos do
				p.Visible = i <= cuantos
			end
		end,
	}
	soporte.Parent = padre
	return insignia
end

return InsigniaFlecha
