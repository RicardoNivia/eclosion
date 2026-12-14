# ECLOSIÓN — Reglas del juego

## Objetivo
Cada jugador empieza con **24 de vida** (**27** si su baraja es de una sola facción). Gana quien deje al rival en 0.

## Barajas
- **30 cartas**, de **hasta 2 facciones**, con **máximo 3 copias** de cada carta (**2** si es Legendaria).
- Para que toda baraja se pueda jugar: **al menos 12 monstruos**, y como máximo **12 hechizos**, **8 trampas** y **4 reliquias**. Los números están en `game_config.gd`.
- Solo se usan cartas de la colección del jugador.
- Mano inicial: 4 cartas quien empieza, 5 quien va segundo; además, el primer huevo de quien va segundo empieza con 1 turno de incubación. Cambio de mano inicial: antes del primer turno cada jugador puede devolver al mazo las cartas que quiera y robar otras tantas (las devueltas no pueden volver en ese robo). Mano máxima: 6 (con la mano llena eliges qué carta descartar antes de robar).

## Tablero
- 3 columnas por jugador. Cada columna tiene un **terreno** de una facción: los monstruos de esa facción ganan +1 de ataque ahí. Para cada columna se sortea un jugador y luego una de sus facciones.
- Hasta 5 **runas** (trampas boca abajo) por jugador.

## Turno
1. **Eclosión:** cada huevo suma 1 turno de incubación y +1 de vida. Con 1 o 2 turnos puedes hacerlo nacer como **Cría** (1) o **Adulto** (2). Con 3 turnos nace solo como **Alfa**, con **+1 de ataque** extra sobre lo que dice la carta (premio por esperar). Si un efecto (Calor del Nido, Semilla, Araña…) lleva un huevo a 3 turnos, nace como Alfa en el acto.
2. **Robo:** robas 1 carta (no en el primer turno de la partida). El maná sube 1 por turno, hasta 5.
3. **Principal:** juega cartas pagando maná.
   - **Monstruo** (cuesta según su rareza: Común y Rara 1 maná, Épica y Legendaria 2; Dragón Osario, Reina del Glaciar, Hidra y Ave Aurora 3): se pone como huevo en una columna vacía. El huevo tiene 3 de vida (4 con Coraza) y queda **protegido** hasta tu siguiente turno: los ataques a esa columna pasan directo al jugador.
   - **Hechizo:** efecto inmediato.
   - **Trampa:** se coloca boca abajo en una runa (1 por turno). Se activa sola.
   - **Reliquia:** se equipa a un monstruo nacido.
   - **Incubar** (2 de maná, una vez por turno): un huevo tuyo con 0 o 1 turnos avanza 1 turno. Si llega a 3, nace como Alfa al empezar tu próximo turno. Un huevo con 2 turnos no se puede incubar: ya nace Alfa en tu próximo turno.
4. **Batalla:** cada monstruo ataca lo que tenga **justo enfrente** en su columna (monstruo o huevo). Si la columna rival está vacía (o el huevo está protegido), golpea al jugador. Los dos se hacen daño a la vez.
5. **Fin.**

Si el mazo se acaba, cada robo hace daño creciente (1, 2, 3…).

## Vínculos
Con **2 o más monstruos nacidos de la misma facción** se activa su Vínculo (ver `CARTAS.md`).

## Palabras clave
| Clave | Efecto |
|---|---|
| Prisa | El huevo empieza con 1 turno de incubación. |
| Vuelo | Ataca directo al rival, salvo que enfrente haya un monstruo con Tentáculos. |
| Coraza | El huevo tiene 4 de vida. |
| Veneno | Destruye al monstruo con el que combate (salvo que aún tenga su Esquiva); contra un Alfa hace al menos 3 de daño. |
| Tentáculos | Bloquea a los voladores. |
| Furia | +1 de ataque cada vez que recibe daño y sobrevive. |
| Regenera | Recupera toda su vida al inicio de tu turno. |
| Esquiva | Ignora el primer daño que recibe (una vez por vida). |
| Devorar | Al destruir un monstruo atacando, gana +1/+1. |
| Congelar | El monstruo dañado (o que lo daña) no ataca en su próximo turno. Los huevos no se congelan. |
| Crecer | +1 de ataque al inicio de tu turno (máximo +2). |
| Revivir | La primera vez que muere vuelve como huevo con 1 turno. |
| Saqueo | Al dañar al rival directamente, robas 1 carta. |

## Huevos (gacha)
Cada huevo trae 5 cartas: Legendaria 1,5 %, Épica 6,5 %, Rara 22 %, Común 70 %. Siempre al menos una Rara. Legendaria asegurada a los 40 huevos sin una.
Acabados: Brillante 9 %, Full Art 2,5 %, Alfa Animada 6 % de las Épicas y Legendarias.

## Recompensas
Ganar: 150 gemas. Perder: 40 gemas. Huevo: 100 gemas.
