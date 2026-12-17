# Guía de validación por hito

Esta guía se ejecutará **después** de implementar cada hito. Hoy solo hay documentación de diseño. Desde un clon limpio, usar los binarios oficiales verificados en `tools/toolchain.lock`, con `godot` en PATH y plantillas del mismo parche.

## H0–H1 · Sin ventana

Desde la raíz en PowerShell, detenerse ante cualquier código distinto de cero:

```powershell
godot --version
godot --headless --path . --import
godot --headless --path . --script res://tests/run.gd
```

Contrastar primero la versión con el lock. El runner debe fallar antes de implementar y devolver 0 al pasar. M01 serie en recta desde reposo: pulsar un tick da 40 000 µm/s y 333 µm de avance; soltar el siguiente, 15 000 µm/s y 125 µm adicionales. Soltar desde reposo 500 ticks conserva cero. H1: a radio 0,50 m y agarre 8 m/s², 2 m/s pasa y 2,01 m/s sale. Verificar [orden y recuperación](contracts/race.md).

**RF-10**: mantener la velocidad de prueba durante 24 ticks en cada curva del [contrato](contracts/race.md). Comparar ángulos a izquierda y derecha, pasar directamente de una a otra y comprobar el paso por cero. Repetir con menor radio y con tierra sin superar el límite. Contrastar cada tick a 30/60/120 FPS, incluida pausa, reinicio y salida.

## H2–H4 · Sesión y recuperación

```powershell
godot --path .
New-Item -ItemType Directory -Force build\android
godot --headless --path . --export-debug Android build/android/Slot.apk
adb install -r build\android\Slot.apk
```

Usar un dispositivo autorizado; para instalación limpia emplear un perfil de prueba nuevo, no asumir que `-r` borra datos. Para iPhone/iPad seguir [§7, Xcode y firma](../../docs/ESPECIFICACION-SLOT.md); el proyecto sin firma de CI no se instala.

1. En modo avión repetir P01 a fondo y levantando. Arrastrar fuera, cancelar, usar dos dedos y cambiar de mano. Comprobar [interacción](contracts/ui.md) antes de ampliar contenido.
   Para SC-06 usar además una «S» de prueba con curvas de 0,50 m, agarre 8 m/s² y recta de al menos 0,2 s tras cada curva. Reproducir a 1 y 2 m/s en móvil y tablet. Comprobar cuadro a cuadro el centro del eje delantero sobre la guía, el lado y amplitud de la cola y el tiempo hasta alinearse. Repetir con movimiento reducido.
2. Completar nueve cronos. Pausar uno, perder foco cinco minutos y reanudar: sin tiempo de fondo ni récord. Verificar regularidad 9/10/11 → 2 s.
3. Disputar ambos carriles y rally. Reproducir 3–1, 2–2, 1–3 → título compartido. Probar doble DNF y último tick válido.
4. Interrumpir cada fase del [guardado](contracts/profile.md), repetir confirmación, simular disco lleno, corrupción y esquema futuro. Reabrir: sin doble puntuación, sin pérdida silenciosa y sin sobrescribir datos futuros.

## H5 · Evidencia del candidato

Registrar en la matriz de [§9](../../docs/ESPECIFICACION-SLOT.md) build, reglas, dispositivo, SO, frecuencia, estado térmico, método, intentos y enlaces a resultados. Incluir Android e iOS/iPadOS, teléfono compacto, tablet, 4:3, 20:9 y gama baja compatible.

- QA-01: comparar 10 000 ticks a 30/60/120 FPS en Linux, Android y Apple. Exigir igualdad por tick.
- QA-02: diez minutos por vista y equipo, 50 toques filmados a alta velocidad. Aplicar ambos p95 de SC-03.
- QA-03: 20 repeticiones por circuito y coche con entradas equivalentes por guía; cero diferencia y mismas salidas. Contrastar rally sobre una única guía.
- QA-04: ejecutar los casos anteriores, incluida llamada entrante y cierre entre mangas, y verificar todos los RF con evidencia.
- QA-05: cinco participantes nuevos con consentimiento, observaciones anónimas, sin guía oral. Exigir SC-01 y SC-05.

Bloquear si faltan mediciones, falla un umbral o existen defectos bloqueantes. Registrar el primer fallo reproducible con pasos y traza sin datos personales.
