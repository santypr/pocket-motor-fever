# Tasks: Pocket Motor Fever · MVP sin conexión

[Especificación](spec.md) · [Plan](plan.md) · [Modelo](data-model.md) · [Validación](quickstart.md) · [Reglas originales](../../docs/ESPECIFICACION-SLOT.md)

Rutas desde la raíz. `[P]` indica trabajo simultáneo dentro del grupo indicado al final. Registrar cada caso automático en el runner y comprobar que falla por la conducta ausente antes de implementarla. No marcar verificaciones físicas por haber compilado.

## Phase 1: Setup · H0

- [X] T001 Fijar en `tools/toolchain.lock.json` Godot 4 estándar estable y plantillas del mismo parche por sistema, URLs oficiales y SHA-256 contrastados, JDK 17, paquetes Android SDK/build-tools/platform-tools, Xcode e imagen macOS compatibles; rechazar referencias flotantes.
- [X] T002 Crear `project.godot` en Compatibility a 120 Hz y excluir en `.gitignore` caché, salidas y credenciales, conservando configuración, presets y UIDs; importar en limpio sin crear un menú.
- [X] T003 Crear `tests/run.gd` como SceneTree sin plugins con registro de casos, diagnóstico explícito y salida 1 al primer fallo o 0 al completar; comprobar ambos códigos con un fallo controlado.

## Phase 2: Foundational · H0, primera entrega

- [X] T004 Escribir en `tests/unit/test_straight.gd` los vectores de M01 serie desde cero: pulsado (40000 µm/s, avance 333 µm), suelto (15000, avance 125) y 500 ticks sueltos desde reposo sin movimiento; demostrar el fallo inicial.
- [X] T005 Definir en `src/sim/input_frame.gd` tick y potencia binaria y en `src/sim/race_state.gd` velocidad y distancia enteras de 64 bits: «No negativo, avance solo confirmado, sin cámara ni reloj civil».
- [X] T006 Implementar en `src/sim/race_sim.gd` solo el paso de recta de `sim1` con aceleración, punta, retención y divisiones truncadas del [contrato](contracts/race.md); sin nodos de vista.
- [ ] T007 Ejecutar importación y `tests/run.gd` desde clon limpio, documentar comandos y salidas de T004 en `docs/qa/h0.md` y verificar correspondencia con el lock.

**Corte H0**: detener la primera entrega aquí. La recta es comprobable sin gráficos.

## Phase 3: User Story 1 · Entender el gatillo (P1, H1 y comienzo de H2)

**Objetivo RF-01/05/10**: aprender con Brisa sin dirección asistida. **Prueba independiente**: en P01 repetir la misma curva a fondo y levantando, recuperar y volver a intentar sin garaje. Comparar el derrape en ambos sentidos con SC-06.

