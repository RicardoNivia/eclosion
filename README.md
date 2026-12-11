# ECLOSIÓN

Juego de cartas coleccionables de monstruos que nacen de huevos. Pones huevos, decides cuándo eclosionan (Cría, Adulto o Alfa) y combates por columnas. Ocho facciones, 131 cartas y huevos sorpresa (gacha).

Hecho con **Godot 4.8** (GDScript).

![Inicio](docs/screenshots/inicio.png)

## Abrir el proyecto
1. Instala Godot 4.8 (estándar, no .NET): https://godotengine.org/download
2. Abre Godot → **Importar** → elige `project.godot` de esta carpeta.
3. Pulsa **F5** para jugar.

## Seguir editando con Claude Code
1. Abre una terminal en esta carpeta.
2. Ejecuta `claude`.
3. Pide cambios en español, por ejemplo: *"agrega el editor de barajas"* o *"haz que el ataque tenga una animación de embestida"*.
4. Con Godot abierto, los cambios se recargan solos; pulsa F5 para probar.

Claude lee `CLAUDE.md`, que explica la estructura y cómo correr las pruebas.

## Pruebas
```bash
godot --headless --path . -s tests/run_tests.gd
```

## Documentos
- `docs/REGLAS.md` — reglas del juego.
- `docs/CARTAS.md` — lista completa de cartas.
- `docs/DISENO.md` — línea visual.
- `docs/ROADMAP.md` — lo hecho y lo que sigue.

| Colección | Huevos | Duelo |
|---|---|---|
| ![](docs/screenshots/coleccion.png) | ![](docs/screenshots/huevos.png) | ![](docs/screenshots/duelo.png) |
