# Slot de sobremesa · Del prototipo al juego conectado

## Primero: comprobar el gatillo, no construir el garaje

**Prototipo (no es el MVP).** Un Brisa, el Óvalo del Faro y un botón: pulsar da potencia; soltar retiene. Repetir la misma curva en móvil y tablet: entrar a fondo debe sacar el coche de la guía; levantar a tiempo debe permitir pasar. Sin explicar la regla, pedir a quien juega que anticipe qué hará en el siguiente intento. Si no distingue la causa de la salida, ajustar la señal o la respuesta del coche antes de producir más pistas.

## 1.0 · MVP: una copa completa en modo avión

Slot táctil para todos los públicos. Los tres coches ficticios y las tres pistas prediseñadas están disponibles desde el primer arranque. **Orden de construcción:**

1. **Cerrar la conducción.** Separar la simulación del dibujo; probar gatillo, salida y recolocación con las mismas entradas a distintas tasas de imagen. Añadir crono y reintento al Óvalo.
2. **Completar el garaje y las pruebas.** Brisa (monoplaza inspirado en F1), Canto (rally inspirado en Rally2) y Duna (GT inspirado en GT3), todos gratuitos. Óvalo del Faro: esprint con el tablero completo; Puerto de Tiza: tramo abierto con cámara de seguimiento; Patio de los Arcos: tablero completo y regularidad, donde gana quien menos se desvía del tiempo de referencia, no quien llega antes.
3. **Dar sentido a la competición.** La IA local usa el mismo gatillo y las mismas penalizaciones. Alternar carriles entre mangas de circuito; en el tramo, comparar pasadas sobre la misma guía. Encadenar las tres pruebas en la Copa Mesa de Tres y guardar su puntuación sin duplicarla.
4. **Cerrar la sesión de juego.** Récords locales de crono, pausa y reintento; gatillo para ambas manos, texto ampliable y avisos que no dependan del sonido ni del color. Una carrera pausada puede terminarse, pero no bate récords.

**Prueba de salida:** desde instalación limpia y en modo avión, tanto en un móvil como en una tablet, probar los nueve cruces coche/pista en crono, terminar la copa frente a la IA y reabrir el juego. Deben conservarse los ajustes y las marcas válidas; pausar o abandonar no debe crear otra marca. Comprobar que el dedo no tape la siguiente curva. **Fuera de 1.0:** tiendas, cuentas, desbloqueos, editor y red.

## Después del MVP · Qué añadir y cuándo darlo por bueno

| Versión | Construir sobre… | Prueba para dar el paso |
|---|---|---|
| **1.1 · Garaje y pistas gratuitos** | El catálogo y el guardado de 1.0. Añadir un coche y una pista por retos de destreza distintos, con medallas permanentes, sin moneda ni repeticiones obligatorias. | En un perfil nuevo, completar cada reto una vez basta para obtener su premio. Reabrir sin red: los premios siguen disponibles y el contenido inicial nunca estuvo bloqueado. |
| **1.2 · Multijugador de sofá** | Las mangas y resultados locales. Primero, turnos pasando el dispositivo; después, en tablet, dos gatillos independientes en los circuitos. El rally sigue por turnos. | Dos personas terminan el mismo tramo por turnos; en tablet, una levanta su dedo mientras la otra sigue acelerando. El cambio de carril entre mangas no intercambia las puntuaciones. |
| **1.3 · Editor local por piezas** | El formato de pista y sus validadores. Encajar rectas y curvas, colocar salida, controles y meta; guardar en el dispositivo. | Una unión abierta impide correr en un circuito cerrado y se señala en el tablero. Al corregirla, se puede guardar, reabrir y terminar una vuelta. Sin galería pública. |
| **1.4 · Tienda opcional** | El catálogo versionado y las clasificaciones por condiciones. Ofrecer coches y mejoras con precio real visible, compra tras control adulto, restauración y sin azar ni urgencias. | Intentar comprar sin autorización no genera cargo. Restaurar una compra no la cobra otra vez. Un coche mejorado nunca entra en la tabla de serie; sin comprar se sigue pudiendo completar la copa. |
| **1.5 · Rival asíncrono** | Repeticiones reproducibles y reglas versionadas; no depende de la tienda. Empezar por fantasmas en pistas oficiales, con alias no identificativos y sin chat. Validar la traza en servidor antes de publicar la marca. | Sin cobertura se puede correr; al volver, dos reintentos de envío producen una sola marca. Una traza incoherente o de otra versión no entra en la clasificación vigente. |
| **2.0 · Duelo en directo** | Solo después de validar reglas y servicio asíncrono. Emparejar configuraciones compatibles; el servidor decide el resultado y limita mensajes por participante. Mantener el modo local independiente. | Cortar la red durante una manga: si el rival vuelve dentro del margen anunciado, recibe el estado vigente; si no, se aplica el abandono previsto. No hay doble victoria ni se acepta un tiempo final declarado por el cliente. |

**Qué pedir ahora a GitHub Copilot:** «Lee `ESPECIFICACION-SLOT.md`, §§3–4. Propón el cambio mínimo en Godot 4/GDScript para probar solo Brisa en el Óvalo. Empieza por dos pruebas reproducibles: la misma curva a fondo y levantando antes. Describe cómo comprobar el resultado con el pulgar en móvil y tablet. No implementes todavía el garaje, la copa ni servicios en red».
