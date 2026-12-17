# Feature Specification: Pocket Motor Fever · una copa en modo avión

**Feature Branch**: `main` (directorio activo `001-slot-offline`)  
**Created**: 2026-12-16  
**Status**: Lista para planificación; aceptación del producto pendiente.  
**Input**: [Especificación §§1–6 y 9](../../docs/ESPECIFICACION-SLOT.md) y [hoja de ruta 1.0](../../docs/ROADMAP-SLOT.md).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Aprender a levantar el pulgar (Priority: P1)

Como principiante quiero entender por qué salgo de la guía y repetir sin perder vidas.

**Why this priority**: si el gesto no se entiende, más contenido no resuelve el problema.  
**Independent Test**: solo Brisa, Óvalo del Faro y un gatillo, en teléfono y tablet.

**Acceptance Scenarios**:

1. Dada la misma aproximación a una curva, mantener pulsado produce una sola salida; soltar con antelación permite pasar sin dirigir el coche.
2. Tras salir, el coche se detiene un segundo y vuelve al último punto seguro en su carril. Si sigo pulsando debo soltar y volver a pulsar. La primera salida explica «Suelta antes de la curva y vuelve a pulsar al recuperar la guía».
3. Si arrastro fuera y suelto, pierdo velocidad. Levantar un segundo dedo no corta la potencia; cancelar el primero sí.
4. Al tomar una curva a la derecha, el punto medio entre las ruedas delanteras sigue la ranura y la trasera se abre a la izquierda respecto al sentido de marcha. En una curva a la izquierda ocurre lo contrario.
5. En la misma curva, una pasada rápida pero segura cruza más el coche que una lenta. Si levanto a tiempo, la trasera recupera la alineación progresivamente, sin detenerme ni sumar una salida.

### User Story 2 - Completar y repetir un crono accesible (Priority: P1)

Quiero elegir coche y prueba sin conexión, reconocer el próximo giro y entender mi resultado.

**Why this priority**: da una sesión individual completa antes del rival.  
**Independent Test**: en instalación limpia y modo avión completar las nueve combinaciones sin abrir la copa.

**Acceptance Scenarios**:

1. Desde Inicio elijo Crono, pista, coche y ajuste; veo prestaciones, meta y curva antes de la cuenta atrás. Mantener pulsado antes del verde no arranca el coche. Al terminar veo tiempo, salidas, «Otra vez» y «Cambiar prueba».
2. Con cualquier mano y texto al 150 %, puedo identificar el próximo giro, pausar y repetir sin solapamientos ni depender del audio, vibración o color.
3. Con vueltas de 9, 10 y 11 segundos frente a una referencia de 10, mi desviación es 2 segundos. Tres vueltas de 10 ganan aunque el tiempo total sea igual.

### User Story 3 - Competir en igualdad y disputar la copa (Priority: P2)

Quiero medirme con una máquina local sin ventajas ocultas y conocer cómo se decide el título.

**Why this priority**: necesita recorridos y criterios individuales comprobables.  
**Independent Test**: disputar un duelo por pista y resolver una copa con resultados prefijados sin reiniciar la aplicación.

**Acceptance Scenarios**:

1. Aunque gane la primera manga de circuito, debo disputar la segunda por el otro carril. En rally solo veo los parciales del rival cuando alcanzo cada control.
2. Una victoria 3–1, un empate 2–2 y una derrota 1–3 dan 6–6, una victoria por lado y título compartido.
3. Confirmar abandono de prueba me deja sin clasificar y resuelve al rival. Confirmar salida de la copa la cierra sin título. Cancelar cualquiera de las dos acciones conserva la sesión.

### User Story 4 - Recuperar progreso y marcas válidas (Priority: P2)

Quiero volver al juego en modo avión sin perder resultados confirmados ni recibir puntos dos veces.

**Why this priority**: protege el valor de las sesiones completadas y es obligatoria en 1.0.  
**Independent Test**: partir de un perfil con una prueba consolidada y una marca, interrumpir la siguiente prueba y reabrir.

