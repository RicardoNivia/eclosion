"""Genera docs/CARTAS.md a partir de data/cards.json."""
import json, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
d = json.loads((root / "data/cards.json").read_text(encoding="utf-8"))
out = ["# ECLOSIÓN — Lista de cartas", "", "Generado desde `data/cards.json` (no editar a mano: edita el JSON y vuelve a generar con `python3 tools/gen_cartas_md.py`).", ""]
out += ["## Palabras clave", "", "| Clave | Nombre |", "|---|---|"] + [f"| `{k}` | {v} |" for k, v in d["keyword_names"].items()] + [""]
for k in d["clans"]:
    out += [f"## {d['clan_names'][k]}", "", f"**Estilo:** {d['clan_styles'][k]}  ", f"**Vínculo:** {d['bonds'][k]}", "",
            "| id | Carta | Tipo | Rareza | Coste o formas | Texto |", "|---|---|---|---|---|---|"]
    for c in d["cards"]:
        if c["clan"] != k:
            continue
        st = " · ".join(f"{a}/{b}" for a, b in c["forms"]) if c["type"] == "monstruo" else (f"{c['cost']} maná" if c["type"] != "trampa" else "—")
        out.append(f"| `{c['id']}` | {c['name']}{' (pase)' if c.get('pass') else ''} | {d['type_names'][c['type']]} | {d['rarity_names'][c['rar']]} | {st} | {c['text'] or '—'} |")
    out.append("")
(root / "docs/CARTAS.md").write_text("\n".join(out), encoding="utf-8")
print("docs/CARTAS.md actualizado")
