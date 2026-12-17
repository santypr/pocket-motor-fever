# Slot de sobremesa · Especificación de desarrollo

**Para Santiago · Revisión 1.0 · 16 de diciembre de 2026**  
**Entrega:** diseño implementable, no un juego construido. **Objetivo:** que en una pantalla pequeña se entienda, sin leer un manual, por qué conviene soltar el gatillo antes de una curva. La destreza está en dosificar la potencia, no en dirigir el coche.

## 1. Qué queda decidido y qué se debe probar

| Estado | Acuerdo | Consecuencia para el primer lanzamiento |
|---|---|---|
| Decisión de producto | Slot clásico 2D para móviles y tablets, para todos los públicos. Gatillo binario; la guía fija el carril. | No hay volante, inclinación, cambio de carril, adelantamiento por contacto ni mecánicas de azar monetizado. Sí puede salirse el coche. |
| Decisión de producto | Crono y rival local controlado por la máquina. Tres coches gratuitos, uno por familia; tres pistas prediseñadas disponibles desde el primer arranque. | El modo avión permite jugar y guardar. Sin cuentas, anuncios, compras, red, analítica remota ni backend en el MVP. |
| Decisión técnica recomendada | Godot 4 estable, GDScript tipado, renderizador Compatibility, VS Code con GitHub Copilot. | La simulación es propia y comprobable sin ventana. Escenas, audio, vibración y cámara solo presentan su resultado. |
| Supuesto de diseño adoptado | Pantalla horizontal, dos carriles en los circuitos y un mismo recorrido por tiempos en el rally. Una copa reúne las tres pruebas. | Revisar en móvil pequeño antes de producir arte; el HUD no debe ocultar la siguiente curva. |
| Supuesto de balance | Valores de coche, radios, factor de adherencia, tiempos de recolocación y perfil de IA indicados abajo. | Son valores de partida, no mediciones. Cambios competitivos obligan a versionar reglas y archivar marcas incompatibles. |

**Recorrido de una sesión:** Inicio → elegir Crono, Contra máquina o Copa → pista y coche → vista previa con meta y curva destacada → cuenta atrás → carrera → resultado con tiempo, salidas y botones «Otra vez» / «Cambiar prueba». La primera salida enseña «Suelta antes de la curva y vuelve a pulsar al recuperar la guía». No hay vidas ni esperas fuera de carrera.

## 2. Garaje y calendario de lanzamiento

Los valores describen **la miniatura en la pista**, no las prestaciones del vehículo real. No reproducir siluetas identificables, decoraciones, emblemas, pilotos ni circuitos reales. Los nombres de trabajo son ficticios; revisar disponibilidad antes de publicar.

| ID / nombre | Familia e inspiración de diseño | Punta (m/s) | Aceleración (m/s²) | Retención al soltar (m/s²) | Adherencia base (m/s²) |
|---|---|---:|---:|---:|---:|
| `M01` Brisa | Monoplazas · inspirado en F1; rápido en recta, exige anticipación | 3,60 | 4,80 | 3,00 | 8,00 |
| `R01` Canto | Rally · inspirado en Rally2; recupera velocidad tras una horquilla | 2,90 | 5,00 | 4,20 | 9,00 |
| `G01` Duna | GT · inspirado en GT3; respuesta intermedia | 3,20 | 4,40 | 3,60 | 8,50 |

**Ajuste gratuito:** antes del crono o duelo suelto, selector `serie` o `suave` por coche. Suave multiplica la aceleración por 850/1000 y la punta por 950/1000; no cambia el agarre. Mostrar los valores resultantes. IA usa el mismo coche y ajuste. La copa fija `serie`. No hay un cuarto coche oculto; el ajuste no crea otra entrada en el garaje.

| Pista / vista | Prueba y trazado propuestos | Crono | Contra máquina / copa |
|---|---|---|---|
| `P01` Óvalo del Faro · tablero completo | Esprint: dos rectas, dos retornos amplios; primera ocasión para levantar. Objetivo de desarrollo: 12 m por vuelta. | Desde parado, 3 vueltas, menor tiempo total. | Dos mangas de 3 vueltas, cambio de carril entre mangas, nunca en marcha. |
| `P02` Puerto de Tiza · seguimiento | Especial abierta de 24 m: dos horquillas señalizadas, sector de tierra y meta distinta de la salida. Cámara acompaña al coche, sin giros bruscos. | Una pasada; parciales en dos controles intermedios. | Una pasada por participante sobre **la misma guía**, sin tráfico. Mostrar los parciales del rival, no otro carril. |
| `P03` Patio de los Arcos · tablero completo | Regularidad: enlazadas y recta corta, 15 m por vuelta; anuncia una referencia inicial de 10 s por vuelta. | Tres vueltas desde parado; minimizar la suma de desviaciones absolutas respecto a la referencia. | Dos mangas de 3 vueltas, carriles intercambiados; vence la menor suma de desviaciones. |

