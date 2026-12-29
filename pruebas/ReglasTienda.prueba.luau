--!strict
-- Prueba de ReglasTienda con la configuración real de la tienda.

local Prueba = require("./Prueba")
local ReglasTienda = require("../src/server/ReglasTienda")
local ConfiguracionTienda = require("../.herramientas/pruebas/ConfiguracionTienda")

local prueba = Prueba.nueva("ReglasTienda")
local C = ConfiguracionTienda :: any
local Premios = ConfiguracionTienda.Premios

-- ── Premios ──
local anterior = math.huge
for posicion = 1, 8 do
	local monedas = ReglasTienda.monedasPorCarrera(posicion, true, 24, Premios)
	prueba.comprobar(monedas > 0, "premio positivo")
	prueba.comprobar(monedas <= anterior, "el premio baja con el puesto")
	prueba.comprobar(monedas >= Premios.NoTermino, "terminar siempre da más que no terminar")
	anterior = monedas
end
prueba.igual(ReglasTienda.monedasPorCarrera(20, true, 24, Premios), Premios.PorPosicion[#Premios.PorPosicion], "puesto 20")
prueba.igual(ReglasTienda.monedasPorCarrera(0, true, 24, Premios), Premios.PorPosicion[1], "puesto 0 (error) no rompe")
prueba.igual(ReglasTienda.monedasPorCarrera(1, false, 5, Premios), Premios.NoTermino, "no terminó")
prueba.igual(ReglasTienda.monedasPorCarrera(8, false, 0, Premios), 0, "quieto en la parrilla: nada")

-- Las skins se pueden conseguir jugando: la más cara, en no más de 15 carreras
-- llegando a mitad de tabla.
local masCara = 0
for _, skin in ConfiguracionTienda.Skins do
	if skin.Exclusiva == nil then
		masCara = math.max(masCara, skin.Precio)
	end
end
local porCarrera = ReglasTienda.monedasPorCarrera(4, true, 24, Premios)
prueba.comprobar(masCara / porCarrera <= 15, string.format("la skin más cara pide %.0f carreras", masCara / porCarrera))

-- La primera skin llega pronto: la más barata, en unas 3 carreras llegando
-- 5º (quien empieza suele terminar en la mitad de abajo), y no en menos de 2
-- llegando 1º (si no, sería un regalo).
local masBarata = math.huge
for _, skin in ConfiguracionTienda.Skins do
	if skin.Exclusiva == nil then
		masBarata = math.min(masBarata, skin.Precio)
	end
end
local quinto = ReglasTienda.monedasPorCarrera(5, true, 24, Premios)
local primero = ReglasTienda.monedasPorCarrera(1, true, 24, Premios)
prueba.comprobar(masBarata / quinto <= 3, string.format("la primera skin pide %.1f carreras llegando 5º", masBarata / quinto))
prueba.comprobar(masBarata / primero > 1, "la primera skin no sale con una sola carrera")

-- ── Solo cosméticos ──
-- Partes: estilos de partes de la carreta (solo aspecto; ver EstilosCarreta).
local PERMITIDOS = { Nombre = true, Precio = true, Colores = true, Exclusiva = true, Partes = true }
local PARTES = { "Cuerpo", "Crin", "Patas", "Hocico", "Manchas" }
for _, id in ConfiguracionTienda.Orden do
	local skin = C.Skins[id]
	prueba.comprobar(skin ~= nil, "falta la skin " .. id)
	for campo in skin do
		prueba.comprobar(PERMITIDOS[campo] == true, id .. ": campo no cosmético " .. campo)
	end
	for _, parte in PARTES do
		prueba.comprobar(skin.Colores[parte] ~= nil, id .. ": falta el color " .. parte)
	end
	if skin.Exclusiva ~= nil then
		prueba.comprobar(skin.Precio == 0, id .. ": una exclusiva no tiene precio")
		prueba.comprobar(typeof(skin.Exclusiva) == "string" and #skin.Exclusiva > 0, id .. ": dice cómo se consigue")
	else
		prueba.comprobar(skin.Precio > 0 and skin.Precio == math.floor(skin.Precio), id .. ": precio")
	end
end
-- Una exclusiva no se compra ni con monedas de sobra; se regala una sola vez.
do
	local rico = ReglasTienda.sumar(ReglasTienda.nuevos(C), 100000, C)
	local comprado, motivo = ReglasTienda.comprar(rico, "Copa", C)
	prueba.igual(comprado, nil, "la skin de la copa no se compra")
	prueba.igual(motivo, "Gana una copa", "dice cómo se consigue")
	local regalado = ReglasTienda.regalar(rico, "Copa", C)
	prueba.comprobar(regalado ~= nil and regalado.Skins.Copa == true, "se regala")
	prueba.igual(regalado and regalado.Monedas, rico.Monedas, "regalar no cobra")
	prueba.igual(regalado and ReglasTienda.regalar(regalado, "Copa", C), nil, "no se regala dos veces")
	prueba.igual(ReglasTienda.regalar(rico, "NoExiste", C), nil, "una skin que no existe no se regala")
	local equipado = regalado and ReglasTienda.equipar(regalado, "Copa")
	prueba.comprobar(equipado ~= nil and equipado.SkinEquipada == "Copa", "la ganada se puede poner")
end
local cantidadSkins = 0
for _ in C.Skins do
	cantidadSkins += 1
end
prueba.igual(cantidadSkins, #ConfiguracionTienda.Orden, "el orden lista todas las skins")
-- Nada de Robux ni cajas sorpresa en la configuración.
for clave in C do
	local minuscula = string.lower(clave)
	prueba.comprobar(not string.find(minuscula, "robux") and not string.find(minuscula, "caja") and not string.find(minuscula, "producto"),
		"la tienda no debe tener " .. clave)
end

-- ── Normalizar ──
local nuevos = ReglasTienda.normalizar(nil, C)
prueba.igual(nuevos.Monedas, 0, "jugador nuevo sin monedas")
prueba.igual(nuevos.SkinEquipada, nil, "jugador nuevo sin skin")
local roto = ReglasTienda.normalizar({
	Monedas = -50,
	Skins = { Dorada = true, Inventada = true, Menta = "sí", [3] = true },
	SkinEquipada = "Menta",
}, C)
prueba.igual(roto.Monedas, 0, "monedas negativas → 0")
prueba.igual(roto.Skins.Dorada, true, "skin válida se conserva")
prueba.igual(roto.Skins.Inventada, nil, "skin inexistente se borra")
prueba.igual(roto.Skins.Menta, nil, "valor raro se borra")
prueba.igual(roto.SkinEquipada, nil, "equipada sin tenerla → ninguna")
prueba.igual(ReglasTienda.normalizar({ Monedas = 0 / 0 }, C).Monedas, 0, "NaN → 0")
prueba.igual(ReglasTienda.normalizar({ Monedas = 1e12 }, C).Monedas, C.MaximoMonedas, "tope de monedas")
prueba.igual(ReglasTienda.normalizar({ Monedas = 12.9 }, C).Monedas, 12, "monedas enteras")
prueba.igual(ReglasTienda.normalizar("basura", C).Monedas, 0, "texto en vez de tabla")
local bien = ReglasTienda.normalizar({ Monedas = 300, Skins = { Menta = true }, SkinEquipada = "Menta" }, C)
prueba.igual(bien.SkinEquipada, "Menta", "datos buenos se conservan")
prueba.igual(bien.Monedas, 300, "monedas buenas se conservan")

-- ── Comprar y equipar ──
local d = ReglasTienda.sumar(ReglasTienda.nuevos(C), 120, C)
local _, motivo = ReglasTienda.comprar(d, "Dorada", C)
prueba.igual(motivo, "Te faltan monedas", "no alcanza")
_, motivo = ReglasTienda.comprar(d, "Inventada", C)
prueba.igual(motivo, "Esa skin no existe", "skin inexistente")
local d2 = ReglasTienda.comprar(d, "Nieve", C)
prueba.comprobar(d2 ~= nil, "compra válida")
if d2 ~= nil then
	prueba.igual(d2.Monedas, 120 - C.Skins.Nieve.Precio, "descuenta el precio")
	prueba.igual(d2.Skins.Nieve, true, "queda comprada")
	prueba.igual(d.Monedas, 120, "los datos originales no cambian")
	prueba.igual(d.Skins.Nieve, nil, "los datos originales no cambian (skins)")
	_, motivo = ReglasTienda.comprar(d2, "Nieve", C)
	prueba.igual(motivo, "Ya la tienes", "no se compra dos veces")
	local d3 = ReglasTienda.equipar(d2, "Nieve")
	prueba.igual(d3 and d3.SkinEquipada, "Nieve", "equipar una propia")
	_, motivo = ReglasTienda.equipar(d2, "Dorada")
	prueba.igual(motivo, "No tienes esa skin", "no se equipa una ajena")
	local d4 = ReglasTienda.equipar(d2, nil)
	prueba.igual(d4 and d4.SkinEquipada, nil, "sacarse la skin")
end
prueba.igual(ReglasTienda.sumar(d, -500, C).Monedas, 120, "sumar negativo no resta")
prueba.igual(ReglasTienda.sumar(d, 1e9, C).Monedas, C.MaximoMonedas, "sumar respeta el tope")

-- ── Reintentos ──
local esperas: { number } = {}
local function esperar(segundos: number)
	table.insert(esperas, segundos)
end
local fallos = 2
local ok, valor = ReglasTienda.conReintentos(function()
	if fallos > 0 then
		fallos -= 1
		return false, nil
	end
	return true, "listo"
end, C.Intentos, esperar, C)
prueba.comprobar(ok and valor == "listo", "sale bien al tercer intento")
prueba.igual(#esperas, 2, "esperó dos veces")
prueba.comprobar(esperas[2] == esperas[1] * 2, "la espera se duplica")
esperas = {}
local ok2 = ReglasTienda.conReintentos(function()
	return false, nil
end, C.Intentos, esperar, C)
prueba.igual(ok2, false, "si siempre falla, avisa que falló")
prueba.igual(#esperas, C.Intentos - 1, "no espera después del último intento")
for _, espera in esperas do
	prueba.comprobar(espera <= C.EsperaMaxima, "espera sin pasar del máximo")
end
prueba.igual(ReglasTienda.esperaReintento(100, C), C.EsperaMaxima, "tope de espera")

-- ── Ayudas vistas ──
local validas = { "Practica", "Globo" }
local limpias = ReglasTienda.normalizarAyudas({ Practica = true, Globo = "si", Inventada = true, [1] = true }, validas)
prueba.comprobar(limpias.Practica == true, "ayuda válida se conserva")
prueba.comprobar(limpias.Globo == nil, "solo vale true")
prueba.comprobar((limpias :: any).Inventada == nil, "clave inventada se descarta")
prueba.igual(next(ReglasTienda.normalizarAyudas("roto", validas)), nil, "ayudas rotas quedan vacías")
local base = ReglasTienda.normalizar({ Monedas = 50 }, C)
local conAyuda = ReglasTienda.marcarAyuda(base, "Globo", validas)
prueba.comprobar(conAyuda ~= nil and (conAyuda.Ayudas :: any).Globo == true, "marca la ayuda")
prueba.comprobar(base.Ayudas == nil, "no cambia los datos originales")
prueba.igual(conAyuda and conAyuda.Monedas, 50, "las monedas siguen igual")
prueba.igual(ReglasTienda.marcarAyuda(conAyuda :: any, "Globo", validas), nil, "ya vista: nada que cambiar")
prueba.igual(ReglasTienda.marcarAyuda(base, "Inventada", validas), nil, "clave que no existe")
prueba.igual(ReglasTienda.marcarAyuda(base, 5, validas), nil, "clave que no es texto")
local sumados = ReglasTienda.sumar(conAyuda :: any, 10, C)
prueba.comprobar((sumados.Ayudas :: any).Globo == true, "las ayudas pasan a la copia al sumar monedas")

-- ── Opción "Manejo" ──
prueba.igual(ReglasTienda.normalizarManejo("Flechas"), "Flechas", "Flechas se guarda")
prueba.igual(ReglasTienda.normalizarManejo("WASD"), nil, "WASD es la de siempre: no ocupa lugar")
prueba.igual(ReglasTienda.normalizarManejo({}), nil, "algo roto: la de siempre")
local conFlechas = ReglasTienda.elegirManejo(base, "Flechas")
prueba.igual(conFlechas and conFlechas.Manejo, "Flechas", "elige Flechas")
prueba.igual(base.Manejo, nil, "no cambia los datos originales")
prueba.igual(ReglasTienda.elegirManejo(conFlechas :: any, "Flechas"), nil, "la misma: nada que cambiar")
prueba.igual(ReglasTienda.elegirManejo(base, "Volante"), nil, "una opción que no existe se ignora")
local deVuelta = ReglasTienda.elegirManejo(conFlechas :: any, "WASD")
prueba.comprobar(deVuelta ~= nil and deVuelta.Manejo == nil, "vuelve a WASD")
prueba.igual(ReglasTienda.sumar(conFlechas :: any, 5, C).Manejo, "Flechas", "la opción pasa a la copia al sumar monedas")

-- ── Opción "Velocímetro" ──
-- Los datos viejos no tienen el campo: empiezan con Herradura (nil).
prueba.igual(base.Velocimetro, nil, "datos sin el campo: Herradura")
prueba.igual(ReglasTienda.normalizarVelocimetro(nil), nil, "sin guardar: Herradura")
prueba.igual(ReglasTienda.normalizarVelocimetro("Tajada"), "Tajada", "Tajada se guarda")
prueba.igual(ReglasTienda.normalizarVelocimetro("Herradura"), nil, "Herradura es la de siempre: no ocupa lugar")
prueba.igual(ReglasTienda.normalizarVelocimetro(42), nil, "algo roto: Herradura")
local conTajada = ReglasTienda.elegirVelocimetro(base, "Tajada")
prueba.igual(conTajada and conTajada.Velocimetro, "Tajada", "elige Tajada")
prueba.igual(base.Velocimetro, nil, "no cambia los datos originales")
prueba.igual(ReglasTienda.elegirVelocimetro(conTajada :: any, "Tajada"), nil, "la misma: nada que cambiar")
prueba.igual(ReglasTienda.elegirVelocimetro(base, "Reloj"), nil, "una opción que no existe se ignora")
local deVueltaH = ReglasTienda.elegirVelocimetro(conTajada :: any, "Herradura")
prueba.comprobar(deVueltaH ~= nil and deVueltaH.Velocimetro == nil, "vuelve a Herradura")
prueba.igual(ReglasTienda.sumar(conTajada :: any, 5, C).Velocimetro, "Tajada", "la opción pasa a la copia al sumar monedas")

prueba.terminar()
