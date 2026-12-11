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
- Duelo con interfaz profesional: paneles de jugador con vida y maná, fases, inspector de cartas y mano en abanico con arrastrar y soltar.
- Animaciones de combate (carga, rastro de luz, impacto con onda expansiva, contraataque) y eclosión dramática (temblor, grietas que arden, esquirlas, pilar de luz; el Alfa con anillos rúnicos y destello). El turno del rival se anima jugada por jugada; hechizos y trampas se muestran en el centro.
- Sonido y música sintetizados (`tools/gen_audio.py`), con volumen de música y efectos guardado.
- Editor de barajas (30 cartas, 2 facciones, 3 copias, solo cartas propias, curva de maná, autocompletar) y elección de baraja al empezar el duelo.

## Siguiente
1. **Modos:** campaña de 8 jefes, Arena (draft de 15 elecciones), desafío semanal.
2. **Pase de batalla** de 30 niveles, gratis y de pago, con 7 cartas exclusivas (ya están en los datos con `"pass": true`).
3. **Servidor Nakama + PostgreSQL:** cuentas, billetera, colección y gacha en el servidor (ver documento de arquitectura en claude.ai).
4. **Exportación:** web, Android (Google Play), iOS y PC; compras dentro de la app.
