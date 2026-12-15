# ECLOSIÓN — guía para Claude Code

Juego de cartas coleccionables (TCG) de monstruos que nacen de huevos, con gacha. Motor: **Godot 4.8**, lenguaje **GDScript**, renderizador **Compatibility** (funciona en web, Android, iOS y PC).

El dueño del proyecto habla español: responde, comenta el código y escribe los textos del juego en **español**.

## Cómo probar

```bash
# Pruebas del motor de reglas (datos, barajas, reglas y 144 partidas simuladas). Deben pasar siempre.
godot --headless --path . -s tests/run_tests.gd

# Capturas de pantalla (necesita pantalla; en Linux sin pantalla usar xvfb-run)
xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s tests/screenshots.gd
# → docs/screenshots/*.png

# Abrir el juego
godot --path .          # o abrir project.godot en el editor y pulsar F5
```

Corre `tests/run_tests.gd` después de cada cambio en `scripts/engine/` o en `data/cards.json`.

## Estructura

| Carpeta | Contenido |
|---|---|
| `data/cards.json` | **Fuente de verdad** de las 131 cartas, facciones, vínculos, palabras clave (`keyword_names` y su descripción en `keyword_text`) y paleta. |
| `scripts/engine/` | Reglas puras, sin interfaz: `game.gd` (motor y bot), `spells.gd` (hechizos), `rules.gd` (barajas, gacha), `ent.gd`, `player_state.gd`, `game_config.gd` (números de balance), `data.gd` (carga de datos), `store.gd` (guardado local). |
| `scripts/ui/` | Interfaz construida por código: `main.gd` (raíz y navegación), `home_screen.gd`, `modes_screen.gd` (botón JUGAR: modos de juego; `MODES` y `TUTORIAL_STEPS`, los que no existen salen «Próximamente»; todo salvo el tutorial se desbloquea al terminarlo), `collection_screen.gd`, `eggs_screen.gd` (gacha), `duel_screen.gd` (duelo, UI 2D y flujo del turno), `duel_hud.gd` (panel de jugador con vida y maná, fases del turno e inspector de cartas), `board_3d.gd` (tablero 3D del duelo: mesa, zonas, huevos 3D y cartas acostadas; se dibuja en un SubViewport detrás de la UI), `card_view.gd` (render de carta), `decks_screen.gd` (editor de barajas), `sfx.gd` (sonido y música: `Sfx.play("golpe")`, `Sfx.music("duelo")`, panel de volumen), `animated_bg.gd` (fondo animado), `egg_view.gd`, `ui_kit.gd` (estilos). |
| `scripts/ui/ds.gd` | **Sistema de diseño "Nácar del Nido"** (clase `DS`): colores (`DS.AMBER`, `DS.INK_900`…), fuentes, iconos SVG, botones `DS.btn(texto, variante, icono)` (primary, play, secondary, ghost, danger, chip), paneles `DS.glass`, `DS.Pill`, `DS.Bar`, logo y animaciones (`DS.enter`, `DS.stagger`, `DS.pop`). Úsalo para toda interfaz nueva. |
| `scripts/ui/title_screen.gd`, `login_screen.gd` | Portada inicial (`assets/ui/portada.png`) e inicio de sesión. |
| `scripts/ui/marcos.gd` | Marcos de carta por facción (`assets/ui/marcos/<facción>.png`, recortados desde `assets/ui/marcos/src/` con `tools/gen_marcos.gd`). `Marcos.LAYOUT` dice dónde van arte, nombre, gemas y texto; sin marco propio se usa `generico`. |
| `scripts/ui/boards.gd` | Lista de tableros del duelo (`Boards.LIST`) con la posición de sus casillas; `Store.settings.tablero` = "azar" o un id. Si el tablero tiene `terrain_tiles`, `Board3D._paint_terrain` pinta en cada casilla el terreno de su columna (`assets/ui/terrenos/<facción>.png`, generados con `tools/gen_terrenos.gd`). |
| `scripts/net/net.gd` | Cuenta y guardado en la nube contra Nakama (API REST). `Store.on_saved` avisa a `Net` sin que el motor dependa de la red. |
| `server/` | Servidor: Nakama + PostgreSQL con Docker. Arranca con `cd server && docker compose up -d` (copia `.env.example` a `.env`; `.env` no se sube a git). Consola en http://localhost:7351. |
| `shaders/` | `foil.gdshader` (brillo holográfico), `animated_bg.gdshader` (paneo, niebla y huevos que laten), `board_image.gdshader` (dibuja la ilustración del tablero sin deformarla y recibe sombras), `board_zone.gdshader` (zonas rúnicas), `egg3d.gdshader` (huevo 3D con grietas). |
| `assets/cards/` | Ilustración de cada carta, 600×475, nombre = id de la carta. |
| `assets/art_src/` | Ilustraciones originales en alta (896×1200) cuando existen. |
| `assets/ui/` | Fondo, marco de carta, reverso, icono y `tablero.png` (ilustración del tablero del duelo; las casillas se ubican con `MON_PX`, `RUNA_PX` y `DECK_PX` en `board_3d.gd`). |
| `assets/audio/` | Efectos y música en WAV, generados por `tools/gen_audio.py` (sintetizados, sin licencias). Para cambiar uno, reemplaza el archivo con el mismo nombre. |
| `assets/eggs/` | Diseños de huevo (piedra, rúnico, dorado) que `board_3d.gd` pega sobre el huevo 3D; `CLAN_EGG` dice qué diseño usa cada facción. |
| `tests/` | `run_tests.gd` (pruebas) y `screenshots.gd` (capturas). |
| `docs/` | `REGLAS.md`, `CARTAS.md` (generado), `DISENO.md`, `ROADMAP.md`, capturas. |
| `tools/` | `gen_logo.gd` recorta `assets/ui/logo.png` y `logo_emblema.png` desde la portada; `gen_cartas_md.py` regenera `docs/CARTAS.md` desde el JSON; `gen_audio.py` regenera los sonidos. |

