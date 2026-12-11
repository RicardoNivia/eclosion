# ECLOSIÓN — Hoja de ruta en Godot

## Hecho (v0.1)
- Proyecto Godot 4.8 (Compatibility), datos de las 131 cartas e ilustraciones.
- Motor de reglas completo portado del prototipo web, con bot y pruebas automáticas (simulación de partidas).
- Inicio con fondo animado (paneo, niebla, huevos que laten, brasas, pájaros, paralaje).
- Render de carta con marco ornamental y brillo holográfico.
- Colección con filtro por facción y vista ampliada.
- Huevos (gacha) con probabilidades, pity, reverso y volteo de cartas.
- Duelo jugable contra el bot (primera versión 2D).
- Tablero 3D del duelo: mesa de piedra con borde de oro, zonas rúnicas por terreno, braseros, huevos 3D que se agrietan, monstruos como cartas acostadas, mazo y runas en pila, embestida al atacar y destello al recibir daño.

## Siguiente
1. **Duelo con mejor calidad:** animaciones de ataque, eclosión con grietas, partículas por facción, mano en abanico con arrastrar y soltar, orbe de fase, orbes de vida y cristales de maná (ver `DISENO.md`).
2. **Editor de barajas** (30 cartas, 2 facciones, 3 copias, solo cartas propias).
3. **Modos:** campaña de 8 jefes, Arena (draft de 15 elecciones), desafío semanal.
4. **Pase de batalla** de 30 niveles, gratis y de pago, con 7 cartas exclusivas (ya están en los datos con `"pass": true`).
5. **Sonido y música.**
6. **Servidor Nakama + PostgreSQL:** cuentas, billetera, colección y gacha en el servidor (ver documento de arquitectura en claude.ai).
7. **Exportación:** web, Android (Google Play), iOS y PC; compras dentro de la app.