En modo libre, cualquiera de los tres coches corre en cualquiera de las pistas; en copa se prestan `M01`, `R01`, `G01` en el orden de la tabla. Pistas y superficies son datos fijos, no generación aleatoria. Ajustar la referencia de `P03` después de comprobar que es alcanzable sin salirse con los tres coches. Si cambia, crear nueva revisión de prueba.

### Montaje por piezas (revisión 2)

El trazado se edita en `pieces` de cada [recurso de pista](../data/tracks/). [TrackSpec](../src/content/track_spec.gd) encaja cada salida con la entrada siguiente, calcula los segmentos de simulación y proporciona la misma geometría al tablero. No se introducen coordenadas ni longitudes totales a mano.

| Pieza | Regla |
|---|---|
| `start`, `finish`, `control` | Rectas de 350 mm. Salida única al principio. En circuito es también meta; en especial abierta se exige `finish` al final. Los controles se numeran al montarlos y se registran al salir de la pieza. |
| `straight`, `half`, `quarter` | 350, 175 y 87,5 mm. |
| `slow` | Recta ocre de 350 mm. Limita al 65 % de la velocidad máxima del coche desde el primer tick que empieza en la pieza. |
| `R45:standard`, `L45:standard` | 45° a derecha o izquierda. Cuatro piezas del mismo sentido y radio forman una semicircunferencia. |
| `R22:standard`, `L22:standard` | 22,5° exactos; ocho forman una semicircunferencia. |
| `tight`, `standard`, `wide` | Radios del eje de 550, 700 y 850 mm para ambos ángulos. Sufijo opcional `:dirt` para tierra (80 % de agarre), por ejemplo `L45:tight:dirt`. |

En circuitos, A discurre 50 mm a la derecha del eje y B 50 mm a la izquierda; intercambian interior y exterior al cambiar el sentido de giro. La especial se corre sobre el eje. Desarrollos medidos (m, redondeados):

| Montaje | Piezas | A | B |
|---|---:|---:|---:|
| [P01](../data/tracks/P01.tres) | 30 | 11,784 | 12,412 |
| [P02](../data/tracks/P02.tres) | 65 | 23,727 | — |
| [P03](../data/tracks/P03.tres) | 40 | 14,926 | 15,554 |

Para probar otro montaje, duplicar un recurso, asignar ID y nombre, definir `closed`, `target_laps` y `pieces`, y registrarlo en [el catálogo](../src/content/catalog.gd). Para modificar una pista existente, incrementar `track_rev` para separar las marcas. Un editor puede invocar `to_dictionary()` y mostrar `error` antes de validar el resultado con `ContentValidator.validate_track`. El cierre comprueba orientación y posición (tolerancia 0,1 mm). Se rechazan cruces del eje aproximado por cuerdas de hasta 22,5°; no se comprueba la holgura entre bordes ni se admiten puentes o cambios de carril.