## Reglas de trabajo

- **Animaciones del duelo:** `DuelScreen._flush()` es una corrutina que reproduce los eventos en orden (`atk` espera a `Board3D.attack`, `hatch` a `Board3D.hatch_fx`); mientras dura, `anim` bloquea los toques. El bot juega paso a paso con `bot_hatch_one`, `bot_prepare`, `bot_main_step` y `bot_attack_step` (los mismos que usa `bot_full_turn`).
- **El motor no toca la interfaz.** `Game` emite eventos en `g.ev` (`log`, `dmge`, `dmgp`, `hatch`, `egg`, `kill`, `trap`, `spell`, `atk`, `freeze`…) y la UI los consume con `_flush()`. Mantén esa separación: el futuro servidor (Nakama) usará el mismo motor.
- **Las cartas se editan en `data/cards.json`.** Para una carta nueva: agrega el objeto, su ilustración en `assets/cards/<id>.jpg`, y si es hechizo su efecto en `spells.gd` (`TARGETS`, `run` y `bot_options`). Las trampas viven en `game.gd` (`trap_atk`, `trap_egg`, `trap_hatch`, `trap_spell`, `trap_relic`, `kill`). Los efectos al nacer usan `hfx`, los de Alfa usan `alfa`, las reliquias usan `rl`.
- **Economía (`store.gd`):** las copias por encima de 3 se vuelven oro (`DUST`) y con oro se crean cartas (`CRAFT`, `craft`); `finishes` guarda los acabados; `duel_prize` paga los duelos con tope diario (`daily`); la tanda de 10 huevos asegura una Épica. El coste de los monstruos va por rareza en `cards.json` (C 1 · R 1 · E 2 · L 2, salvo Dragón Osario, Reina del Glaciar, Hidra y Ave Aurora a 3).
- **Facciones desbloqueables:** un jugador nuevo elige 2 facciones (`Store.choose_start`, pantalla de bienvenida en `home_screen.gd`) y cada día el jugador elige otra para desbloquear (`Store.gift_ready`, `claim_gift`, panel `_pick_gift` en `home_screen.gd`). Las partidas anteriores tienen las 8 (`Store.unlocked`).
- **Duelo:** `DuelScreen.DIFICULTAD` (quien nunca eligió empieza en Fácil: `_dif_key`) (Fácil/Normal/Difícil = nivel del bot y facciones del rival), `COACH` (consejos de primera vez, `Store.settings.tuto`) y `HOW_TO` (panel «?»). `_layout()` ubica la interfaz según el tamaño real de pantalla (usa `_vw()`/`_vh()`, no 1600×900 fijos).
- **Límites de baraja:** `GameConfig` (`DECK_SIZE`, `MAX_COPIES`, `MAX_LEGEND_COPIES`, `MIN_MONSTERS`, `MAX_SPELLS`, `MAX_TRAPS`, `MAX_RELICS`); `Rules.deck_error`, `can_add` y `auto_deck` los respetan.
- **Pantallas táctiles:** `DS.touch` (móvil o pantalla táctil) agranda textos (mín. 16) y botones (mín. 56 px de alto); colección y barajas usan cartas más grandes.
- **Tutorial guiado** (`scripts/ui/duel_tutorial.gd`, clase `DuelTutorial`): duelo armado con `Game` opts `ordered` (se roba en el orden de la lista), `first`, `terrain` y `hp`. Es un **guion fijo** de pasos numerados (`_script()`: turno, texto, blancos, `allow`, `done`, `need`): lo demás se oscurece, una flecha marca dónde tocar y `DuelScreen._tut_ok` bloquea toda acción que el paso no pida; el último paso (`free`) acompaña hasta el final sin bloquear. Se abre con `main.go("tutorial")` desde la pantalla de modos (`Store.settings.tutorial` = "pendiente" → "hecho" o "saltado"; solo "hecho" desbloquea los demás modos); paga `REWARD` gemas la primera vez.
- **Mano inicial:** al empezar el duelo `DuelScreen._show_mulligan` deja marcar cartas para cambiarlas (`Game.mulligan`); el rival usa `bot_mulligan` (devuelve cartas de coste 3+ o todo si no tiene monstruos baratos). `Game.simulate` lo aplica a ambos salvo `opts.mulligan = false`.
- **Incubar** (`GameConfig.RULE_INCUBAR`, activa): por `INCUBAR_COST` de maná, una vez por turno, un huevo con 0 o 1 turnos avanza 1 turno (`Game.incubar`; con 2 ya nace Alfa sin ayuda); si llega a 3 nace Alfa al empezar el próximo turno. Botón «Incubar» en la fase principal (`DuelScreen._on_incubar`); el bot la usa en `bot_main_step`.
- **Reglas en estudio:** `RULE_LATERAL` (ataque lateral) y `CRIA_RUSH` están apagadas; se encienden por partida con `opts` (`lateral`, `cria_rush`) para simularlas. La UI no las muestra.
- **Barajas automáticas:** `Rules.auto_deck` y `starter_deck` eligen por `peso` (campo de `cards.json` = copias × 10 en la mejor baraja de cada facción; se regenera con `godot --headless --path . -s tools/gen_peso.gd` cuando cambian las cartas). `auto_deck_simple` es el constructor sin pesos que usa el rival en Fácil.
- **Balance:** los números globales están en `game_config.gd`. Tras un cambio de balance, corre las pruebas y revisa la línea "Simulaciones" (victorias por facción).
- **UI construida por código**, no en escenas `.tscn`: así Claude puede leer y cambiar todo. La única escena es `scenes/main.tscn`.
- Textos visibles al jugador en español neutro, sin jerga técnica.
- Al formatear cadenas con `%`, escribe `%%` para un signo de porcentaje literal.
- `set_anchors_preset(FULL_RECT)` no cambia el tamaño: usa `set_anchors_and_offsets_preset`.
- La línea visual (oro rúnico, vidrio oscuro) está en `docs/DISENO.md`.

## Agentes de prueba

Cuatro agentes en `.claude/agents/` analizan y califican el juego de 1 a 10 como distintos tipos de jugador: `qa-jugabilidad` (equilibrio por simulación), `qa-novato` (jugador nuevo, juega por la interfaz), `qa-veterano` (reglas, combos, robustez y bot) y `qa-visual` (presentación en varias pantallas). Siempre terminan con lo que le falta al juego para subir la nota. Se lanzan juntos con `/calificar-juego`; el historial de notas está en `docs/CALIFICACIONES.md` y sus scripts en `tests/qa/`.

## Pendiente (ver docs/ROADMAP.md)

Pase de batalla, modos (campaña, arena, desafío semanal), servidor Nakama, compras dentro de la app y exportación a móvil.
