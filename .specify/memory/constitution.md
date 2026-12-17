<!-- Sync Impact Report
Versión: plantilla sin ratificar → 1.0.0 (adopción inicial).
Principios nuevos: I. Gatillo; II. Simulación; III. Equidad; IV. Accesibilidad; V. Guardado.
Secciones añadidas: Alcance y evolución, Desarrollo y aceptación, Gobernanza.
Secciones retiradas: ninguna. Pendientes: ninguno.
-->
# Constitución de Pocket Motor Fever

## Principios fundamentales

### I. La destreza consiste en saber cuándo soltar

El jugador controla la potencia con un único gatillo binario: pulsar acelera y
soltar aplica retención. La guía determina la trayectoria. No hay dirección,
inclinación, cambios de carril en marcha ni adelantamientos por contacto.
El juego no debe frenar a escondidas para evitar una salida.

Antes de ampliar el catálogo, hay que demostrar con Brisa en el Óvalo del Faro
que entrar a fondo en la misma curva provoca una salida y levantar a tiempo
permite pasar. La recolocación es automática en la misma guía, sin regalar
avance ni vueltas. Si en móvil o tablet no se entiende la causa de la salida
sin instrucciones orales, se revisan la señal y la respuesta antes de seguir.

### II. La simulación decide y la presentación muestra

`RaceSim.step(input_frame)` debe poder ejecutarse sin ventana ni árbol de
escenas. El dominio decide posición, penalizaciones, puertas y resultados a
120 ticks/s con enteros de 64 bits y unidades explícitas. Ni los FPS, los
píxeles, el reloj civil, la física flotante ni el azar implícito pueden alterar
la carrera. Las escenas consumen instantáneas inmutables y eventos ordenados.

Antes de salir se valida el contenido y se congela la configuración. Un dato
inválido se rechaza con un diagnóstico. Para las mismas reglas, configuración
y entradas por tick, el estado canónico debe coincidir en cada tick en todas
las plataformas. En `sim1`, ante fronteras coincidentes se evalúa primero
la salida de guía, después el control y por último la meta.

### III. La competición debe ser justa y comparable

La IA solo produce el mismo bit de gatillo que el jugador, con idéntico coche,
ajuste, física y penalizaciones. No puede recibir ayudas ocultas. En duelos
de circuito se agregan las dos mangas con intercambio de carriles; en rally
se comparan pasadas sobre la misma guía sin tráfico.

Se compara en ticks, nunca por el tiempo redondeado en pantalla. En esprint y
rally gana el menor tiempo; en regularidad, la menor suma de desviaciones
absolutas. Igual puntuación es empate. La copa suma puntos, no tiempos de
pruebas distintas, y admite título compartido tras desempatar por victorias.

Solo un crono competitivo completo puede mejorar un récord. Una pausa, pérdida
de foco o retraso superior a 24 ticks convierte el intento en práctica. Una
copa pausada puede seguir puntuando, sin generar récords. Las marcas se
separan por modo, objetivo, pista y revisión, carril, coche, ajuste, reglas,
balance y ayudas que cambien la conducción. Las incompatibles quedan como
históricas, sin competir con las nuevas.

### IV. El control y la información deben ser accesibles

El gatillo pertenece al dedo que inició el toque hasta que se suelta o cancela,
incluso fuera del botón. Otro dedo no debe interrumpirlo. Perder el foco
limpia las entradas y pausa a ambos participantes sin recuperar tiempo de fondo.
Se exige pausa separada, uso con ambas manos y acción equivalente por teclado
o pulsador. Ni el pulgar ni el HUD deben ocultar la próxima curva.

La interfaz en español debe funcionar con texto al 150 %, contraste normal
de al menos 4,5:1, objetivos de 48 dp en Android o 44 pt en iOS como mínimo
y gatillo de al menos un cuarto del ancho. Ningún aviso esencial puede depender
solo del color, sonido o vibración. Se verifican movimiento reducido, etiquetas
y orden de foco, incluida la selección de prueba y el reintento con lectores
de pantalla. Estas opciones no alteran la física.

### V. El progreso local debe sobrevivir a un fallo

Jugar, guardar y recuperar el progreso no debe requerir conexión ni datos
personales o identificadores de dispositivo. Solo el adaptador de persistencia
puede confirmar resultados. Debe escribir en la ranura inactiva A/B, releer y
validar esquema, contenido y SHA-256 sin alterar la generación activa.

