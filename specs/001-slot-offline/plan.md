# Implementation Plan: Pocket Motor Fever · MVP sin conexión

**Branch**: `main` · **Feature**: `001-slot-offline` · **Date**: 2026-12-16 · [Spec](spec.md)

## Summary

Validar el gesto antes de ampliar contenido. Construir primero una simulación sin ventana, conectarla a una sesión táctil mínima y solo después incorporar las nueve combinaciones, competición y recuperación. El primer cambio implementable termina en H0, no en una interfaz parcial del MVP.

## Technical Context

| Área | Elección |
| --- | --- |
| Motor y lenguaje | Godot 4.x estable estándar, GDScript tipado, Compatibility. H0 fija parche, plantillas, hashes, JDK 17, Android SDK, Xcode e imagen macOS en `tools/toolchain.lock.json`. |
| Plataformas | Juego móvil 2D horizontal para Android e iOS/iPadOS. Linux y macOS para pruebas y exportaciones. |
| Alcance | Un perfil local, un humano y como máximo una IA; tres coches, tres pistas, dos ajustes libres, tres modos. Sin backend ni dependencias de red en ejecución. |
| Persistencia | `user://slot/`, ranuras A/B con SHA-256, migración por nueva generación. |
| Pruebas | SceneTree sin plugins, casos reproducibles antes del código, trazas canónicas, fallos de escritura inyectados y matriz física. |
| Presupuesto | 120 ticks/s, render objetivo 60 FPS, p95 de cuadro ≤20 ms y de toque ≤100 ms. Nunca sacrificar ticks para ocultar retrasos. |

## Constitution Check

Revisión de [constitución 1.0.0](../../.specify/memory/constitution.md) antes y después del diseño. «Conforme» se refiere al diseño, no al cumplimiento medido.

| Principio | Antes: condición de entrada | Después: decisión conforme y evidencia exigida |
| --- | --- | --- |
| I | Sin dirección ni asistencia | US1 bloquea expansión hasta probar la misma curva a fondo y levantando en ambos formatos. |
| II | Solo el dominio altera la carrera | `RaceSim` consume entradas cuantizadas; QA-01 compara estados por tick. |
| III | Sin privilegios ni mezcla de marcas | Mismo contrato humano/IA, agregación deportiva y claves versionadas; QA-03/04. |
| IV | Uso a una mano y señales redundantes | Contrato táctil y de vistas; controles, latencia y comprensión en QA-02/05. |
| V | Sin red ni pérdida silenciosa | Confirmación A/B idempotente; cortes, corrupción y reapertura en QA-04. |

## Project Structure

### Documentation (this feature)

[Decisiones](research.md) → [modelo](data-model.md) y contratos de [carrera](contracts/race.md), [interfaz](contracts/ui.md) y [perfil](contracts/profile.md) → [validación](quickstart.md) y [tareas](tasks.md). [Control de calidad documental](checklists/requirements.md).

### Source Code (repository root)

Estructura prevista, no creada por este plan:

```text
project.godot, export_presets.cfg     configuración y presets sin firma
tools/toolchain.lock.json             binarios y dependencias fijados
src/sim/                              paso, sesiones, IA, clasificación y copa
src/content/ + data/{cars,tracks,events}/   validación y recursos versionados
src/platform/                         tacto, foco, tiempo, vibración, archivos
scenes/{menu,race,results}/           presentación y navegación
assets/                               recursos originales con procedencia
tests/{run.gd,unit,fixtures}/         runner, casos, trazas y perfiles
.github/workflows/ci.yml              validación Linux/macOS y exportaciones
```

Un solo proyecto. Las escenas entregan intenciones y dibujan instantáneas; nunca deciden metas, puntos ni escrituras. Un coordinador de sesión solicita el guardado de resultados finales, no de pantallas.

## RF-10 · Guía delantera y derrape trasero

1. **H1, dominio.** Añadir sentido a cada tramo de cada guía y validar su coherencia con el radio. En `sim2`, calcular el ángulo firmado a 120 Hz con la demanda lateral relativa al agarre. Aplicar el [contrato de carrera](contracts/race.md) a ambos participantes. Comparar con `sim1` el avance, tiempos y eventos para las mismas entradas; versionar trazas y separar las marcas.
2. **H2, tablero.** Hacer coincidir los tramos dibujados con las distancias y giros del catálogo. Muestrear posición y tangente de la misma guía a la distancia interpolada, también al cerrar vuelta. Dibujar el coche en coordenadas locales con origen entre las ruedas delanteras, morro hacia delante y eje trasero detrás. Sumar el ángulo interpolado a la tangente, no rotar alrededor del centro de la imagen. No interpolar a través de una recolocación o reinicio.
3. **Aceptación.** Probar primero Brisa en P01 y una «S» de prueba sin ampliar el catálogo. Verificar SC-06 antes de T019; conservar el aviso de curva y la orientación del coche con movimiento reducido, sin girar la cámara. Repetir con ambos carriles y la IA en H3.

## Secuencia y criterios de paso

La CI es una puerta obligatoria desde el primer cambio: cada PR ejecuta las
pruebas y verificaciones disponibles en Linux y macOS. El hito H5 consolida la
evidencia de dispositivos, exportaciones y métricas para el candidato; no
pospone la automatización ni permite integrar cambios con comprobaciones rojas.

| Hito | Incremento | No avanzar hasta… |
| --- | --- | --- |
| H0 | Entorno, runner y recta | Importación limpia y vectores exactos pulsado, suelto y reposo. Sin arte ni menú. |
| H1 | Segmentos, curvas, derrape y puertas | Superar igualdad, cruce corto, contracurva, recuperación, meta, espera y reproducción del ángulo a distintas tasas. |
| H2 | Primero prototipo táctil US1; después Crono US2 | Validar comprensión de P01 antes del garaje. Completar nueve cronos y comprobar accesibilidad en dispositivo. |
| H3 | Duelo y copa US3 | Igualdad por carril, parciales de rally, DNF y título compartido verificados. |
| H4 | Perfil y recuperación US4 | Reinicios y errores sin puntos dobles ni récords inválidos. |
| H5 | Candidato | Vincular RF-01–10 y QA-01–05 a resultados reales. Bloquear ante divergencia, fallo de exportación, cierre, pérdida de progreso, control atascado o injusticia. |

## Complexity Tracking

Sin excepciones constitucionales. Los cambios que alteren la competición requieren revisión de reglas o contenido y aislamiento de marcas antes de la entrega.
