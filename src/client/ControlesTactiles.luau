--!strict
-- ControlesTactiles
-- Los botones en pantalla para jugar en celular o tablet:
--
--   [VOLVER]                                         [PODER]
--   [ ◀ ][ ▶ ]                              [FRENAR][GALOPE]
--
-- A la izquierda se gira con el pulgar izquierdo; a la derecha, el galope (el
-- botón más grande, porque hay que acertarle al anillo) con el pulgar derecho.
-- La mulita acelera sola mientras no frenes (ver ConfiguracionControles).
--
-- Este módulo solo arma los botones y dice cuáles están apretados. Cada script
-- conecta lo suyo: ManejoMulita lee girar y frenar, GalopeCliente el galope,
-- InterfazPoder el poder. Así el galope por toque pasa por el MISMO código que
-- la barra espaciadora (y el servidor decide todo, igual que siempre).
--
-- VOLVER (reaparecer) y PODER se ven solo mientras corres: fuera de la carrera no
-- sirven, y en una pantalla de celular el lobby necesita ese lugar para el
-- selector de mulita.
--
-- Solo aparece si el aparato tiene pantalla táctil y no tiene teclado: en una
-- computadora con pantalla táctil se sigue jugando con el teclado.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ConfiguracionControles = require(ReplicatedStorage.Compartido.ConfiguracionControles)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)

local Estilo = ConfiguracionControles.Tactil

local ControlesTactiles = {}

export type NombreBoton = "Izquierda" | "Derecha" | "Frenar" | "Galope" | "Poder" | "Cambiar" | "Reaparecer" | "Vista" | "Atras"

local activos = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ¿Se juega con la pantalla táctil?
function ControlesTactiles.activos(): boolean
	return activos
end

type Boton = {
	objeto: TextButton,
	-- Los dedos que lo están tocando. Se guarda el InputObject de cada dedo:
	-- Roblox lo actualiza mientras el dedo sigue en la pantalla, y su estado pasa
	-- a End cuando lo levanta (aunque lo haya arrastrado fuera del botón).
	dedos: { [InputObject]: boolean },
	colorNormal: Color3,
	alTocar: { () -> () },
}

local botones: { [string]: Boton } = {}

-- Dónde va cada botón: (lado, columna desde el borde, fila desde abajo,
-- grande o chico). Las cuentas de posición se hacen abajo, en "colocar".
local DISPOSICION: { [string]: { izquierda: boolean, columna: number, fila: number, grande: boolean, texto: string } } = {
	Izquierda = { izquierda = true, columna = 0, fila = 0, grande = true, texto = "◀" },
	Derecha = { izquierda = true, columna = 1, fila = 0, grande = true, texto = "▶" },
	-- Reaparecer dice VOLVER y no "↺": visto en Studio, la letra GothamBold no
	-- tiene ese símbolo y el botón mostraba un cuadradito vacío.
	Reaparecer = { izquierda = true, columna = 0, fila = 1, grande = false, texto = "VOLVER" },
	Galope = { izquierda = false, columna = 0, fila = 0, grande = true, texto = "GALOPE" },
	Frenar = { izquierda = false, columna = 1, fila = 0, grande = false, texto = "FRENAR" },
	Poder = { izquierda = false, columna = 0, fila = 1, grande = false, texto = "PODER" },
	-- CAMBIAR (el poder de reserva por el activo) al lado de PODER, encima
	-- de FRENAR; solo se ve si llevas dos poderes.
	Cambiar = { izquierda = false, columna = 1, fila = 1, grande = false, texto = "CAMBIAR" },
	-- Cambiar de vista (al lado de VOLVER) y mirar atrás (al lado de
	-- CAMBIAR): lugares libres, lejos de los botones de manejo.
	Vista = { izquierda = true, columna = 1, fila = 1, grande = false, texto = "VISTA" },
	Atras = { izquierda = false, columna = 2, fila = 1, grande = false, texto = "ATRÁS" },
}

-- Distancia desde el borde hasta el botón número "n" (0 = el más cercano): los
-- botones más cercanos al borde son siempre grandes en la fila 0, y chicos en
-- la fila 1, así que la cuenta es margen + n × (grande + separación).
local function desdeElBorde(n: number): number
	return Estilo.Margen + n * (Estilo.TamanoGrande + Estilo.Separacion)
end

-- Lo alto que ocupan los botones (para que otros elementos se pongan encima).
function ControlesTactiles.altoOcupado(): number
	return Estilo.Margen + Estilo.TamanoGrande + Estilo.Separacion + Estilo.TamanoChico + Estilo.Separacion
end

local pantalla: ScreenGui? = nil

