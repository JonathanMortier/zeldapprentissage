"""Prépare l'export « Web (aperçu) » pour un hébergeur qui ne sert pas les fichiers .pck.

Le fichier de données du jeu (index.pck) est converti en script (index.pck.js,
en base64) ; la page le donne au moteur Godot par preloadFile au lieu de le
télécharger. Une description de la page est aussi ajoutée.

Utilisation, après l'export du préréglage « Web (aperçu) » :
    python3 game/tools/preparer_apercu_web.py build/apercu
"""

import base64
import pathlib
import sys

DESCRIPTION = (
    "Prototype jouable d'un jeu d'aventure éducatif en vue isométrique pour enfants, "
    "aligné sur le programme scolaire français. On déplace un héros en touchant le sol, "
    "on résout l'énigme du pont à poids avec Plume la chouette-lanterne, et un espace "
    "parents protégé par code affiche des graphiques de progrès et de temps de jeu."
)

LOADER = """\t\tconst preloadOriginal = engine.preloadFile.bind(engine);
\t\t// Les données du jeu viennent de index.pck.js (voir game/tools/preparer_apercu_web.py).
\t\tengine.preloadFile = (file, path) => {
\t\t\tif (file === 'index.pck' && window.GODOT_PCK_BASE64) {
\t\t\t\tconst bytes = Uint8Array.from(atob(window.GODOT_PCK_BASE64), (c) => c.charCodeAt(0));
\t\t\t\treturn preloadOriginal(bytes.buffer, path);
\t\t\t}
\t\t\treturn preloadOriginal(file, path);
\t\t};
\t\tengine.startGame({"""


def main(folder: str) -> None:
    out = pathlib.Path(folder)
    pck = out / "index.pck"
    data = base64.b64encode(pck.read_bytes()).decode("ascii")
    (out / "index.pck.js").write_text(f'window.GODOT_PCK_BASE64 = "{data}";\n', encoding="utf-8")
    pck.unlink()

    page = out / "index.html"
    html = page.read_text(encoding="utf-8")
    title = "<title>Les Gardiens du Savoir</title>"
    assert html.count(title) == 1 and html.count("\t\tengine.startGame({") == 1
    html = html.replace(title, f'{title}\n\t\t<meta name="claude:search" content="{DESCRIPTION}">')
    html = html.replace('<script src="index.js"></script>', '<script src="index.pck.js"></script>\n\t\t<script src="index.js"></script>')
    html = html.replace("\t\tengine.startGame({", LOADER)
    assert "index.pck.js" in html
    page.write_text(html, encoding="utf-8")
    print(f"{out}: index.pck converti ({len(data)} caractères base64)")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/apercu")
