--!strict
-- MiLugar
-- Dónde está este jugador, como lo dice el servidor (ver ServicioSala):
--   - "Corriendo": corre una carrera (desde el 3, 2, 1 hasta volver);
--   - "Lugar": "Menu" (el menú de entrada) o "Lobby" (el corral);
--   - "EnPractica": hace la práctica de la primera vez.
-- Las pantallas del lobby (menú, tienda, misiones, mulita, sala) dependen de
-- "no estoy corriendo", no de la fase de la partida: así siguen abiertas
-- mientras otros corren, y una carrera ajena no cierra nada.
--
-- También lleva los paneles que se pueden abrir desde el menú (TIENDA,
-- MISIONES): cada uno se registra con su función para abrirse.

local Players = game:GetService("Players")

local jugador = Players.LocalPlayer

local MiLugar = {}

-- ¿Estoy corriendo una carrera?
function MiLugar.corriendo(): boolean
	return jugador:GetAttribute("Corriendo") == true
end

-- ¿Estoy en el menú de entrada? (Mientras el servidor no dijo nada, sí:
-- todos entran al menú.)
function MiLugar.enMenu(): boolean
	local lugar = jugador:GetAttribute("Lugar")
	return not MiLugar.corriendo() and (lugar == nil or lugar == "Menu")
end

-- ¿Estoy en el corral del lobby, sin correr? (Puede haber otra carrera en
-- curso: no importa.)
function MiLugar.enLobby(): boolean
	return not MiLugar.corriendo() and jugador:GetAttribute("Lugar") == "Lobby"
end

-- Avisa cuando cambia algo de lo de arriba.
function MiLugar.alCambiar(oyente: () -> ())
	for _, nombre in { "Corriendo", "Lugar", "EnPractica" } do
		jugador:GetAttributeChangedSignal(nombre):Connect(oyente)
	end
end

-- ── Paneles que abre el menú ──

type Panel = {
	abrir: () -> (),
	cerrar: () -> (),
	abierto: () -> boolean,
}
local paneles: { [string]: Panel } = {}

-- Lo llama cada panel (TiendaCliente "Tienda", PanelProgreso "Misiones").
function MiLugar.registrarPanel(nombre: string, panel: Panel)
	paneles[nombre] = panel
end

function MiLugar.abrirPanel(nombre: string)
	local panel = paneles[nombre]
	if panel ~= nil then
		panel.abrir()
	end
end

-- ¿Hay un panel abierto? (Con uno abierto encima, el menú no responde.)
function MiLugar.hayPanelAbierto(): boolean
	for _, panel in paneles do
		if panel.abierto() then
			return true
		end
	end
	return false
end

-- Cierra el panel que esté abierto. Devuelve si había uno (así VOLVER en el
-- menú primero cierra el panel y no el menú).
function MiLugar.cerrarPanelAbierto(): boolean
	for _, panel in paneles do
		if panel.abierto() then
			panel.cerrar()
			return true
		end
	end
	return false
end

return MiLugar
