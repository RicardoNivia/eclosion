# Calificaciones del juego

Historial de notas de los agentes de prueba (`.claude/agents/qa-*.md`). Se lanzan juntos con el comando `/calificar-juego`. La última fila de cada tabla es la versión con la que se compara la próxima revisión.

| Fecha | Versión (commit) | Jugabilidad (qa-jugabilidad) | Experiencia novato (qa-novato) | Veterano (qa-veterano) | Presentación (qa-visual) | Notas |
|---|---|---|---|---|---|---|
| 2026-12-14 | 0114f1c | 6 | 5,5 | — | — | Antes de las revisiones: Pisotón y Maldición dominantes, 7 cartas muertas, Incubar desperdiciado, consejo tapando el inspector. |
| 2026-12-14 | 2747321 | 7 | 6,5 | — | — | Cambio de mano inicial, rediseño de cartas débiles, facciones a 4,3 puntos entre la mejor y la peor, Fácil para el primer duelo. |
| 2026-12-14 | 57ccab3 | 7 | 7 | 6,5 | 6,5 | Duelo más claro (un solo dorado, mano inicial guiada); Rana y Liche reforzadas pero casi no entran en las barajas automáticas. Primera nota de veterano y de presentación. |
| 2026-12-14 | e011fb9 | 7 | 8 | 6,5 | 7 | Vida 24 y Alfa +1/+1 (partidas de 6,2 rondas, 15 % cortas, 34 % remontadas), tutorial guiado (Fácil 68 % siguiendo el dorado), cartas compactas, golpes con peso. Esperar al Alfa ahora domina (52,5 % contra 37 % de jugar rápido) y el bot no lo sabe; 4 errores de reglas siguen y salió 1 nuevo. |

## Lo que pidieron los agentes para subir la nota (pendiente)
Ordenado por impacto en la nota y tamaño del trabajo (revisión de e011fb9):
1. **Esperar al Alfa sin dominar**: `ALFA_HP := 0` (probado: esperar 48,5 % frente a 49,2 % del bot, resto igual) y que el bot espere más en `bot_hatch` y sume `ALFA_ATK` en `threat()`. Pequeño. (jugabilidad, veterano)
2. **Errores de reglas**, cada uno con su prueba: vida máxima del Alfa sin el +1 (regresión: Regenera, Vínculo Abismo); Cráneo Maldito con monstruo ya revivido; Veneno contra Alfa de Glaciar hace 2; congelado invisible el turno que no ataca; Batirreina Alfa contra Corriente Abisal; Búho con Espejo; Semilla al nacer Alfa; texto de Congelar; restos de vida 20 en Oasis y `config.hp`. Pequeño. (veterano)
3. **Huevos, Barajas e Inicio adaptables**: «Continuar» tapa las cartas en tableta; etiquetas «NUEVA» enormes en la tanda de 10; nombre de la vitrina cortado. Medio. (visual)
4. **Letra táctil mínima de 16**: pie de los paneles de jugador, fases, registro, botones de eclosión, avisos, bienvenida y Huevos; carta del inspector en modo compacto; sin recortar el texto de la mano inicial. Pequeño. (novato, visual)
5. **Recalcular `peso`** con un script reproducible: correlación 0,18 con el valor medido; Ciénaga, Ciempiés y Tortuga nunca entran; Pantano y Dunas abajo. Medio. (jugabilidad, veterano)
6. **Caja de elección fuera de las casillas** (unida a la barra de indicación) y **«Atacar con todos» dorado**. Pequeño. (novato, visual)
7. **Del tutorial al primer duelo sin saltos**: saltar «Preparar duelo» la primera vez, explicar la vida 27, consejo en la mano inicial; el aro de Llamarada marca solo el objetivo que muere; explicar la vida y la protección de los huevos. Pequeño. (novato)
8. **Tablero sin borde negro** en 20:9 y 21:9, y **panel de sonido que se cierra** al navegar. Pequeño a medio. (visual)
9. **Bot de Difícil con cerebro propio** (golpe final, mirar un paso adelante, planear Incubar, guardar remoción para el Alfa) y un escalón entre Fácil (68 %) y Normal (30 %). Medio. (veterano, novato, jugabilidad)
10. **Facciones dentro de 4 puntos**: Dunas y Pantano abajo, Abismo arriba (53,8 %). Pequeño, después del punto 5. (veterano, jugabilidad)
11. **Más decisiones**: elegir el objetivo de los efectos al nacer y de Alfa; alguna razón para jugar rápido (`CRIA_RUSH` o Vínculo de Volcán). Medio. (todos)
