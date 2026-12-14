---
name: calificar-juego
description: Lanza los 4 agentes de prueba de ECLOSIÓN (qa-jugabilidad, qa-novato, qa-veterano, qa-visual) en paralelo para que analicen y califiquen el juego de 1 a 10, comparando con la última versión calificada, y junta sus notas y lo que piden para subirlas. Úsalo cuando el usuario pida calificar, evaluar o probar el juego con los agentes.
---

# Calificar el juego con los 4 agentes

1. **Versión base:** lee `docs/CALIFICACIONES.md`; la versión base es el commit de la última fila (o la que indique el usuario en los argumentos). La versión a evaluar es HEAD de `main`. Si hay cambios sin guardar, avísale al usuario que los agentes evalúan lo que está en git.
2. **Lanza los 4 agentes en paralelo y en segundo plano** (una sola respuesta con 4 llamadas a la herramienta Agent), con `subagent_type` = `qa-jugabilidad`, `qa-novato`, `qa-veterano` y `qa-visual`. A cada uno dile: la versión base, la versión a evaluar, la carpeta temporal de la sesión para sus copias (una subcarpeta distinta por agente) y, si el usuario pidió un foco, ese foco. Recuérdales que no toquen el repo ni el guardado real y que terminen con «qué le falta al juego para subir la nota».
3. **Mientras esperan**, no repitas su trabajo. Avisa al usuario que están corriendo.
4. **Cuando lleguen los 4 informes**, preséntale al usuario en español:
   - Tabla de notas: cada agente, nota anterior → nota nueva, y si subió o bajó.
   - Lo más grave que encontraron (sin repetir lo mismo de dos agentes).
   - **Qué le falta al juego para subir la nota:** junta las propuestas de los 4, quita las repetidas y ordénalas por impacto en la nota y tamaño del trabajo.
   - Un plan recomendado (por bloques) y pregunta qué aplicar.
5. **Actualiza `docs/CALIFICACIONES.md`:** agrega una fila con la fecha, el commit evaluado y las 4 notas, y reemplaza la lista «Lo que pidieron los agentes para subir la nota» por la nueva. Pide permiso antes de hacer commit.
