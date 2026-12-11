# ECLOSIÓN — Línea visual

Resumen de la Biblia de diseño y de la línea "Rúnica" de interfaz. Los documentos completos están en el proyecto "TCG" de claude.ai.

## Identidad
- Ilustración pintada de fantasía, luz cinematográfica, brillo propio de cada facción. Una criatura como foco. **Sin texto dentro de las imágenes.**
- Criaturas propias (quimeras que nacen de huevos). Nada de elfos, orcos o dragones genéricos; nada que copie marcos de Hearthstone, Magic, Pokémon o Yu-Gi-Oh!.
- El huevo es la firma del juego: muestra el color de su facción, se agrieta en 3 fases y late.

## Colores de interfaz
- Oro rúnico: `#fff3c4 → #f3d77a → #c9962e → #6b4a12` (acción principal y bordes de prestigio).
- Maná cian `#5ee7ff`, ataque brasa `#ff5a2a`, vida roja (rival) y verde (tú).
- Vidrio oscuro `rgba(12,14,22,.74)` con borde de oro.
- Rarezas: Común `#9aa0aa`, Rara `#2563eb`, Épica `#9333ea`, Legendaria `#eab308`.

## Paleta por facción
| Facción | Colores |
|---|---|
| Volcán | obsidiana, bermellón de lava, brasa naranja |
| Pantano | turba, verde musgo, lima tóxico |
| Cielo | blanco nube, azul lapislázuli, oro viejo |
| Abismo | negro de fosa, azul abisal, cian eléctrico |
| Glaciar | blanco hielo, azul glaciar, cian pálido |
| Bosque Ancestral | verde bosque, corteza, ámbar |
| Cripta | hueso, púrpura crepúsculo, violeta fantasma |
| Dunas | arena dorada, terracota, turquesa |

## Reglas de interfaz
- Una sola acción dorada por pantalla: la siguiente acción recomendada.
- Toda acción lleva icono y texto; el color nunca es el único significado.
- Botones de al menos 44 px de alto en celular.
- Mano en abanico; las cartas jugables brillan y las demás se oscurecen.

## Ilustraciones nuevas (prompt base)
```
Digital fantasy trading card illustration, painterly high-detail concept art, cinematic lighting,
glowing accents, deep atmospheric background, dramatic rim light, clear focal point in the upper half,
no text, no letters, no logo, no card frame, no border, vertical 3:4 composition.
Subject: <criatura>. Setting: <lugar>. Color palette: <paleta de la facción>.
```
Guardar en `assets/art_src/<id>.jpg` y el recorte 600×475 (centrado, 10 % desde arriba) en `assets/cards/<id>.jpg`.