local function crearBoton(nombre: string)
	local lugar = DISPOSICION[nombre]
	local tamano = if lugar.grande then Estilo.TamanoGrande else Estilo.TamanoChico
	local b = Instance.new("TextButton")
	b.Name = nombre
	b.Size = UDim2.fromOffset(tamano, tamano)
	-- Esquina de abajo pegada a la esquina de la pantalla de su lado.
	b.AnchorPoint = Vector2.new(if lugar.izquierda then 0 else 1, 1)
	local x = desdeElBorde(lugar.columna)
	local y = desdeElBorde(lugar.fila)
	b.Position = if lugar.izquierda then UDim2.new(0, x, 1, -y) else UDim2.new(1, -x, 1, -y)
	local color = if nombre == "Galope" then Estilo.ColorGalope else Estilo.ColorBoton
	b.BackgroundColor3 = color
	b.BackgroundTransparency = Estilo.TransparenciaBoton
	-- Sin el cambio de color automático de Roblox: lo hacemos nosotros mientras
	-- el dedo siga apoyado (el automático se apaga si el dedo se corre).
	b.AutoButtonColor = false
	b.Font = Enum.Font.GothamBold
	-- utf8.len cuenta letras (string.len cuenta bytes, y "◀" ocupa 3).
	b.TextSize = if (utf8.len(lugar.texto) or 0) > 2 then Estilo.TamanoTextoChico else Estilo.TamanoTexto
	b.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	b.Text = lugar.texto
	local redondo = Instance.new("UICorner")
	redondo.CornerRadius = UDim.new(0.5, 0)
	redondo.Parent = b
	b.Parent = pantalla

	local boton: Boton = { objeto = b, dedos = {}, colorNormal = color, alTocar = {} }
	botones[nombre] = boton

	b.InputBegan:Connect(function(entrada: InputObject)
		local tipo = entrada.UserInputType
		-- MouseButton1 también: en el emulador de celular de Studio se toca con
		-- el mouse.
		if tipo == Enum.UserInputType.Touch or tipo == Enum.UserInputType.MouseButton1 then
			boton.dedos[entrada] = true
			b.BackgroundColor3 = Estilo.ColorApretado
			for _, funcion in boton.alTocar do
				funcion()
			end
		end
	end)
end

-- Los botones que solo se ven en carrera.
local SOLO_EN_CARRERA: { [string]: boolean } = { Reaparecer = true, Poder = true, Cambiar = true, Atras = true }

-- Botones que además se ven solo cuando "funcion" dice que sí (CAMBIAR, con
-- dos poderes). Lo pide el script que lo usa.
local condiciones: { [string]: () -> boolean } = {}
function ControlesTactiles.mostrarSi(nombre: NombreBoton, funcion: () -> boolean)
	condiciones[nombre] = funcion
end

-- En un duelo de flechas la mitad derecha de la pantalla es para deslizar
-- (DueloCliente): los botones de ese lado se esconden para que no estorben.
-- Los de la izquierda (girar) siguen, así se maneja con un dedo y se
-- responde con el otro.
local enDuelo = false
function ControlesTactiles.modoDuelo(si: boolean)
	enDuelo = si
end

-- ¿Algún dedo sigue apoyado en este botón? Olvida los dedos que ya se levantaron.
local function apretado(boton: Boton): boolean
	for dedo in boton.dedos do
		local estado = dedo.UserInputState
		if estado == Enum.UserInputState.End or estado == Enum.UserInputState.Cancel then
			boton.dedos[dedo] = nil
		end
	end
	return next(boton.dedos) ~= nil
end

-- ¿Está apretado el botón "nombre"? (false si no hay controles táctiles).
function ControlesTactiles.apretado(nombre: NombreBoton): boolean
	local boton = botones[nombre]
	return boton ~= nil and apretado(boton)
end

-- Llama a "funcion" cada vez que se toca el botón (en el momento de apoyar el
-- dedo). Sin controles táctiles no hace nada.
function ControlesTactiles.alTocar(nombre: NombreBoton, funcion: () -> ())
	local boton = botones[nombre]
	if boton ~= nil then
		table.insert(boton.alTocar, funcion)
	end
end

-- Giro como el del teclado: +1 izquierda, -1 derecha, 0 ninguno o los dos.
function ControlesTactiles.giro(): number
	local giro = 0
	if ControlesTactiles.apretado("Izquierda") then
		giro += 1
	end
	if ControlesTactiles.apretado("Derecha") then
		giro -= 1
	end
	return giro
end

if activos then
	-- Los controles táctiles propios de Roblox (palanca y salto) son para mover
	-- un personaje, y aquí no hay: los apagamos para que no tapen los nuestros.
	GuiService.TouchControlsEnabled = false

	local nueva = Instance.new("ScreenGui")
	nueva.Name = "ControlesTactiles"
	nueva.ResetOnSpawn = false
	nueva.DisplayOrder = ConfiguracionInterfaz.Capas.Controles
	EscalaInterfaz.aplicar(nueva)
	pantalla = nueva
	for _, nombre in { "Izquierda", "Derecha", "Reaparecer", "Galope", "Frenar", "Poder", "Cambiar", "Vista", "Atras" } do
		crearBoton(nombre)
	end
	nueva.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Cuando se levanta el dedo, el botón vuelve a su color.
	local jugador = Players.LocalPlayer
	RunService.RenderStepped:Connect(function()
		-- En la práctica también: ahí se prueban PODER y CAMBIAR.
		local corriendo = jugador:GetAttribute("Corriendo") == true or jugador:GetAttribute("EnPractica") == true
		for nombre, boton in botones do
			local lado = DISPOSICION[nombre]
			local escondidoPorDuelo = enDuelo and not lado.izquierda
			if SOLO_EN_CARRERA[nombre] or not lado.izquierda then
				local condicion = condiciones[nombre]
				local visible = (corriendo or not SOLO_EN_CARRERA[nombre])
					and not escondidoPorDuelo
					and (condicion == nil or condicion())
				boton.objeto.Visible = visible
				if not visible then
					-- Un botón escondido no puede quedar "apretado".
					table.clear(boton.dedos)
				end
			end
			if not apretado(boton) then
				boton.objeto.BackgroundColor3 = boton.colorNormal
			end
		end
	end)
end

return ControlesTactiles