Referencias: [recta estándar de Scalextric](https://uk.scalextric.com/products/standard-straight-350mm-x-2-c8205), [guía de piezas y parrillas](https://manuals.plus/m/bc5f34d5185bdb80d15021d36d7bdb4bb4c7856b033859169d76c820ecb132f6) y [desarrollo por carril](https://www.drivearchive.co.uk/scalextric/). Los radios, la separación, la recta lenta y el agarre son decisiones del juego, no medidas de compatibilidad física.

### Catálogo de referencia: no es una lista de coches prometidos

| Familia editorial | Qué distinguir al ampliar el catálogo |
|---|---|
| Monoplazas | F1, F2, F3, F4, Fórmula Regional y Fórmula E son fichas hermanas bajo **Monoplazas**, no subdivisiones de F1. La vía de formación suele leerse F4 → Fórmula Regional → F3 → F2 → F1; Fórmula E es una rama eléctrica, no un peldaño de esa escalera. |
| Rally | Rally1, Rally2, Rally3, Rally4 y Rally5 son grupos técnicos; E-Rally5 identifica la variante eléctrica que debe catalogarse por separado. WRC es un campeonato y WRC2 una competición para vehículos elegibles, no sinónimos de Rally1 y Rally2. **Edición 2027, separada:** Rally6 figura en el Apéndice J 2027, art. 260; no retrotraerlo al catálogo de 2026 ni convertirlo en coche inicial. |
| GT | GT2 en el sentido de **SRO**, GT3 y GT4 son referencias de coches. GT2 European Series y GT4 European Series son series. Pro, Pro-Am y Am describen clasificaciones de participación o composición de tripulación según la serie; no son tipos de coche. |

Separar `familia`, `clase_tecnica`, `serie`, `edicion_reglamento` y `categoria_tripulacion` en documentación; no inferir uno de otro. En el juego se muestran los nombres ficticios. Referencia deportiva no equivale a licencia ni a aval.

## 3. Contrato funcional y aceptación observable

| ID | Requisito | Prueba de aceptación |
|---|---|---|
| RF-01 | Gatillo de una mano: pulsar da potencia; soltar aplica retención. Capturar el ID del dedo que empieza en el gatillo hasta su liberación, incluso fuera del botón. | Pulsar, arrastrar lateralmente y soltar fuera: el arrastre no dirige el coche ni cambia de guía y al soltar pierde velocidad. Un segundo dedo que se levanta no apaga el primero; cancelar el toque propietario sí. |
| RF-02 | Pausa separada, ajustes de mano izquierda/derecha, texto ampliable, controles etiquetados con orden de foco y acción equivalente de teclado o pulsador (espacio). | Probar ambas manos y escala de texto 150 % con muesca: meta, pausa y gatillo no se solapan. Objetivos mínimos 48 dp en Android / 44 pt en iOS; la zona principal del gatillo ocupa al menos un cuarto del ancho. |
| RF-03 | Curvas reconocibles por forma, señal previa y contraste; avisos por icono + texto, sonido y vibración opcionales. Movimiento reducido sin sacudidas ni destellos. | Con sonido, color distintivo y vibración desactivados, identificar jugador, rival, curva, salida y meta. Texto normal con contraste ≥4,5:1. VoiceOver/TalkBack permiten elegir prueba y repetir desde resultados. |
| RF-04 | Dos vistas: circuitos completos en tablero fijo; rally con anticipación visual, seguimiento suave, progreso y próximo giro fijo en HUD. | En 4:3 y 20:9 no se recorta parte del circuito; en rally se ve la señal antes de cada curva. En movimiento reducido el seguimiento no rota ni hace zoom. |
| RF-05 | Deslot y recolocación automáticos, sin gesto de rescate y sin cambiar de carril. | Mantener potencia en curva cerrada provoca una sola salida; soltar antes permite pasar. Una salida junto a meta no regala una vuelta. Véase contrato de tick. |
| RF-06 | Contenido/mensajes en español sin conexión; tres coches y tres pistas seleccionables, ajustes persistentes. | Instalación limpia y modo avión: contar exactamente tres fichas de coche, probar las nueve combinaciones y volver a abrir conservando ajustes. |
| RF-07 | Duelo reproducible, sin ayuda oculta al rival ni penalizaciones distintas. | Intercambiar etiquetas humano/IA sobre dos trazas idénticas: tiempos iguales por carril. Verificar que ambas mangas se computan incluso si se gana la primera. |
| RF-08 | Crono, regularidad y copa se resuelven según §5; marcas solo entre condiciones comparables. | Alimentar llegadas en empate, fuera de plazo y con abandono; verificar clasificación y que no se guarde como mejor una partida incompleta. |
| RF-09 | Guardado local recuperable, independiente de la red. | Interrumpir cada fase de escritura; se recupera la última generación íntegra o la anterior, sin duplicar la puntuación de la copa. |
| RF-10 | La guía está en el punto medio entre las ruedas delanteras. La carrocería pivota alrededor de ella y la trasera derrapa hacia el exterior según velocidad, radio y agarre. | En curvas opuestas la cola se desplaza a lados opuestos sin desplazar la guía. Al levantar a tiempo se recupera progresivamente, sin contar salida ni exigir otro gesto. |

## 4. Simulación: un carril es una distancia, no un cuerpo que se dirige

Separar `RaceSim.step(input_frame)` del árbol de escenas. Tiempo fijo **120 ticks/s**. Autoridad en enteros de 64 bits: distancia `s_um` en micrómetros, velocidad `v_um_s`, aceleración `a_um_s2`, radio `r_um`. Nada de píxeles, reloj civil, `RigidBody2D`, física flotante o semilla implícita en decisiones de carrera. `Curve2D` y el mapa distancia→posición se usan solo al dibujar. Validar fuera de la carrera longitud positiva y suma de segmentos, radio de curva ≥0,10 m, recta con radio nulo, continuidad y orden de controles. Rechazar contenido mal formado, no repararlo en silencio.

**Orden del tick** (reglas `sim2` para RF-10; divisiones enteras de operandos no negativos truncadas, incluido el escalado de ajustes):

1. Consumir cambios de gatillo en orden de llegada asignados al próximo tick todavía no procesado; en el mismo tick prevalece el último estado. La repetición guarda los estados ya cuantizados. Sin propietario, la entrada es cero. Si hay deslot activo, consumir un tick de espera, sin movimiento.
2. Si hay guía y potencia: `v1=min(vmax, v+floor(a/120))`. Sin potencia: `v1=max(0, v-floor(retencion/120))`. Distancia tentativa `ds=floor(v1/120)`. No hay marcha atrás. Se conserva el truncado de `sim1`, sin corregirlo según FPS.
3. Recorrer en orden los subtramos de `(s, s+ds]`. Una entrada en curva activa su radio y agarre; una recta no tiene límite lateral. Para toda porción de curva recorrida, comprobar `v1² > r_um × agarre_efectivo_um_s2`; la igualdad es segura. `agarre_efectivo=floor(agarre_base × factor_superficie/1000)`: asfalto 1000, tierra 800. Limitar datos a velocidad ≤5 m/s, agarre ≤20 m/s² y radio ≤100 m para evitar desbordamientos. Si varias fronteras coinciden: primero evaluar deslot, después control y finalmente meta. No arreglar la dificultad escondiendo una reducción de velocidad en curva.
4. Si hay exceso, consumir avance solo hasta el último punto seguro anterior al fallo (nunca antes del inicio del tick), conservar controles ya válidos, descartar el resto del avance y fijar `v=0`. En el tick del fallo emitir `Deslot` una sola vez; los **120 ticks siguientes** son de recolocación; no sumar además un segundo al marcador. Reaparecer en la misma guía, en ese punto, sin invulnerabilidad. Exigir soltar y volver a pulsar si el gatillo seguía abajo; mostrar «Vuelve a pulsar». La IA pasa por la misma máquina de estados. Sin exceso se confirma todo el avance, con resto de distancia al pasar de vuelta.
5. Emitir eventos ordenados de parcial, vuelta y llegada. Las puertas se arman por índice: salir desde `s=0` no cuenta como vuelta. Un render a 30/60/120 Hz interpola las últimas poses, nunca cambia estados. Si la app pierde foco, se limpia todo toque y se pausa sin recuperar el tiempo en segundo plano. Si se acumulan más de 24 ticks de retraso, interrumpir en el último tick confirmado y ofrecer reanudar como práctica, no registrar marca competitiva.

**Derrape trasero (RF-10):** `s_um` localiza la guía delantera, no el centro de la carrocería. Cada segmento declara sentido de giro además del radio. Tras resolver el avance, actualizar una vez el ángulo respecto a la tangente según el [contrato de carrera](../specs/001-slot-offline/contracts/race.md). La cola se abre hacia fuera aun sin deslot. Al bajar la demanda lateral vuelve hacia la alineación; una contracurva no invierte el ángulo de golpe. La pose no altera el avance, los controles ni el umbral de salida. `sim2` añade estado reproducible; conservar las marcas de `sim1` como históricas.

**Vector para arrancar TDD:** `M01`, serie, reposo, recta, un tick pulsado → `v=40000 µm/s`, `ds=333 µm`; un tick suelto → `v=15000`, `ds=125`. A 2 m/s en radio de 0,50 m y agarre de 8 m/s² hay igualdad y no hay salida; a 2,01 m/s, sí. Probar también entrada y salida de una curva en el mismo tick con una pieza corta de prueba. Cada cambio del modelo exige actualizar primero estas reglas y el identificador de simulación.

**IA:** su única salida es el bit de gatillo. Mira el radio de las próximas piezas y calcula si la distancia de frenada `(v²−v_obj²)/(2×retención)` cabe antes de la curva; `v_obj` es el 90 % del límite lateral del próximo tramo. Soltar si no cabe y usar histéresis del 3 % para evitar oscilaciones. En regularidad compara tiempo y distancia restantes con la referencia, sin superar ese límite. Empezar con una sola dificultad, decisión cada 6 ticks, sin azar ni aceleraciones especiales. Cada guía tiene su longitud y radios medidos, no un óvalo interior ficticiamente igual de largo. El intercambio de carriles compensa la geometría; en rally el simulador produce antes de la salida una traza rival sobre el mismo recorrido y solo revela parciales ya alcanzados por el jugador.

## 5. Reloj, decisión deportiva y copa

- **Estados:** Preparada → Cuenta atrás (360 ticks, entrada ignorada) → En marcha ↔ Pausada → Terminada o Abandonada. El deslot es un subestado de En marcha. En verde ambos parten de reposo y se requiere una pulsación nueva. Al pausar, congelar a los dos; al reanudar, cuenta atrás no puntuable y potencia a cero. La pausa manual o por falta de foco conserva la partida pero la marca como práctica; no actualiza récords. En copa pausada se puede acabar y puntuar contra la IA, sin récord individual.
- **Medición:** el primer tick de carrera es 1; la llegada pertenece al tick que atraviesa la última puerta correcta. `ticks_transcurridos` incluye los ticks de deslot y excluye cuenta atrás/pausa. Comparar enteros; para el HUD convertir a milisegundos por `floor(1000*ticks/120)` y mostrar `mm:ss.mmm`. Sin interpolar la foto de llegada. Un cambio de fecha del dispositivo no cambia nada.
- **Resultado:** P01/P02 minimizan tiempo total; P03 minimiza `Σ abs(ticks_vuelta−1200)` (mostrar desviación y referencia, no llamarla vuelta rápida). En pruebas de dos mangas se suman los dos valores. Mismo valor entero = empate; no decidir por el milisegundo mostrado, número de salidas ni orden de procesamiento. En crono igualar una marca muestra «Igualaste tu marca» y conserva la traza anterior.
- **Límite:** 180 s de tiempo de carrera por manga/pasada. Una llegada en el último tick se procesa antes del límite. No terminar, abandonar o saltarse la secuencia de controles implica DNF (no clasificado) en esa manga. Un DNF invalida el agregado de la prueba; un clasificado vence a un DNF, dos DNF dan cero puntos a ambos. Una marca solo se escribe en crono completado competitivo, nunca en duelo ni copa.
- **Copa Mesa de Tres:** orden P01→P02→P03, un humano frente al mismo perfil de IA. Victoria 3 puntos, empate entre clasificados 2 cada uno, derrota clasificada 1, DNF 0. Gana quien sume más; desempatar por número de victorias y luego compartir el título. No sumar tiempos de pruebas heterogéneas. Ejemplo: victoria 3–1, empate 2–2 y derrota 1–3 → 6–6 y una victoria por lado: título compartido. «Abandonar prueba» confirmado anota DNF del humano (resolver la actuación del rival); «Salir de la copa» confirmado cierra sin título. Cerrar el proceso antes de cerrar una prueba la reinicia completa, nunca consolida media manga. La pantalla de resultados no puntúa dos veces.
- **Fantasma, propuesta opcional posterior al crono básico:** traza local del mejor intento compatible, sin colisión, señalada con contorno y desconectable. Incluye versión, huella de contenido y cambios `(tick, potencia)`; si no reproduce la marca, se oculta sin borrar el récord. El fantasma no sustituye al rival del modo Contra máquina.

## 6. Datos, guardado y compatibilidad

`CarSpec` contiene familia, valores base y ajustes; `TrackSpec` contiene revisión, vista, carriles y segmentos ordenados (longitud, superficie, radio y puerta opcional). `EventSpec` referencia pista y meta deportiva. `RunConfig` congela al inicio coche, ajuste, revisión de pista, prueba, carril y reglas; `RunResult` incluye estado, parciales, salidas y elegibilidad. Los identificadores son estables y únicos: nunca usar etiquetas traducidas como claves. Validar referencias y límites antes de habilitar «Salir».

**Ejemplo de fixture de resultado** (primera pista, vuelta de arranque incluida; números ilustrativos, no tiempos medidos). Las unidades forman parte del nombre de campo:

```json
{
  "schema_version": 1,
  "run_id": "local-000042",
  "config": {"event_id":"P01-sprint-v1", "track_id":"P01", "track_rev":1, "car_id":"M01", "setup_id":"serie", "lane_id":"A", "mode":"crono", "rules_id":"sim2", "balance_rev":1},
  "result": {"status":"FIN", "competitive":true, "lap_ticks":[720,696,708], "elapsed_ticks":2124, "score_ticks":2124, "deslots":0}
}
```

**RF-09 · Contrato de almacenamiento:** `user://slot/` guarda preferencias, mejores marcas y copa en curso en un único perfil lógico. Dos ranuras A/B, cada una con `schema_version`, `generation`, carga útil y SHA-256 de los bytes exactos de la carga. Escribir la generación nueva en la ranura inactiva mediante archivo de preparación en el mismo directorio; cerrar, releer y validar tamaño, tipos, rangos y hash antes de sustituir esa ranura. Nunca tocar la activa en esa operación. Al arrancar elegir la mayor generación válida soportada; si falla una, usar la otra y mostrar aviso. Si ambas son ilegibles, ofrecer comenzar de nuevo conservando copias de recuperación. Si la versión es posterior, **no sobrescribirla**: permitir sesión sin guardar. El hash detecta corrupción, no pretende impedir trampas.

Guardar al confirmar ajustes y al terminar una prueba: copa, puntuación, próximo índice y un `event_instance_id` procesado se confirman juntos. Repetir ese ID no añade puntos. En disco lleno mantener la generación anterior, indicar «Resultado aún no guardado» y permitir reintentar sin duplicar. Para migrar, validar versión antigua, transformar en memoria, escribir una generación nueva y conservar la anterior. Al cambiar las reglas, las marcas antiguas quedan consultables como históricas, no migran a resultados actuales. Clave de marca = modo + prueba/objetivo + pista/revisión + carril + coche/ajuste + reglas/balance; separar también ayudas que alteren la conducción. Mano, contraste, audio, tamaño del texto y vibración no alteran la física. Sin datos personales ni identificadores del dispositivo.

## 7. Arquitectura y entorno reproducible

Estructura **propuesta para el futuro repositorio** (no son archivos entregados):

```text
project.godot                 # física a 120 Hz, escena inicial, acción throttle
export_presets.cfg            # presets Android e iOS; sin claves
src/sim/                      # step, carreras, reglas, clasificación, IA; sin nodos de vista
src/content/                  # carga, esquemas, validadores, huellas
data/{cars,tracks,events}/     # recursos versionados y originales
src/platform/                 # almacenamiento, foco, vibración, reloj de presentación
scenes/{menu,race,results}/    # Control, Node2D, Camera2D; HUD y adaptador de entrada
assets/                       # procedencia y licencia propia o autorizada por activo
tests/{run.gd,unit,fixtures}/  # runner SceneTree, trazas doradas y perfiles dañados
tools/toolchain.lock           # versiones exactas, URLs oficiales y SHA-256
.github/workflows/ci.yml       # pruebas y exportaciones sin publicar en tiendas
```

**Contrato entre capas:** la UI entrega `InputFrame(tick, pressed)` y consume instantáneas inmutables y eventos; la IA también produce `InputFrame`. Solo el dominio decide meta, penalización y posición en guía. El adaptador de persistencia recibe un resultado final y devuelve confirmación o error. Ninguna escena escribe directamente récords. Las transiciones de UI y los clics en «Otra vez» no crean sucesos de carrera.

**Preparación del hito 0:** seleccionar una versión oficial **4.x estable** (no beta ni .NET), fijar el parche exacto, binario por sistema, plantillas idénticas y sumas SHA-256 en `toolchain.lock`. Registrar también JDK 17, paquetes SDK/build-tools Android y versión compatible de Xcode y de la imagen macOS. El primer PR no se acepta con `latest`, referencias flotantes ni hashes pendientes. Descargar solo desde el proveedor y contrastar su suma antes de instalar. No versionar `.godot/`, `build/`, credenciales de exportación, almacenes de claves ni perfiles de firma. Mantener `project.godot`, presets y UIDs de recursos bajo Git. Usar `godot` como alias en PATH del binario fijado.

En VS Code instalar Godot Tools y GitHub Copilot; abrir la raíz con `code .`. En Godot elegir editor de texto externo `code` (`code.cmd` en Windows), argumentos `{project} --goto {file}:{line}:{col}` y recarga automática de cambios externos. Mantener abierto el proyecto en Godot para LSP/DAP. Probar «ir a definición» y un punto de interrupción antes de pedir código a Copilot. Copilot ayuda durante el desarrollo; el juego no lo invoca.

**Comandos previstos desde la raíz**, una vez creado el esqueleto en el primer hito. `tests/run.gd` extenderá `SceneTree`, ejecutará los casos sin plugins y llamará a `quit(1)` al primer fallo o `quit(0)` al terminar; no confiar solo en mensajes impresos ni en `assert` de release.

```sh
godot --version                          # contrastar con el lock antes de continuar
godot --headless --path . --import
godot --headless --path . --script res://tests/run.gd
godot --path .                           # comprobación local con ventana
mkdir -p build/android build/ios
godot --headless --path . --export-debug Android build/android/Slot.apk
adb install -r build/android/Slot.apk    # con un dispositivo de prueba autorizado
```

**iOS:** runner macOS con Xcode seleccionado, SDK de iOS, plantillas de la misma versión y preset `iOS` configurado con identificador de app y equipo de desarrollo del proyecto. Para CI sin firma, configurar «Export Project Only» en ese preset: generar el proyecto Xcode y compilar para dispositivo genérico sin distribuir. Fijar `Slot` como nombre de proyecto/esquema; comprobar el nombre publicado por `xcodebuild -list`. La instalación en un iPhone o iPad exige firma y aprovisionamiento válidos (separados del job sin firma).

```sh
mkdir -p build/ios
godot --headless --path . --export-debug iOS build/ios/Slot.zip
unzip -oq build/ios/Slot.zip -d build/ios/export
proj=$(find build/ios/export -name '*.xcodeproj' -print -quit)
test -n "$proj" && xcodebuild -list -project "$proj"
xcodebuild -project "$proj" -scheme Slot -configuration Debug -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

**CI:** en cada PR, Linux limpio verifica hashes, instala plantillas y SDK fijados, importa recursos, ejecuta runner con timeout y exporta APK de depuración. En macOS repetir runner y generar/compilar proyecto Xcode; en ambos publicar logs, hash final de trazas y artefactos de depuración internos como evidencia. En rama de entrega, instalar builds firmadas en dispositivos de prueba; secretos del almacén de CI solo en ramas protegidas, nunca en prompts ni en logs. Cualquier fallo de pruebas, hash distinto entre plataformas o exportación incumplida bloquea la entrega. Compilar no equivale a probar controles táctiles ni a publicar en tiendas.

## 8. Primera tarea y prompts para trabajar en VS Code

**Primera tarea concreta — PR 01, una recta y un gatillo sin dibujar nada.** Crear el esqueleto, fijar motor/plantillas y escribir primero los dos ticks de `M01` indicados en §4. Hacer fallar la prueba por falta de `step` y aportar la mínima implementación pura para que pase. Añadir soltar desde reposo durante 500 ticks: nunca hay velocidad o distancia negativa. Entregar el diff y los comandos de importación/prueba ejecutables desde un clon limpio; no empezar con el menú, el arte o una tienda.

| Hito | Prompt que se puede pegar en Copilot Chat | Salida exigible antes de seguir |
|---|---|---|
| H0 · Núcleo | «Usa §4 y PR 01. Propón archivos y pruebas primero; implementa solo `step` entero con GDScript tipado y runner SceneTree sin dependencias. No uses delta de render. Explica las unidades y cómo ejecutar los tests.» | Vectores exactos pasan en headless; lock real y reproducible. |
| H1 · Guía, derrape y deslot | «Implementa segmentos y puertas ordenadas según §4. Añade fixtures de igualdad, curvas espejo, contracurva, curva corta, meta y 120 ticks inmóviles. No crees sprites. Devuelve trazas por tick para los fallos.» | RF-05/10; el ángulo pasa por cero al invertir el giro; no salta controles ni suma vueltas al reaparecer. |
| H2 · Sesión táctil | «Conecta un adaptador de toque propietario y las dos cámaras sin modificar RaceSim. Cubre cancelación, pérdida de foco, handedness y texto al 150 %. Usa solo activos originales provisionales.» | RF-01–04 y RF-06; recorrido completo en móvil y tablet. |
| H3 · Duelo y copa | «Implementa IA con el mismo gatillo y las reglas de §5. Prueba intercambio de carril, rally con traza, regularidad, empate compartido y doble DNF. No añadas dificultad adaptativa.» | RF-07–08; verificación de puntuación y equidad con fixtures. |
| H4 · Guardado | «Implementa el repositorio A/B de §6 con sistema de archivos inyectable. Simula corte de escritura, falta de espacio, versión futura y reintento de un mismo evento. No añadas nube.» | RF-09; restauración desde generación válida y cero dobles puntos. |
| H5 · Candidato | «Genera CI según §7 y relaciona cada RF con evidencia. Distingue lo comprobable en runner de lo que requiere dispositivo. No declares una cifra alcanzada sin medición adjunta.» | Builds de prueba, matriz de §9 y revisión humana; sin envío automático a tiendas. |

Revisar cada diff antes de aceptar: ningún acceso de red nuevo, dependencia no aprobada, activo sin procedencia ni cambio silencioso de unidades. No pegar certificados ni trazas con datos personales en Copilot.

## 9. QA y criterios publicados de salida

**Son objetivos de aceptación del futuro juego, no resultados obtenidos.** Antes del primer candidato, publicar en el repositorio la matriz con modelos físicos concretos, versión de SO, commit, reglas y estado. Cubrir Android e iOS/iPadOS, teléfono compacto y tablet, formatos 4:3 y alargado y al menos un equipo de referencia de gama baja compatible. Publicar mediciones solo después de tomarlas, con build, método y número de intentos.

| ID | Ensayo / métrica objetivo | Evidencia y condición de paso |
|---|---|---|
| QA-01 · determinismo | Reproducir la misma traza de 10 000 ticks a 30, 60 y 120 FPS en Linux, Android y Apple. | Hash idéntico de estado serializado canónico por tick (orden fijo, enteros, sin cámara). Ante fallo indicar primer tick divergente. |
| QA-02 · fluidez y tacto | En cada equipo de referencia: 10 min de rally y circuito; p95 de intervalo de cuadro ≤20 ms a objetivo 60 FPS. De toque físico a indicador visual: p95 ≤100 ms en 50 pulsaciones. | Registrar tiempos de cuadros en build de prueba y vídeo de alta velocidad para respuesta táctil; indicar frecuencia de pantalla y estado térmico. |
| QA-03 · equidad | Dos controladores idénticos, dos mangas intercambiadas, 20 repeticiones por circuito y coche; mismo recorrido en rally. | Diferencia de puntuación agregada = 0 ticks y misma cantidad de salidas para entradas equivalentes por carril; ningún ajuste de IA fuera de su propio bit. |
| QA-04 · reglas y guardado | Probar deslot en meta, empate al tick, doble DNF, límite exacto, dos dedos, llamada entrante, suspensión de 5 min, disco lleno, corrupción de una ranura, cierre y reintento. | Resultado según RF-01/05/08/09 en todos los casos; ninguna marca de práctica ni duplicado. Repetir inicio→copa→resultado en modo avión. |
| QA-05 · legibilidad y aprendizaje | Cinco personas nuevas con consentimiento adecuado; sin instrucciones orales, al menos cuatro completan P01 y explican por qué han soltado el gatillo en sus primeros tres intentos. | Registrar solo observaciones anónimas. Verificar además contraste, etiquetas accesibles, mano izquierda y movimiento reducido en equipos reales. |

**Puerta de lanzamiento:** RF-01…10 con evidencia enlazada, suite y exportaciones verdes, QA-01…05 aprobados y sin defectos bloqueantes (cierre, pérdida de progreso, control atascado o puntuación injusta). Si algo falla, registrar incidencia con semilla si procede, traza, dispositivo y pasos; no rebajar silenciosamente el umbral. La publicación de este Markdown no supone que el juego haya superado ninguna prueba.

## 10. Después del MVP: orden y límites

1. **Contenido ganable:** desbloqueos gratuitos de pistas y coches por completar retos explícitos. Nunca retirar los tres iniciales ni exigir compra para completar una copa base. Incorporar el fantasma opcional de §5 si la compatibilidad de repeticiones está demostrada.
2. **Editor por piezas:** recta, curva de radio conocido y meta con encajes; validar continuidad, cierre de circuitos, secuencia de controles y ambos carriles. Separar marcas de pistas creadas por la comunidad mediante huella de trazado; primero guardar solo en local.
3. **Multijugador local:** primero turnos en el mismo dispositivo y misma guía. Después modo simultáneo en tablet con dos zonas/propietarios táctiles independientes y mangas intercambiadas; el coche nunca cambia de guía en carrera.
4. **Coches o mejoras de compra, solo tras revisión específica:** zona adulta separada, autorización parental y controles de la tienda, precio real claro, restauración de compras; sin cajas aleatorias, presión temporal ni ofertas durante la carrera. Mantener pruebas de serie normalizadas; coches, mejoras o ayudas que cambien prestaciones compiten en tablas distintas. Ninguna compra otorga un récord de serie. Revisar privacidad y requisitos de menores por mercado antes de activarlo.
5. **Online:** proyecto aparte con sincronización por ticks, validación de resultados, desconexiones, privacidad por defecto y evaluación de seguridad infantil; sin chat abierto por defecto. Un futuro servicio no cambia el requisito de funcionamiento local del MVP.

## Fuentes primarias y alcance de la cita

Consultadas el 16-12-2026. Estos enlaces sustentan el contexto deportivo y el flujo de herramientas, **no** los parámetros ficticios de balance ni permisos comerciales.

- [FIA · Single-seater pathway set for stellar 2025](https://www.fia.com/news/single-seater-pathway-set-stellar-2025): explica la función de F4 y Fórmula Regional y su posición respecto a F3 y F2; no es un listado de subdivisiones de F1.
- [FIA · Regulations](https://www.fia.com/regulations): índice oficial para identificar campeonato, edición y artículo. Para Rally6 consultar específicamente *Appendix J 2027 – Article 260*, que menciona Rally6, Rally5, Rally4 y Rally3. Elegir siempre la temporada correcta.
- [SRO Motorsports Group · Series](https://www.sro-motorsports.com/series): ejemplos de competiciones como GT2 European Series y GT4 European Series. La lista es de series, no de categorías de piloto.
- [Godot · Using an external text editor](https://docs.godotengine.org/en/stable//tutorials/editor/external_editor.html): configuración de VS Code, argumentos, recarga y servicios de lenguaje/depuración.
- [Godot · Export](https://docs.godotengine.org/en/stable/tutorials/export/index.html): plantillas, exportación por consola y guías específicas de Android e iOS. `stable` es un enlace móvil; ejecutar la CI con las versiones inmovilizadas en el lock, no con la versión que indique la web el día de la compilación.