- [X] T008 [P] [US1] Probar en `tests/unit/test_track.gd` segmentos inválidos, discontinuidad, cierre, suma, referencias, límites y puertas desordenadas, incluida una curva más corta que un avance.
- [X] T009 [P] [US1] Probar en `tests/unit/test_deslot.gd` 2 y 2,01 m/s en radio 0,50 m con agarre 8 m/s², curva cruzada en un tick, salida sobre meta, control previo válido, resto de vuelta, 120 ticks inmóviles y rearme.
- [X] T010 [US1] Crear `src/content/track_spec.gd` y `src/content/validator.gd` con «Longitud positiva, suma exacta por guía, continuidad, cierre cuando proceda, radio 0 en recta o 0,10–100 m en curva; asfalto 1000, tierra 800». Rechazar errores con causa antes de salir.
- [X] T011 [US1] Implementar en `src/content/car_spec.gd` «Magnitudes positivas; punta ≤5 m/s, agarre ≤20 m/s²» y cargar `data/cars/M01.tres` y `data/tracks/P01.tres` según §2 con dos guías medidas y retornos amplios. **Pendiente:** los radios actuales son hipótesis de prototipo, no mediciones físicas.
- [X] T012 [US1] Extender `src/sim/race_sim.gd` para recorrer todos los subtramos, aplicar umbral estricto y orden salida/control/meta, conservar último punto seguro, esperar y rearmar. Emitir instantáneas y eventos sin duplicar vueltas.
- [X] T013 [US1] Registrar en `tests/fixtures/p01_inputs.json` dos entradas equivalentes hasta la aproximación y probar en `tests/unit/test_replay.gd` salida frente a paso limpio, igualdad por tick a 30/60/120 FPS y primer desvío identificable.
- [X] T014 [US1] Implementar en `tests/fixtures/trace_runner.gd` reproducción cuantizada y hash canónico por tick según [carrera](contracts/race.md); ejecutar T008–T013 sin ventana antes de iniciar H2.
- [X] T015 [P] [US1] Probar en `tests/unit/test_trigger.gd` arrastre fuera, cancelación, dedo ajeno, pérdida de foco, espacio, entradas coincidentes y ausencia de propietario.
- [ ] T016 [P] [US1] Configurar en `export_presets.cfg` Android debug e iOS Export Project Only con esquema Slot, sin secretos; verificar exportaciones según §7 y separar firma de instalación. **Verificado parcialmente:** APK debug firmado y Xcode project/esquema Slot generados; falta compilar Xcode en macOS.
- [X] T017 [US1] Implementar `src/platform/trigger.gd` y acción throttle en `project.godot` con captura por índice, liberación global, limpieza en pausa, entrada equivalente de teclado y último cambio por tick.
- [X] T018 [US1] Conectar `scenes/race/prototype.tscn` como escena inicial y `scenes/race/board.gd` a P01 con tablero fijo, interpolación visual, gatillo, señal previa, consejo inicial, «Vuelve a pulsar» y reinicio; registrar procedencia en `assets/credits.md`.

**Ampliación RF-10 · antes de T019** (se conservan los identificadores y las verificaciones anteriores de `sim1`):

- [ ] T051 [P] [US1] Probar en `tests/unit/test_track.gd` ausencia de sentido, valores inválidos y desacuerdo con el radio. Preparar en `tests/fixtures/drift_track.gd` curvas espejo, una contracurva directa y rectas de recuperación según [validación](quickstart.md).
- [X] T052 [P] [US1] Registrar en `tests/run.gd` los casos de `tests/unit/test_drift.gd`: vectores de ±6° y ±24°, respuesta a radio y superficie, recuperación al levantar, paso por cero, pausa, reinicio, curva corta y salida inmediata a 2,01 m/s. Conservar en `tests/unit/test_replay.gd` una referencia de avance, tiempos y eventos de `sim1` antes del cambio.
- [X] T053 [US1] En `src/content/track_spec.gd`, `src/content/validator.gd`, `src/content/catalog.gd`, `data/tracks/P01.tres` y pistas de `tests/unit/`, aplicar «`turn` obligatorio: 0 en recta, −1 en curva izquierda, +1 en derecha según el sentido de marcha». Revisar ambas guías y rechazar incoherencias antes de correr.
- [X] T054 [US1] Añadir a `src/sim/race_state.gd` y las instantáneas de `src/sim/race_sim.gd` «`drift_mdeg` entero entre −24000 y +24000, positivo a la derecha; cero al iniciar, reiniciar o salir de guía». Aplicar una vez por tick la regla de [sim2](contracts/race.md) sin cambiar el avance ni el orden de eventos.
- [X] T055 [P] [US1] Incluir el ángulo en `tests/fixtures/trace_runner.gd` y verificar en `tests/unit/test_replay.gd` igualdad por tick a 30/60/120 FPS y ausencia de cambios deportivos respecto a T052.
- [ ] T056 [P] [US1] En `scenes/race/board.gd` alinear trazado, distancia y tangente por guía, dibujar ambos coches con pivote delantero e interpolar el ángulo sin saltos al cerrar vuelta ni arrastre tras reinicio. Permitir reproducir la pista de T051 en `tests/fixtures/drift_preview.gd` sin añadirla al catálogo. Usar `sim2` en la clave de marca sin sobrescribir `sim1`.
- [ ] T057 [US1] Medir SC-06 en móvil y tablet según `specs/001-slot-offline/quickstart.md` y documentar en `docs/qa/prototype.md` las cuatro pasadas por equipo, recuperación ≤0,2 s, pausa y movimiento reducido. Corregir si el pivote abandona la ranura o no se distingue la pasada rápida.

