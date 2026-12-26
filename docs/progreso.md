# Progreso del trabajo autónomo

Rama: `trabajo-autonomo`. Sin push, sin preguntas, commits sin mencionar a Claude.
Antes de cada commit: `bash scripts/comprobar.sh` (luau-lsp + pruebas luau + rojo build).
Decisiones en `docs/decisiones.md`; pruebas para Studio en `docs/pruebas-studio.md`.
Nada está probado en Studio: solo comprobado con las herramientas de arriba.

Si la conversación se resume: releer `CLAUDE.md` y este archivo antes de seguir.

## Estado

| Fase | Estado | Etiqueta |
|------|--------|----------|
| Paso 0 — limpieza (B3, B6, B13, B14) | hecho | — |
| Fase 2 — carrera completa | hecho | fase-2 |
| Fase 3 — mulitas con IA | pendiente | fase-3 |
| Fase 4 — poderes | pendiente | fase-4 |
| Fase 5 — súper turbo | pendiente | fase-5 |
| Fase 6 — contenido (3 pistas, 4 mulitas) | pendiente | fase-6 |
| Fase 7 — monedas y skins | pendiente | fase-7 |
| Auditoría final | pendiente | — |

## Paso 0 — limpieza

Plan:
1. Infraestructura de pruebas: las pruebas cargan los módulos de configuración reales
   (con reemplazos de `Vector3`/`Color3`), un ayudante común y un bucle en
   `comprobar.sh` que corre todo `pruebas/*.prueba.luau`.
2. B3: límite de mensajes por segundo por jugador (cubeta de fichas, lógica pura con
   prueba) en todos los RemoteEvents de cliente → servidor.
3. B6: más de 8 jugadores: rotar quién corre (prioridad a quien esperó) con prueba;
   más lugares en el lobby.
4. B13: números sueltos a configuración.
5. B14: código repetido (nombres de fases y resultados compartidos, `turboActivo`,
   `ahora`, ayudantes de interfaz, muros, `Mulitas.buscar` → `ServicioMulitas.obtener`).

B5 (márgenes de velocidad) queda como está hasta que Aatenea pruebe con lag.

## Fase 2 — carrera completa

Comparación con la lista pedida (ya estaba todo hecho antes de este trabajo):
- Pista cerrada con curvas, rampa, bajada y 8 lugares de salida: sí (ConstruirPista).
- Checkpoints en orden, 3 vueltas, sin atajos: sí (SeguimientoCarrera; además el
  arreglo M2 contra cruzar por el aire).
- Lobby, cuenta 3-2-1, carrera, podio con tiempos y vuelta al lobby: sí (Partida,
  InterfazCarrera, PantallaFinal).
- Posiciones en vivo, vuelta, tiempo y velocímetro circular: sí.
- Reaparecer en el último checkpoint al caerse o atascarse: sí.

Lo que falta es separar la lógica pura y probarla. Plan:
1. `ReglasCarrera`: vueltas, siguiente checkpoint, avance creíble y orden de
   posiciones, con prueba. Incluye B8 (posiciones en las curvas: el avance se mide
   a lo largo del tramo entre checkpoints, no en línea recta). Hecho.
2. `ReglasEstamina`: recarga, cobro y si alcanza para galopar, con prueba. Hecho.
3. Pruebas para Studio con 1 y 3 jugadores; etiqueta `fase-2`. Hecho.
## Fase 3 — mulitas con IA (pendiente)
## Fase 4 — poderes (pendiente)
## Fase 5 — súper turbo (pendiente)
## Fase 6 — contenido (pendiente)
## Fase 7 — monedas (pendiente)

## Bloqueos

(ninguno por ahora)