**Acceptance Scenarios**:

1. Al reabrir se mantienen preferencias, marca y puntos; la prueba interrumpida vuelve a la primera manga. Reabrir resultados no vuelve a puntuar.
2. Si no hay espacio, veo «Resultado aún no guardado». Tras liberar espacio y reintentar dos veces solo se suma una vez.
3. Igualar el mejor crono muestra «Igualaste tu marca» y conserva el intento previo. Pausar, abandonar o correr un duelo nunca lo sustituye.

### Edge Cases

- En una «S» la trasera pasa por la alineación antes de abrirse al otro lado. La pausa conserva el ángulo. Al recolocar o reiniciar, el coche queda alineado y no arrastra el derrape anterior.
- Entrar ya por encima del límite provoca la salida de inmediato: no se espera a que el derrape sea visible.

- Una salida coincidente con meta no concede vuelta. Salir desde la línea tampoco cuenta. Llegar justo a los 180 s sí vale; después, o sin pasar los controles en orden, no se clasifica.
- Perder el foco congela a ambos, libera el gatillo y no recupera el tiempo de fondo. Reanudar exige cuenta atrás sin puntuación y pulsación nueva. Una copa pausada puede puntuar.
- Si falla la copia reciente, se recupera la anterior con aviso. Sin copia legible se ofrece reiniciar conservando las dañadas; ante datos de una versión futura solo se juega sin guardar.

## Requirements *(mandatory)*

### Functional Requirements

Los identificadores conservan la numeración de la fuente. Todas las historias son obligatorias para 1.0.

| ID | Obligación verificable | Historia |
| --- | --- | --- |
| RF-01 | Pulsar da potencia y soltar retiene, sin volante, inclinación, contacto ni cambio de guía en marcha. Solo manda el dedo que inició el gesto hasta liberación o cancelación. | US1 |
| RF-02 | Ofrecer ambas manos, pausa separada, espacio o pulsador equivalente, foco ordenado y etiquetas. Gatillo de al menos 25 % del ancho; mínimos de 48 dp en Android y 44 pt en iOS. | US2 |
| RF-03 | Combinar señal previa, forma, icono y texto; contraste normal ≥4,5:1. Sonido y vibración opcionales, movimiento reducido sin destellos ni sacudidas. Permitir elegir y repetir con VoiceOver y TalkBack. | US2 |
| RF-04 | Mostrar circuitos completos en 4:3 y 20:9. En rally anticipar curvas, mantener progreso y próximo giro visibles; sin giro ni zoom en movimiento reducido. | US2 |
| RF-05 | Aplicar salida y recuperación de US1 sin avance gratuito, frenada oculta, invulnerabilidad ni penalización doble. | US1 |
| RF-06 | Ofrecer en español desde el inicio tres coches y tres pistas gratuitos, ajustes persistentes y los tres modos sin red. En pruebas libres, «suave» proporciona el 85 % de aceleración y 95 % de punta de «serie», sin cambiar agarre. | US2, US4 |
| RF-07 | En Contra máquina y Copa exigir al rival el mismo gatillo, coche, ajuste, salidas y límites; sumar ambas mangas de circuito y comparar la misma guía en rally. | US3 |
| RF-08 | Aplicar las reglas deportivas siguientes. Solo un Crono completo, competitivo y estrictamente mejor puede actualizar su marca. Separar objetivos, versiones, pistas, carriles, coches, ajustes y ayudas de conducción; conservar marcas incompatibles como históricas. | US2–US4 |
| RF-09 | Guardar localmente preferencias, mejores marcas y copa sin datos personales ni identificadores de dispositivo. Recuperar o avisar según los casos límite y confirmar una sola vez cada prueba completa. | US4 |
| RF-10 | Mantener la guía centrada entre las ruedas delanteras y permitir que la trasera derrape hacia fuera. A igualdad de las demás condiciones, más velocidad, menor radio o menor agarre aumentan el ángulo de equilibrio. Aplicar la misma respuesta al jugador y al rival, sin dirección manual. | US1, US3 |