- [ ] T019 [US1] Probar en móvil y tablet la curva, gesto, recuperación y legibilidad de US1 sin instrucciones orales; registrar evidencia anónima en `docs/qa/prototype.md`. Corregir y repetir si no se entiende antes de ampliar el catálogo. **Verificado parcialmente:** smoke visual en AVD de teléfono y tablet; permanece abierta hasta validar gesto, curva, recuperación y comprensión en dispositivos/personas reales.

## Phase 4: User Story 2 · Crono accesible (P1, H2)

**Objetivo RF-02/03/04/06/08**: sesión individual completa. **Prueba independiente**: completar y repetir nueve cronos en modo avión, sin rival ni guardado previo.

- [ ] T020 [P] [US2] Probar en `tests/unit/test_session.gd` cuenta atrás 360, pulsación nueva, pausa, foco, deuda de 24 frente a 25 ticks, suspensión cinco minutos, límite exacto, DNF y regularidad 9/10/11 → 2 s.
- [ ] T021 [P] [US2] Probar en `tests/unit/test_catalog.gd` IDs repetidos, referencia rota, nueve cruces, escalado entero de suave sin alterar agarre, guías, parciales y rechazo de una prueba inválida.
- [ ] T022 [US2] Crear `src/content/event_spec.gd` y `src/content/catalog.gd`: «P01/P03 tres vueltas; P02 una pasada. P03 empieza en 1200 ticks/vuelta. Límite por manga 21 600 ticks». Aplicar a suave «aceleración ×850/1000 y punta ×950/1000» con truncado.
- [ ] T023 [US2] Añadir `data/cars/R01.tres`, `data/cars/G01.tres`, `data/tracks/P02.tres`, `data/tracks/P03.tres` y `data/events/P01.tres`, `data/events/P02.tres`, `data/events/P03.tres` según §2: «P01 y P03 cerradas con dos guías medidas por separado; P02 abierta con una guía, dos controles y meta distinta». Incluir tierra y horquillas.
- [ ] T024 [US2] Definir `src/sim/run_config.gd` y `src/sim/run_result.gd` según el modelo: configuración «Inmutable al salir; validar IDs únicos, referencias, topes antes de multiplicar, superficies y orden de puertas antes de habilitar la salida». Incluir FIN/DNF, tiempos, salidas y elegibilidad.
- [ ] T025 [US2] Implementar `src/sim/session.gd` y `src/platform/tick_driver.gd`: un solo planificador, cuenta atrás, pausa, suspensión, práctica irreversible por interrupción, deuda >24 y llegada antes del límite; excluir espera previa y pausa del reloj.
- [ ] T026 [US2] Resolver en `src/sim/scoring.gd` tiempo y desviación por vuelta en ticks, DNF y empate exacto; validar con trazas de los tres coches en `tests/fixtures/p03_reference.json` que la referencia se alcanza sin salirse o revisar la prueba.
- [ ] T027 [US2] Crear `scenes/menu/main.tscn` como inicio con selección libre, ajustes efectivos, carril A en Crono, preferencias de sesión, diagnóstico de datos y previa; enlazar `scenes/results/results.tscn` con tiempo truncado, desviación, salidas y botones de repetición y cambio.
- [ ] T028 [US2] Reutilizar el tablero en `scenes/race/race.tscn` y añadir `scenes/race/rally_camera.gd` con seguimiento anticipado, parciales, progreso y giro fijo. En movimiento reducido evitar rotación, zoom, sacudidas y destellos.
- [ ] T029 [US2] Aplicar [interfaz](contracts/ui.md) en `scenes/race/hud.gd` y `scenes/menu/accessibility.gd` a toda la sesión: español, manos, pausa, iconos y texto, contraste ≥4,5:1, foco, etiquetas, vibración y sonido opcionales, 48 dp/44 pt y gatillo ≥25 %.
- [ ] T030 [US2] Registrar en `docs/qa/crono.md` nueve cronos y reintentos, ambas manos, muesca, texto al 150 %, 4:3 y 20:9, pruebas sin sonido/color distintivo/vibración y selección y repetición con VoiceOver y TalkBack.

