# QA del prototipo US1

**Fecha:** 2026-12-17  
**Estado:** parcial; no equivale a aceptación en dispositivos reales.

## Entorno y resultados

| Prueba | Entorno | Resultado |
| --- | --- | --- |
| Importación y runner | Godot 4.8.stable.official.6b1d9928d, Windows | `PASS: 154 assertions` |
| Exportación Android | Preset de producción arm64, APK debug firmado | Exportación completada |
| Smoke visual de teléfono | AVD Medium_Phone_API_36.0, Android 16/API 36, 1080×2400, x86_64 | Menú y carrera abren; proceso permanece activo |
| Smoke visual de tablet | AVD Medium_Tablet, Android 16/API 36, 2560×1600, página de 16 KB, x86_64 | Menú y carrera abren; proceso permanece activo |

Las capturas de menú y carrera de ambos AVD se entregan por separado y no se
incluyen en el repositorio. La variante x86_64 se generó en una copia temporal
del proyecto solo para estos emuladores; el preset de producción continúa en
arm64.

## Hallazgos

- En el menú, la vista previa de P01/P02 queda debajo de los controles. Durante
  la carrera y los resultados, los selectores de accesibilidad ya no cubren la
  pista.
- El gatillo muestra instrucciones visibles para acelerar y soltar antes de la
  curva; el texto responde al estado pulsado y al ajuste de tamaño.
- El AVD de tablet falló al instalar incrementalmente con un SIGBUS del linker;
  la instalación completa con `adb install --no-incremental` arrancó. La
  biblioteca nativa x86_64 exportada tiene segmentos ELF alineados a 16 KB.
- En el AVD de teléfono SwiftShader registró un error no fatal al enlazar
  `SceneShaderGLES3` por exceder el límite de uniformes; la interfaz 2D siguió
  visible. Debe revisarse en hardware real antes de descartar el aviso.

## Pendiente antes de cerrar T019

No se probaron dispositivos físicos, iOS/iPadOS, toques reales, curva,
recuperación tras salida ni comprensión por personas nuevas sin instrucciones
orales. Por ello, estos smoke tests no demuestran aprendizaje, respuesta táctil
ni aceptación del prototipo; T019 permanece abierta.