Se recupera la generación válida compatible más reciente y se avisa si hubo
fallos. Una versión futura no se sobrescribe. Si fallan ambas ranuras, se
conservan copias antes de ofrecer reiniciar. Un error de escritura debe ser
visible y permitir reintento. Puntos, siguiente prueba e identificador del
evento se confirman juntos: repetir un evento nunca duplica puntos ni se
consolida media prueba.

## Alcance y evolución

El prototipo valida la conducción; no es el MVP. La versión 1.0 es un juego
de slot 2D para todos los públicos en móviles y tablets. Desde el primer
arranque en modo avión ofrece Crono, Contra máquina y Copa Mesa de Tres.
Brisa, Canto y Duna son gratuitos y pueden correr en cualquiera de las tres
pistas en modo libre. La copa fija el ajuste de serie y empareja, en orden,
Brisa con Óvalo del Faro, Canto con Puerto de Tiza y Duna con Patio de los Arcos.

Quedan fuera de 1.0 las cuentas, anuncios, compras, desbloqueos, editor,
multijugador entre personas, red, analítica remota y backend. Ninguna ampliación
puede retirar el contenido inicial ni exigir comprar o conectarse para terminar
la copa base. No se permite azar monetizado. Los diseños deben ser originales,
sin reproducir vehículos, marcas, pilotos o circuitos reconocibles. Cada activo
debe tener procedencia y licencia documentadas.

## Desarrollo y aceptación

1. **Especificar antes de implementar.** Cada cambio identifica el hito, los
   requisitos RF y ensayos QA aplicables, sus casos límite y la evidencia
   esperada. El plan revisa estos principios antes y después del diseño.
   Las tareas distinguen pruebas automatizadas de comprobaciones en dispositivo.
2. **Empezar por una prueba que falle.** Para cambios de dominio, escribir
   primero el caso reproducible sin ventana y después la implementación mínima.
   H0 empieza con los dos ticks de Brisa en recta y 500 ticks soltando desde
   reposo, no con menús ni arte. El runner debe devolver error al fallar.
3. **Reproducir el entorno.** La base técnica recomendada es Godot 4 estable,
   GDScript tipado y Compatibility. H0 debe fijar versiones exactas, fuentes
   oficiales y hashes de motor y plantillas, además de las herramientas de
   exportación. No se admiten referencias flotantes, dependencias sin aprobar
   ni secretos de firma en el repositorio, los registros o los prompts.
4. **Verificar cada entrega.** La CI debe ejecutar las pruebas en Linux y
   macOS, comparar trazas, exportar Android y compilar el proyecto iOS sin
   publicar. Una prueba fallida, una divergencia o una exportación fallida
   bloquea la entrega. Compilar no demuestra que el control táctil funcione.
5. **Medir antes de lanzar.** Se exige evidencia enlazada para RF-01 a RF-09
   y QA-01 a QA-05, sin bloqueos de estabilidad, progreso, control o equidad.
   La matriz debe identificar dispositivo, SO, compilación, reglas y método.
   Desde instalación limpia en móvil y tablet, probar en modo avión los nueve
   cruces en crono, completar la copa y reabrir para comprobar la persistencia.
   Se deben verificar, entre otros criterios, 10 000 ticks idénticos a
   30/60/120 FPS, p95 de cuadro ≤20 ms y de respuesta táctil ≤100 ms.
   Al menos cuatro de cinco personas nuevas deben completar P01 y explicar
   por qué soltaron en los primeros tres intentos. Son objetivos, no resultados.

## Gobernanza

Esta constitución prevalece sobre planes, tareas y convenciones genéricas.
La [especificación](../../docs/ESPECIFICACION-SLOT.md) define los contratos,
vectores y umbrales completos; la [hoja de ruta](../../docs/ROADMAP-SLOT.md)
ordena las versiones y sus criterios de paso. Si una propuesta contradice un
principio, se corrige o se aprueba una enmienda antes de implementarla.

Cada revisión debe comprobar los principios aplicables y enlazar la evidencia.
Una enmienda requiere una propuesta con motivo, impacto, migración si procede,
actualización de los documentos afectados y aprobación explícita en revisión.
Se registra la fecha y se aplica versionado semántico: MAJOR para retirar o
redefinir principios de forma incompatible, MINOR para añadir obligaciones y
PATCH para aclaraciones sin cambio de conducta.

La versión constitucional es independiente de la del juego. Los valores de
balance son hipótesis que deben medirse. Antes de cambiar el modelo se actualizan
sus reglas, identificador de simulación y pruebas. Los cambios competitivos de
contenido, objetivo o balance exigen revisar el identificador correspondiente
y comprobar la separación de marcas.

**Version**: 1.0.0 | **Ratified**: 2026-12-16 | **Last Amended**: 2026-12-16
