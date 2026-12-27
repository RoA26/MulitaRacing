--!strict
-- DetalleCarromulas
-- Simplifica en TU pantalla los carromulas que están lejos: sus piezas chicas
-- (ojos, orejas por dentro, banderines, rayos de las ruedas, manos del
-- conductor…) dejan de dibujarse pasada la distancia de detalle del nivel de
-- calidad. De lejos miden un par de puntos de pantalla: no se nota.
-- También apaga las sombras de los carromulas si el nivel lo pide.
-- Las piezas grandes (cuerpo, carreta, ruedas, conductor) se ven siempre, así
-- que nadie desaparece. No cambia nada del juego: solo cómo se dibuja.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfiguracionGraficos = require(ReplicatedStorage.Compartido.ConfiguracionGraficos)
local Mulitas = require(ReplicatedStorage.Compartido.Mulitas)
local CalidadGrafica = require(script.Parent.CalidadGrafica)

local G = ConfiguracionGraficos
local carpetaMulitas = Workspace:WaitForChild(Mulitas.NombreCarpeta)

-- Cada cuánto se revisan las distancias (segundos). No hace falta en cada
-- cuadro: el cambio se hace a decenas de studs.
local CADA = 0.25

type Info = {
	detalles: { BasePart },
	todas: { BasePart },
	sombra: { [BasePart]: boolean },
	-- Lo que está aplicado ahora (nil = nada todavía).
	conDetalle: boolean?,
	conSombras: boolean?,
	sucio: boolean,
}
local infos: { [BasePart]: Info } = setmetatable({}, { __mode = "k" }) :: any

local function esDetalle(p: BasePart, mulita: BasePart): boolean
	if p.Size.Magnitude < G.TamanoDetalle then
		return true
	end
	for _, nombre in G.CarpetasDetalle do
		local carpeta = mulita:FindFirstChild(nombre, true)
		if carpeta ~= nil and p:IsDescendantOf(carpeta) then
			return true
		end
	end
	return false
end

local function armar(mulita: BasePart, info: Info)
	table.clear(info.detalles)
	table.clear(info.todas)
	for _, cosa in mulita:GetDescendants() do
		if cosa:IsA("BasePart") and cosa.Transparency < 1 then
			table.insert(info.todas, cosa)
			if info.sombra[cosa] == nil then
				info.sombra[cosa] = cosa.CastShadow
			end
			if esDetalle(cosa, mulita) then
				table.insert(info.detalles, cosa)
			end
		end
	end
	info.sucio = false
	-- Que se vuelva a aplicar todo sobre las piezas nuevas.
	info.conDetalle = nil
	info.conSombras = nil
end

local function infoDe(mulita: BasePart): Info
	local info = infos[mulita]
	if info == nil then
		local nueva: Info = {
			detalles = {},
			todas = {},
			sombra = setmetatable({}, { __mode = "k" }) :: any,
			conDetalle = nil,
			conSombras = nil,
			sucio = true,
		}
		-- Si se arman o cambian piezas (skin, conductor que llega), se rehace
		-- la lista.
		mulita.DescendantAdded:Connect(function()
			nueva.sucio = true
		end)
		mulita.DescendantRemoving:Connect(function()
			nueva.sucio = true
		end)
		infos[mulita] = nueva
		info = nueva
	end
	return info
end

local function revisar()
	local camara = Workspace.CurrentCamera
	if camara == nil then
		return
	end
	local n = CalidadGrafica.nivel()
	local desde = camara.CFrame.Position
	for _, mulita in carpetaMulitas:GetChildren() do
		if not mulita:IsA("BasePart") then
			continue
		end
		local info = infoDe(mulita)
		if info.sucio then
			armar(mulita, info)
		end
		local conDetalle = (mulita.Position - desde).Magnitude <= n.DistanciaDetalle
		if conDetalle ~= info.conDetalle then
			info.conDetalle = conDetalle
			-- LocalTransparencyModifier: transparencia extra SOLO en esta
			-- pantalla (1 = no se dibuja).
			local valor = if conDetalle then 0 else 1
			for _, p in info.detalles do
				p.LocalTransparencyModifier = valor
			end
		end
		if n.SombrasCarromulas ~= info.conSombras then
			info.conSombras = n.SombrasCarromulas
			for _, p in info.todas do
				p.CastShadow = (info.sombra[p] == true) and n.SombrasCarromulas
			end
		end
	end
end

task.spawn(function()
	while true do
		revisar()
		task.wait(CADA)
	end
end)
