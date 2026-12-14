# Calificaciones del juego

Historial de notas de los agentes de prueba (`.claude/agents/qa-*.md`). Se lanzan juntos con el comando `/calificar-juego`. La última fila de cada tabla es la versión con la que se compara la próxima revisión.

| Fecha | Versión (commit) | Jugabilidad (qa-jugabilidad) | Experiencia novato (qa-novato) | Veterano (qa-veterano) | Presentación (qa-visual) | Notas |
|---|---|---|---|---|---|---|
| 2026-12-14 | 0114f1c | 6 | 5,5 | — | — | Antes de las revisiones: Pisotón y Maldición dominantes, 7 cartas muertas, Incubar desperdiciado, consejo tapando el inspector. |
| 2026-12-14 | 2747321 | 7 | 6,5 | — | — | Cambio de mano inicial, rediseño de cartas débiles, facciones a 4,3 puntos entre la mejor y la peor, Fácil para el primer duelo. |
| 2026-12-14 | 57ccab3 | 7 | 7 | 6,5 | 6,5 | Duelo más claro (un solo dorado, mano inicial guiada); Rana y Liche reforzadas pero casi no entran en las barajas automáticas. Primera nota de veterano y de presentación. |

## Lo que pidieron los agentes para subir la nota (pendiente)
Ordenado por impacto en la nota y tamaño del trabajo:
1. **Botón dorado que proponga Incubar** cuando no quedan cartas jugables (vale ~10 puntos de victoria al novato). Pequeño.
2. **Recomendación honesta al hacer nacer en peligro**: si ninguna forma aguanta, recomendar lo que haría el bot y nunca dejar la Cría primera (única regresión). Pequeño.
3. **Recalcular `peso`** de todas las cartas con un script (Bosque sola 46,7 → 51,3 % probado; Rana, Liche, Ciénaga, Tortuga, Ciempiés casi nunca entran). Pequeño.
4. **Primer duelo que se gane** (~65–70 % siguiendo el botón; hoy 50 %): Fácil más blando mientras dura el tutorial. Pequeño a medio.
5. **Errores de reglas y textos**: Cráneo Maldito no revive a quien ya revivió; Veneno contra Alfa de Glaciar hace 2; el congelado no se ve en el turno que no ataca; Batirreina y Corriente Abisal; detalles de REGLAS.md. Pequeño.
6. **Pulido del duelo**: inspector siempre al día; «Atacar con todos» dorado cuando hay atacantes; consejo y fases sin tapar los mazos; caja de elección fuera de las casillas; panel de sonido que se cierra al navegar. Pequeño.
7. **Pantallas que se adaptan**: Huevos, Barajas e Inicio sin 1600/800 fijos; tablero sin borde negro en pantallas anchas. Medio.
8. **Cartas legibles en cuadrículas y teléfono**: modo compacto de CardView y ver la carta al tocar. Medio.
9. **Bot de Difícil que piense** (golpe final, provocar trampas, planear maná, mirar un paso adelante). Medio a grande.
10. **Más decisiones**: elegir objetivo de los efectos al nacer y de Alfa; que esperar al Alfa valga más (vida de huevos o Incubar). Medio.
11. **Cartas flojas**: Gólem, Tormenta, Esfinge, Yeti, Araña, Tortuga, Esporas. Pequeño.
