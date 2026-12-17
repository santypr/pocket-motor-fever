# Modelo de dominio y validación

Identificadores estables, nunca nombres traducidos. Magnitudes enteras de 64 bits: distancias y radios en µm, velocidades en µm/s, aceleraciones y agarre en µm/s², tiempo en ticks. Los datos iniciales de [§2](../../docs/ESPECIFICACION-SLOT.md) son ajustables con revisión, no mediciones.

| Entidad | Datos y relaciones | Invariantes |
| --- | --- | --- |
| `CarSpec` | `car_id`, familia, nombre, punta, aceleración, retención, agarre, ajustes | M01/R01/G01. Magnitudes positivas; punta ≤5 m/s, agarre ≤20 m/s². `suave` trunca aceleración ×850/1000 y punta ×950/1000. |
| `TrackSpec` | `track_id`, `track_rev`, vista, carriles ordenados con longitud y segmentos | P01 y P03 cerradas con dos guías medidas por separado; P02 abierta con una guía, dos controles y meta distinta. Objetivos de desarrollo 12/24/15 m respectivamente. |
| `Segment` | longitud, radio, `turn`, superficie, puerta opcional | Longitud positiva, suma exacta por guía, continuidad, cierre cuando proceda, radio 0 en recta o 0,10–100 m en curva; asfalto 1000, tierra 800. `turn` obligatorio: 0 en recta, −1 en curva izquierda, +1 en derecha según el sentido de marcha. |
| `EventSpec` | `event_id` versionado, pista y revisión, vueltas, objetivo, referencia, límite | P01/P03 tres vueltas; P02 una pasada. P03 empieza en 1200 ticks/vuelta. Límite por manga 21 600 ticks. |
| `RunConfig` | modo, prueba, pista y revisión, carril, coche, ajuste, `rules_id`, `balance_rev`, ayudas de conducción | Inmutable al salir; validar IDs únicos, referencias, topes antes de multiplicar, superficies y orden de puertas antes de habilitar la salida. Rechazar con causa. |
| `RaceState` | tick, distancia de la guía delantera, velocidad, `drift_mdeg`, siguiente puerta, vueltas, espera, rearme, elegibilidad | Distancia y velocidad no negativas, avance solo confirmado, sin cámara ni reloj civil. Un estado por participante. `drift_mdeg` entero entre −24000 y +24000, positivo a la derecha; cero al iniciar, reiniciar o salir de guía. |
| `RunResult` | `run_id`, configuración, FIN/DNF, competitivo, parciales, vueltas, tiempo, puntuación, salidas | Solo FIN competitivo en Crono opta a marca. En dos mangas el resultado requiere ambas y cualquier DNF invalida el agregado. |
| `CupState` | instancia de copa, índice siguiente, puntos y victorias por participante, identificadores de evento procesados, estado | Cada `event_instance_id` identifica una prueba de esa copa, no cada pulsación ni reintento. Solo consolidar pruebas completas. |
| `Profile` | preferencias, mejores marcas por clave, históricas, copa y metadatos de recuperación | Un perfil local, sin identidad personal. Ver [contrato de perfil](contracts/profile.md). |

## Transiciones

- Preparada → cuenta atrás (360 ticks) → en marcha → terminada o abandonada. Salida de guía es subestado de marcha. Al pausar se vuelve por cuenta atrás, no se reinicia el recorrido ni la elegibilidad.
- En marcha → pausa manual, foco perdido o deuda excesiva → práctica irreversible para ese intento. Una copa pausada conserva su puntuación deportiva.
- Copa activa → prueba en curso → confirmación → siguiente prueba o título. Cerrar sin confirmar reinicia la prueba pendiente completa. Abandonar prueba resuelve DNF; salir de copa la cierra sin título.
- Resultado provisional → confirmado o pendiente de reintento. La interfaz solo presenta éxito tras confirmación; ver [carrera](contracts/race.md).
