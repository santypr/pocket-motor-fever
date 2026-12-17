# Contrato de perfil local

`load` devuelve perfil válido, recuperación con aviso, inicio limpio si no existen datos, oferta de reinicio con copias si ambas ranuras son ilegibles o sesión sin escritura ante versión futura. No confundir error de lectura con primera instalación.

`commit` recibe preferencias confirmadas o un resultado final junto con el progreso derivado. Devuelve generación confirmada, evento ya confirmado sin cambios o error explícito reintentable.

1. En `user://slot/` cada ranura A/B contiene `schema_version`, `generation`, carga útil y SHA-256 de sus bytes exactos. Al arrancar escoger la mayor generación válida compatible; proteger versiones futuras. El hash detecta corrupción, no acredita legitimidad.
2. Preparar en el mismo directorio una generación superior para la ranura inactiva. Cerrar, releer y verificar tamaño, tipos, rangos y hash antes de sustituirla. Nunca modificar la activa en esa operación. Al migrar transformar en memoria y conservar la generación previa.
3. Confirmar puntos, victorias, siguiente índice e identificador de prueba procesado en la misma operación. Repetir identificador no suma. Si falla, mantener la anterior, mostrar «Resultado aún no guardado» y reutilizar el identificador al reintentar.
4. Clave competitiva: modo + prueba/objetivo + pista/revisión + carril + coche/ajuste + reglas/balance + ayudas de conducción. Mano, texto, contraste, sonido y vibración no crean tablas. Solo reemplazar por mejor puntuación elegible, conservar intento en empate y archivar incompatibles sin reclasificarlos.
