--!strict
-- Opciones
-- El botón "Opciones" de arriba a la derecha. Al tocarlo se abre un panel chico
-- con filas; cada fila es un botón que cambia su opción al tocarla:
--   - Efectos: completos / reducidos (PreferenciasEfectos);
--   - Sonido: 100 % → 60 % → 30 % → apagado (PreferenciasSonido);
--   - Música: 100 % → 50 % → apagada;
--   - Sonidos chistosos (los quejidos al recibir un golpe): 100 % → 60 % →
--     30 % → apagados;
--   - Calidad: Automática → Alta → Media → Baja (CalidadGrafica);
--   - Vista: tercera persona / primera persona (PreferenciasVista; también
--     con T, R1 o el botón VISTA);
--   - Cámara: cuánto se mueve (normal → suave → quieta);
--   - Manejo: WASD (la de siempre) o Flechas: en un duelo, esas teclas
--     manejan y las otras responden (PreferenciasManejo; se guarda);
--   - Velocímetro: Herradura (el de siempre) o Tajada; cambia al momento
--     (PreferenciasVelocimetro; se guarda);
--   - Cuadros por segundo: un contador chico al lado del botón, apagado al
--     empezar (sirve para ver si el juego va fluido en un celular);
--   - Práctica: repetir la práctica de la primera vez (PracticaCliente), en
--     el corral; no se puede mientras corres una carrera.
-- Antes había un botón suelto solo para los efectos; juntar todo en un panel
-- evita llenar de botones la pantalla del celular.
-- Las filas de preferencias (de Efectos a Velocímetro) vienen de
-- FilasOpciones: el menú (MenuPrincipal) muestra las mismas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionGraficos = require(ReplicatedStorage.Compartido.ConfiguracionGraficos)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local FilasOpciones = require(script.Parent.FilasOpciones)
local PedidoPractica = require(script.Parent.PedidoPractica)

local Estilo = ConfiguracionInterfaz.Opciones

local pantalla = Instance.new("ScreenGui")
EscalaInterfaz.aplicar(pantalla)
pantalla.Name = "Opciones"
pantalla.ResetOnSpawn = false
-- Por encima de la pantalla final, para poder cambiar el volumen siempre.
pantalla.DisplayOrder = ConfiguracionInterfaz.Capas.PantallaFinal + 1
pantalla.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function crearBoton(nombre: string, color: Color3, transparencia: number, posicion: UDim2, padre: Instance): TextButton
	local boton = Instance.new("TextButton")
	boton.Name = nombre
	boton.AnchorPoint = Vector2.new(1, 0)
	boton.Position = posicion
	boton.Size = UDim2.fromOffset(Estilo.AnchoBoton, Estilo.AltoFila)
	boton.BackgroundColor3 = color
	boton.BackgroundTransparency = transparencia
	boton.Font = Enum.Font.GothamBold
	boton.TextSize = Estilo.TamanoTextoBoton
	boton.TextColor3 = ConfiguracionInterfaz.ColorTextoComun
	boton.Parent = padre
	local esquinas = Instance.new("UICorner")
	esquinas.Parent = boton
	return boton
end

local principal = crearBoton(
	"AbrirOpciones",
	Estilo.ColorBoton,
	Estilo.TransparenciaBoton,
	UDim2.new(1, -Estilo.MargenBoton, 0, Estilo.MargenBoton),
	pantalla
)
principal.Size = UDim2.fromOffset(Estilo.AnchoBoton, Estilo.AltoBoton)
principal.Text = "Opciones"

-- Las filas, debajo del botón. Arrancan escondidas.
local filas: { TextButton } = {}
local function fila(nombre: string, alTocar: () -> ()): TextButton
	local numero = #filas + 1
	local arriba = Estilo.MargenBoton + Estilo.AltoBoton + numero * Estilo.Separacion + (numero - 1) * Estilo.AltoFila
	local boton = crearBoton(nombre, Estilo.ColorFila, 0.1, UDim2.new(1, -Estilo.MargenBoton, 0, arriba), pantalla)
	boton.Visible = false
	-- Activated sirve con mouse, toque y mando.
	boton.Activated:Connect(alTocar)
	table.insert(filas, boton)
	return boton
end

-- Una fila por cada preferencia, con su botón y de dónde saca el texto.
local filasPreferencias: { { boton: TextButton, texto: () -> string } } = {}
for _, f in FilasOpciones.lista do
	table.insert(filasPreferencias, { boton = fila(f.nombre, f.alTocar), texto = f.texto })
end

-- Contador de cuadros por segundo: a la izquierda del botón Opciones.
local contador = crearBoton(
	"Contador",
	Estilo.ColorBoton,
	Estilo.TransparenciaBoton,
	UDim2.new(1, -(Estilo.MargenBoton + Estilo.AnchoBoton + Estilo.Separacion), 0, Estilo.MargenBoton),
	pantalla
)
contador.Size = UDim2.fromOffset(Estilo.AltoBoton * 2.4, Estilo.AltoBoton)
-- Es solo un cartel: que no se pueda tocar.
contador.Active = false
contador.AutoButtonColor = false
contador.Visible = false
local actualizar: () -> ()
local filaContador = fila("ContadorFps", function()
	contador.Visible = not contador.Visible
	actualizar()
end)
-- Repetir la práctica: cierra el panel para que se vea el corral.
local avisoPracticaHasta = 0
local filaPractica = fila("Practica", function()
	if Players.LocalPlayer:GetAttribute("Corriendo") == true then
		avisoPracticaHasta = os.clock() + 3
		actualizar()
		task.delay(3, actualizar)
		return
	end
	PedidoPractica.pedir()
	for _, boton in filas do
		boton.Visible = false
	end
	principal.Text = "Opciones"
end)
task.spawn(function()
	while true do
		if contador.Visible then
			contador.Text = tostring(math.round(CalidadGrafica.fps())) .. " fps"
		end
		task.wait(ConfiguracionGraficos.ContadorFps.Cada)
	end
end)

function actualizar()
	for _, f in filasPreferencias do
		f.boton.Text = f.texto()
	end
	filaContador.Text = if contador.Visible then "Cuadros/s: visible" else "Cuadros/s: oculto"
	filaPractica.Text = if os.clock() < avisoPracticaHasta then "Práctica: al terminar" else "Práctica: repetir"
end
actualizar()
FilasOpciones.alCambiar(actualizar)

principal.Activated:Connect(function()
	local abrir = not filas[1].Visible
	for _, boton in filas do
		boton.Visible = abrir
	end
	principal.Text = if abrir then "Cerrar opciones" else "Opciones"
end)