## Phase 5: User Story 3 · Rival y Copa Mesa de Tres (P2, H3)

**Objetivo RF-07/08**: competencia justa. **Prueba independiente**: disputar cada duelo y resolver una copa con resultados prefijados en memoria.

- [ ] T031 [P] [US3] Probar en `tests/unit/test_duel.gd` controladores intercambiados, ambas mangas obligatorias, mismos límites y rearme, igualdad del ángulo por tick a iguales entradas y guía (RF-10), y revelación de parciales en la misma guía de P02.
- [ ] T032 [P] [US3] Probar en `tests/unit/test_cup.gd` victoria, empate, DNF simple y doble, desempate por victorias, 6–6 compartido, pausa, abandono, salida confirmada y cancelación.
- [ ] T033 [US3] Implementar `src/sim/ai_driver.gd` con decisión cada seis ticks, frenada anticipada, 90 % del límite, histéresis del 3 % y ritmo de regularidad, sin azar ni entrada distinta del gatillo.
- [ ] T034 [US3] Orquestar `src/sim/duel.gd`: «En dos mangas el resultado requiere ambas y cualquier DNF invalida el agregado». Invertir guías, conservar coche y ajuste, precomputar rally sin tráfico y congelar a ambos al pausar.
- [ ] T035 [US3] Crear `src/sim/cup_state.gd` con orden P01/M01 → P02/R01 → P03/G01 en serie, puntos 3/2/1/0, victorias, título compartido y abandonos. «Solo consolidar pruebas completas». Asignar identidad estable por prueba e instancia de copa.
- [ ] T036 [US3] Integrar Contra máquina y Copa en `scenes/menu/main.tscn`, `scenes/race/hud.gd` y `scenes/results/results.tscn`: parciales autorizados, mangas, puntos, título y dos confirmaciones separadas; comprobar US3 sin persistencia.

## Phase 6: User Story 4 · Progreso recuperable (P2, H4)

**Objetivo RF-06/08/09**: recuperar sin duplicar. **Prueba independiente**: abrir perfil preparado, interrumpir una prueba, reintentar guardado y verificar puntos y marcas tras reapertura.

- [ ] T037 [P] [US4] Simular en `tests/unit/test_profile_store.gd` cortes en cada fase, disco lleno, carga dañada, ambas ranuras ilegibles, generación previa, migración y versión futura.
- [ ] T038 [P] [US4] Probar en `tests/unit/test_progress.gd` claves incompatibles, empate, práctica, duelo, abandono, copa pausada, reintento del mismo evento y cierre a media manga.
- [ ] T039 [US4] Definir en `src/sim/profile.gd` preferencias, históricas, copa y clave completa del [perfil](contracts/profile.md). «Un perfil local, sin identidad personal». «Solo FIN competitivo en Crono opta a marca». Conservar la traza previa en empate.
- [X] T040 [US4] Implementar en `src/platform/profile_store.gd` archivos inyectables en `user://slot/`, ranuras A/B, versión, generación, preparación, cierre, relectura, comprobación de tamaño/tipos/rangos/SHA-256 y sustitución solo de la inactiva.
- [ ] T041 [US4] Resolver en `src/platform/profile_store.gd` arranque, recuperación avisada, copias de rescate, migración por generación nueva y sesión sin escritura ante versión futura.
- [ ] T042 [US4] Coordinar en `src/platform/progress.gd` confirmación de ajustes y resultados finales: puntos, victorias, índice e ID juntos, sin duplicados al reintentar. Reiniciar la prueba no consolidada desde su primera manga.
- [ ] T043 [US4] Conectar `scenes/menu/main.tscn` y `scenes/results/results.tscn` a preferencias, continuación, empate, recuperación y «Resultado aún no guardado» con reintento; verificar reapertura offline sin escrituras directas de escenas.