**Reglas deportivas**: salida desde reposo tras tres segundos. Cuenta atrás y pausas no suman; recolocación sí. Una pausa o interrupción por retraso convierte el intento en práctica. Comparar la medida exacta, no el tiempo redondeado ni las salidas. Igualdad exacta es empate.

| Prueba en orden de copa | Coche prestado en serie | Crono | Duelo y copa |
| --- | --- | --- | --- |
| P01 Óvalo del Faro | M01 Brisa | Menor tiempo en tres vueltas | Dos mangas de tres vueltas, carriles invertidos |
| P02 Puerto de Tiza | R01 Canto | Menor tiempo en una pasada abierta con dos parciales | Una pasada por participante, sin tráfico |
| P03 Patio de los Arcos | G01 Duna | Mínima suma de desviaciones absolutas en tres vueltas | Dos mangas de tres vueltas, carriles invertidos |

Una manga sin clasificar (DNF) invalida el agregado. En copa: victoria 3, empate clasificado 2, derrota clasificada 1, DNF 0. Un clasificado vence a un DNF; doble DNF da 0–0. Desempatar por victorias y luego compartir título.

### Key Entities

- **Coche y ajuste**: familia, prestaciones de la miniatura y variante elegida.
- **Pista y prueba**: recorrido fijo, guías, superficies, controles, objetivo y revisión.
- **Intento**: condiciones iniciales, mangas, parciales, salidas, estado final y validez competitiva.
- **Perfil local**: preferencias, mejores intentos comparables, historial y copa con puntos, victorias y próxima prueba.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-01 / QA-05**: al menos cuatro de cinco personas nuevas completan P01 y explican por qué soltaron en sus primeros tres intentos sin instrucciones orales.
- **SC-02 / QA-01 y QA-03**: repetir los mismos gestos produce idéntico recorrido y resultado a 30, 60 y 120 imágenes/s. En 20 repeticiones por circuito y coche con entradas equivalentes, cero diferencia agregada y tantas salidas por participante; mismo recorrido en rally.
- **SC-03 / QA-02**: en cada equipo de referencia, durante diez minutos por tipo de vista, el percentil 95 del intervalo entre imágenes no supera 20 ms a objetivo de 60 imágenes/s; en 50 pulsaciones el de respuesta visual no supera 100 ms.
- **SC-04 / QA-04**: en teléfono y tablet sin conexión completar los nueve cronos y la copa, reabrir y conservar ajustes, puntos y marcas válidas. Cero duplicados y cero marcas de práctica en todos los casos de interrupción.
- **SC-05 / QA-05**: elegir y repetir con ambos lectores en sus plataformas; ninguna curva esencial oculta por mano o interfaz en las dos proporciones de pantalla y con texto al 150 %.
- **SC-06 / QA-01 y QA-05**: en teléfono y tablet, comparar dos velocidades seguras en cada sentido de giro. En las cuatro pasadas por dispositivo la guía permanece en la ranura, la trasera se abre al exterior y vuelve a alinearse en la recta en como máximo 0,2 s, sin salidas. En ambos sentidos se distingue la pasada rápida por su mayor ángulo.

## Assumptions

El derrape indica la proximidad al límite de agarre. No añade frenada, colisiones ni una segunda condición de salida. Se conserva la señal previa a la curva porque puede no haber margen de reacción si se entra demasiado rápido.

Se parte de orientación horizontal y referencia de 10 s para P03, que se validará con los tres coches antes de fijarla. Para Crono en circuito se asume carril A. Se necesitan dispositivos físicos y participantes con consentimiento para aceptar el producto. El prototipo no es el MVP. Se excluyen fantasma opcional, desbloqueos, tienda, anuncios, editor, multijugador humano, cuentas, red, analítica remota y servicios en línea.
