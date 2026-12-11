# Mulita Racing — reglas para Claude

Juego de carreras arcade en Roblox: mulitas (armadillos) que corren y se enrollan en bola
para rodar más rápido. Luau + Rojo. MVP en 12 semanas: 3 pistas, 4 mulitas, carreras de
hasta 8 jugadores con IA que llena lugares vacíos. Monetización solo cosmética.

El usuario está empezando a programar: Claude escribe el código, el usuario lo lee,
lo cuestiona y sugiere cambios.

## Cómo enseñar
- Explica siempre en español, como a alguien que empieza a programar.
- Trabaja en pasos chicos: un script o una función a la vez, y espera el OK del usuario
  antes de seguir.
- Después de escribir un script, da un resumen corto bloque por bloque. No hagas
  preguntas de comprobación: Aatenea pregunta cuando tiene dudas.
- Forma de trabajo: Aatenea propone la idea, Claude la programa y explica cómo quedó,
  y juntos la mejoran.
- Cada concepto nuevo de Roblox o Luau que aparezca, anótalo en `docs/aprendizaje.md`
  con una explicación corta.
- Cuando el usuario sugiera un cambio, di honestamente si es buena idea y por qué;
  luego aplícalo si sigue queriéndolo.

## Quién escribe los archivos de código
- Claude NO crea ni edita archivos de código del juego (`.luau` en `src/`).
- Claude muestra el código en el chat, bloque por bloque y explicado, y Aatenea lo
  transcribe en el archivo `.luau`.
- Cuando Aatenea diga "listo", Claude lee el archivo, lo revisa y señala los errores
  (qué está mal, por qué y cómo corregirlo), pero no lo corrige él mismo.
- Claude sí puede editar documentación y configuración del proyecto (`docs/`,
  `CLAUDE.md`, `default.project.json`, `.gitignore`, etc.).

## Cómo escribir código
- Luau con `--!strict` en la primera línea de cada script.
- Nombres de variables, funciones y módulos en español.
- Comentarios en español que expliquen el PORQUÉ, no solo el qué.
- Valores ajustables (velocidades, tiempos, precios…) en módulos de configuración,
  nunca sueltos dentro de la lógica.
- El servidor valida todo lo importante (vueltas, llegadas, monedas) para evitar
  trampas: nunca confiar en lo que diga el cliente.

## Estructura (Rojo, ver `default.project.json`)
- `src/server` → ServerScriptService.Servidor (solo corre en el servidor)
- `src/client` → StarterPlayer.StarterPlayerScripts.Cliente (corre en cada jugador)
- `src/shared` → ReplicatedStorage.Compartido (lo ven servidor y clientes)

## Herramientas
- Rojo se gestiona con Rokit (`rokit.toml`). Sincronizar con `rojo serve`.

## Git
- Nunca agregues líneas `Co-Authored-By` ni otras menciones a Claude en los mensajes
  de commit ni en los PR. Los commits son de Aatenea.
- Nunca hagas `git push` (ni `--force`). El push lo hace siempre Aatenea. Cuando haya
  algo listo para subir, avísale y dile qué comando ejecutar.