## Phase 7: Polish & Cross-Cutting Concerns · H5

- [ ] T044 [P] Completar y validar en `.github/workflows/ci.yml` la puerta obligatoria de cada PR: hashes, importación, runner con timeout en Linux/macOS, comparación de trazas, APK debug y compilación Xcode sin firma; adjuntar logs y artefactos internos, bloquear fallos y no publicar.
- [ ] T045 [P] Preparar `docs/qa/matrix.md` con RF-01–10, QA-01–05, SC-06 de T057, commit, reglas, modelos físicos, SO, método e intentos según [guía](quickstart.md); revisar procedencia en `assets/credits.md`, nombres, dependencias, permisos y ausencia de red y secretos.
- [ ] T046 Ejecutar QA-01/03 con `tests/fixtures/trace_runner.gd`: comparar 10 000 ticks a 30/60/120 FPS en Linux, Android y Apple y 20 repeticiones por circuito y coche, igualdad de puntos y salidas, más rally. Enlazar hashes y primera divergencia si existe en `docs/qa/matrix.md`.
- [ ] T047 Medir QA-02 en `docs/qa/performance.md`: 10 minutos por vista y equipo, frecuencia y temperatura, p95 ≤20 ms a 60 FPS y vídeo de 50 toques con p95 ≤100 ms.
- [ ] T048 Ejecutar QA-04 desde instalación limpia en teléfono y tablet, nueve cronos y copa en modo avión, llamada, suspensión, límites y fallos de guardado. Registrar en `docs/qa/recovery.md` cero marcas inválidas y duplicados o bloquear.
- [ ] T049 Ejecutar QA-05 y SC-05 en dispositivos reales; registrar en `docs/qa/learning.md` observaciones anónimas con consentimiento, sin guía oral, ≥4 de 5 completan y explican P01 en tres intentos. Verificar lectores, contraste y movimiento reducido.
- [ ] T050 Vincular resultados en `docs/qa/matrix.md` y revisar builds firmadas de prueba en rama protegida. Bloquear el candidato ante falta de evidencia, fallo de umbral, cierre, pérdida, gesto atascado o injusticia; documentar pasos de reproducción sin datos personales.

## Dependencies & Execution Order

```text
T001–T003 → T004–T007 (H0)
  → US1: T008–T014 → T051/T052 → T053 → T054 → T055 (H1)
         T014 → T015–T018; T018 + T054 → T056
         T055 + T056 → T057 → T019 (prototipo)
  → US2: T020–T030 (H2)
  → US3: T031–T036 (H3)
  → US4: T037–T043 (H4)
  → T044–T045 → T046–T049 → T050 (H5)
```

US2 requiere el gesto validado, US3 usa reglas y recorridos de US2 y US4 integra la identidad de prueba de US3. Los casos aislados pueden emplear datos preparados sin repetir manualmente las historias anteriores.

## Parallel Examples

| Grupo | Tareas simultáneas | Condición de inicio |
| --- | --- | --- |
| US1 | T008 con T009; T015 con T016 | H0; después de T014, respectivamente |
| US1 · RF-10 | T051 con T052; T055 con T056 | Tras T014; tras T054 y T018, respectivamente. T057 requiere T055 y T056. |
| US2 | T020 con T021 | Prototipo aceptado |
| US3 | T031 con T032 | Crono verificado |
| US4 | T037 con T038 | Contrato de resultados de copa disponible |
| H5 | T044 con T045 | Recuperación validada |

Los casos paralelos viven en archivos distintos; integrar el registro del runner en serie si no hay descubrimiento automático.

## Implementation Strategy

Entregar H0 aislado; después validar US1 en hardware antes de producir más contenido. Cerrar cada historia con su prueba independiente. El MVP 1.0 requiere las cuatro historias y H5, no solo el prototipo. No iniciar funcionalidades posteriores.
