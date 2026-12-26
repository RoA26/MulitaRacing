# Decisiones tomadas sin consultar

Durante el trabajo autónomo (rama `trabajo-autonomo`, diciembre 2026) Aatenea pidió no
hacer preguntas y elegir la opción más simple. Aquí queda cada elección, para revisarla
y cambiarla si no convence.

## Herramientas

1. **luau-lsp en `rokit.toml`.** Estaba instalado en Rokit pero no en el proyecto, así
   que `luau-lsp` no arrancaba dentro de la carpeta. Se agregó la versión que ya estaba
   descargada (1.53.0), sin bajar otra.
2. **Tipos de Roblox descargados a `.herramientas/`** (ignorada por git). luau-lsp los
   necesita para entender `Players`, `Vector3`, etc. Se usan los de la etiqueta 1.53.0
   del repositorio de luau-lsp: los de la rama principal son más nuevos y esta versión
   no los entiende.
3. **`scripts/comprobar.sh`** hace las tres comprobaciones seguidas (luau-lsp, pruebas,
   `rojo build`) y se detiene en el primer error. Se corre con `bash scripts/comprobar.sh`
   desde Git Bash. `rojo build` escribe en `.herramientas/prueba.rbxlx`.
4. **`luau` en `rokit.toml`** (0.700.0, el que ya estaba instalado de forma global),
   para correr las pruebas fuera de Studio.

## Comprobación del galope

5. **La regla del galope se movió a `src/server/ReglasGalope.luau`.** Era la forma más
   simple de probarla fuera de Studio: una función que recibe el tiempo y los números
   y devuelve "Perfecto", "Debil" o "Perdido". ControlGalope la llama; su
   comportamiento no cambió.
6. **La prueba recibe los números reales como argumentos.** El programa `luau` no
   conoce `Vector3` ni `Color3`, así que no puede cargar `ConfiguracionMulita`.
   `comprobar.sh` saca los cuatro números del archivo con `grep` y se los pasa.

## Arreglos

7. **A1: `SeguimientoCarrera.empezar` recibe el mapa `participantes`** (jugador → lugar
   de parrilla) en vez de una lista. Filtrar la lista habría corrido los números de
   lugar y cada uno reaparecería en el lugar de otro.
8. **A2: el avance creíble entre dos posiciones se calcula con la velocidad tope
   (máxima + turbo perfecto) × 1,5 × segundos + 5 studs**, con un tope de 1 segundo.
   Reemplaza al número fijo `MaximoAvancePorCuadro` (25 studs). Los tres números nuevos
   están en `ConfiguracionCarrera` y son un punto de partida para ajustar probando.
