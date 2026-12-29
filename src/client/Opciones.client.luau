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

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfiguracionGraficos = require(ReplicatedStorage.Compartido.ConfiguracionGraficos)
local ConfiguracionInterfaz = require(ReplicatedStorage.Compartido.ConfiguracionInterfaz)
local CalidadGrafica = require(script.Parent.CalidadGrafica)
local EscalaInterfaz = require(script.Parent.EscalaInterfaz)
local PreferenciasEfectos = require(script.Parent.PreferenciasEfectos)
local PreferenciasManejo = require(script.Parent.PreferenciasManejo)
local PreferenciasSonido = require(script.Parent.PreferenciasSonido)
local PedidoPractica = require(script.Parent.PedidoPractica)
local PreferenciasVelocimetro = require(script.Parent.PreferenciasVelocimetro)
local PreferenciasVista = require(script.Parent.PreferenciasVista)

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

local filaEfectos = fila("Efectos", PreferenciasEfectos.alternar)
local filaSonido = fila("Sonido", PreferenciasSonido.siguienteEfectos)
local filaMusica = fila("Musica", PreferenciasSonido.siguienteMusica)
local filaChistosos = fila("Chistosos", PreferenciasSonido.siguienteChistosos)
local filaCalidad = fila("Calidad", CalidadGrafica.siguiente)
local filaVista = fila("Vista", PreferenciasVista.alternarVista)
local filaMovimiento = fila("MovimientoCamara", PreferenciasVista.siguienteMovimiento)
local filaManejo = fila("Manejo", PreferenciasManejo.alternar)
local filaVelocimetro = fila("Velocimetro", PreferenciasVelocimetro.alternar)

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

local function porcentaje(valor: number): string
	return if valor <= 0 then "apagado" else tostring(math.round(valor * 100)) .. " %"
end

function actualizar()
	filaEfectos.Text = if PreferenciasEfectos.reducidos() then "Efectos: reducidos" else "Efectos: completos"
	filaSonido.Text = "Sonido: " .. porcentaje(PreferenciasSonido.efectos())
	local musica = PreferenciasSonido.musica()
	filaMusica.Text = "Música: " .. (if musica <= 0 then "apagada" else porcentaje(musica))
	local chistosos = PreferenciasSonido.chistosos()
	filaChistosos.Text = "Sonidos chistosos: " .. (if chistosos <= 0 then "apagados" else porcentaje(chistosos))
	local elegida = CalidadGrafica.elegida()
	-- En automática muestra también en qué nivel va ahora (corto, para que
	-- entre en la fila).
	filaCalidad.Text = if elegida == "Automatica"
		then "Calidad: Auto · " .. CalidadGrafica.nombre()
		else "Calidad: " .. elegida
	filaContador.Text = if contador.Visible then "Cuadros/s: visible" else "Cuadros/s: oculto"
	filaPractica.Text = if os.clock() < avisoPracticaHasta then "Práctica: al terminar" else "Práctica: repetir"
	filaVista.Text = if PreferenciasVista.primeraPersona() then "Vista: 1ª persona" else "Vista: 3ª persona"
	-- Con efectos reducidos la cámara queda casi quieta igual: se avisa.
	filaMovimiento.Text = if PreferenciasEfectos.reducidos()
		then "Cámara: quieta (efectos)"
		else "Cámara: " .. string.lower(PreferenciasVista.movimiento())
	filaManejo.Text = "Manejo: " .. PreferenciasManejo.opcion()
	filaVelocimetro.Text = "Velocímetro: " .. PreferenciasVelocimetro.opcion()
end
actualizar()
PreferenciasEfectos.alCambiar(function()
	actualizar()
end)
PreferenciasSonido.alCambiar(actualizar)
CalidadGrafica.alCambiar(actualizar)
PreferenciasVista.alCambiar(actualizar)
PreferenciasManejo.alCambiar(actualizar)
PreferenciasVelocimetro.alCambiar(actualizar)

principal.Activated:Connect(function()
	local abrir = not filas[1].Visible
	for _, boton in filas do
		boton.Visible = abrir
	end
	principal.Text = if abrir then "Cerrar opciones" else "Opciones"
end)
