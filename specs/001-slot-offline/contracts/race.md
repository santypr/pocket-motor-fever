# Contrato de carrera · sim2

Autoridad: [§§4–5](../../../docs/ESPECIFICACION-SLOT.md). `RaceSim.step(InputFrame(tick, pressed))` devuelve instantánea inmutable y eventos ordenados. Una entrada por participante y tick, sin acceso a escenas, archivos ni red.

1. Asignar cambios al próximo tick no procesado, último estado recibido prevalece. Sin propietario vale cero. Registrar estados cuantizados. Ignorar entradas de cuenta atrás y exigir pulsación nueva en verde. Si hay espera, consumir un tick inmóvil.
2. Con potencia `v1=min(vmax,v+floor(a/120))`; al soltar `v1=max(0,v-floor(retencion/120))`. Avance tentativo `floor(v1/120)`, sin compensar restos de división. No usar flotantes en decisiones.
3. Recorrer cada subtramo de `(s,s+ds]`, incluso curvas atravesadas en un solo paso. En curva hay salida solo si `v1² > r_um × floor(agarre_base × factor/1000)`. En coincidencia, primero salida de guía, después control, finalmente meta.
4. En fallo conservar controles válidos y último punto seguro no anterior al inicio del tick. Descartar resto, poner velocidad a cero, emitir un `Deslot`, esperar los 120 ticks siguientes sin recargo adicional y exigir soltar y volver a pulsar si seguía abajo. Sin fallo confirmar avance, trasladar sobrante a la vuelta siguiente y emitir parciales, vueltas y llegada por índice de puerta. No contar la salida inicial.
5. Tiempo desde tick 1, incluida espera y excluidas pausas y cuenta atrás. Procesar llegada antes del límite en 21 600. Solo presentación convierte con `floor(1000*ticks/120)` a `mm:ss.mmm`. El adaptador calcula deuda con reloj monótono; a más de 24 ticks detener en el último confirmado y ofrecer práctica. Reiniciar referencia temporal al reanudar.

### Derrape trasero · RF-10

Tras el paso 4 y antes de publicar la instantánea, actualizar `drift_mdeg` una sola vez por tick de marcha. Usar el último subtramo recorrido con éxito, sin omitir la comprobación de salida en los anteriores. El ángulo mide cuánto gira el morro respecto a la tangente; positivo hacia la derecha, por lo que la trasera se desplaza a la izquierda.

- En curva segura, `objetivo = turn × floor(24000 × v1² / (r_um × agarre_efectivo))`. Dividir antes de aplicar el signo. Con los topes admitidos el numerador no supera 6×10¹⁷. Si el agarre efectivo es cero y hay avance en curva, ya se habrá resuelto la salida sin dividir.
- En recta o sin avance, objetivo cero. Si el objetivo cambia de signo respecto al ángulo actual, apuntar primero a cero. Acercarse al objetivo hasta 1000 miligrados por tick sin sobrepasarlo. Desde 24° se recupera la alineación en 24 ticks de recta (0,2 s).
- Inicio, reinicio y `Deslot` fijan cero, también durante espera y rearme. Pausa y cuenta atrás de reanudación conservan el valor. Ni el ángulo ni su velocidad de recuperación intervienen en los pasos 1–5.

**Vectores de equilibrio**: radio 0,50 m y agarre efectivo 8 m/s², a 1 m/s corresponden 6° y a 2 m/s, 24°; invertir el giro invierte el signo. A 2,01 m/s no hay transición previa obligatoria: una sola salida y ángulo cero.

### Competición y reproducción

**IA**: decidir cada seis ticks, sin azar, solo el bit de potencia. Anticipar distancia de frenada `(v²−v_obj²)/(2×retención)` para objetivo del 90 % del límite siguiente, histéresis del 3 %; comparar con enteros sin raíz flotante. En P03 ajustar al tiempo y distancia restantes sin superar el objetivo seguro. En rally simular antes de salir y revelar parciales solo al alcanzar el control.

**Clasificación**: P01/P02 minimizan ticks; P03 suma `abs(ticks_vuelta−referencia)` por vuelta. Sumar ambas mangas en circuitos contra IA. Igual entero significa empate, sin desempate visual. Aplicar DNF, puntos 3/2/1/0 y desempate de [US3](../spec.md). Reintentar crea otra carrera, no otro resultado de la anterior.

**Reproducción**: fijar configuración y entradas. Serializar por tick en orden fijo los enteros (incluido `drift_mdeg` tras la velocidad), indicadores y eventos del [estado](../data-model.md), sin poses de pantalla ni hora. Comparar hash por tick y reportar primera diferencia con entrada y estado. No aceptar solo coincidencia del tiempo final.
