#!/usr/bin/env python3
"""Dessine une île (forme naturelle) et écrit la carte en lettres pour le jeu.

    python3 game/tools/generer_ile.py                     # premier monde
    python3 game/tools/generer_ile.py bois_d_automne      # deuxième monde

Le résultat reste un fichier de lettres, modifiable à la main ensuite (seules les lignes
« lignes » et la légende sont réécrites). Le script vérifie que tout est accessible : les
gardiens 1 et 2 avant le pont, les autres, le coffre (C) et la pierre (M) après.
"""
import json, math, os, sys, random
from collections import deque

# Chaque monde : graine du hasard, rivière (abscisse moyenne), lac, rangée du pont,
# côté du départ, direction de la presqu'île du coffre (en radians, 0 = est, -π/2 = nord),
# et emplacements approximatifs des lieux (ramenés sur l'herbe la plus proche).
WORLDS = {
    "pied_des_montagnes": {
        "seed": 11, "river": 22, "lake": (39, 27), "bridge_row": 21, "start": "ouest",
        "peninsula": -0.75, "hub": (30, 21),
        "places": {"P": (10, 20), "1": (11, 11), "2": (12, 30), "3": (32, 9), "4": (45, 15),
                   "5": (34, 25), "6": (31, 33), "C": (47, 8), "M": (29, 18)},
        "amis": {"noisette": (14, 24), "pic": (40, 12), "coa": (35, 29)},
    },
    "bois_d_automne": {
        "seed": 23, "river": 33, "lake": (16, 26), "bridge_row": 19, "start": "est",
        "peninsula": 2.35, "hub": (24, 19),
        "places": {"P": (45, 20), "1": (45, 11), "2": (43, 30), "3": (25, 9), "4": (12, 13),
                   "5": (23, 23), "6": (26, 33), "C": (8, 32), "M": (28, 15)},
        "amis": {"roussette": (47, 26), "pomme": (21, 28), "lilou": (15, 19)},
    },
}
WORLD = sys.argv[1] if len(sys.argv) > 1 else "pied_des_montagnes"
CFG = WORLDS[WORLD]
SEED = CFG["seed"]
W, H = 56, 42
OUT = os.path.join(os.path.dirname(__file__), "..", "content", "maps", WORLD + ".json")
rnd = random.Random(SEED)


def value_noise(scale, seed):
    r = random.Random(seed)
    gw, gh = W // scale + 3, H // scale + 3
    grid = [[r.random() for _ in range(gw)] for _ in range(gh)]
    def at(x, y):
        fx, fy = x / scale, y / scale
        x0, y0 = int(fx), int(fy)
        tx, ty = fx - x0, fy - y0
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        a = grid[y0][x0] * (1 - tx) + grid[y0][x0 + 1] * tx
        b = grid[y0 + 1][x0] * (1 - tx) + grid[y0 + 1][x0 + 1] * tx
        return a * (1 - ty) + b * ty
    return at


# --- 1. La forme de l'île -------------------------------------------------------
cx, cy, rx, ry = W / 2 - 0.5, H / 2, W / 2 - 3.5, H / 2 - 3.2
wobble = value_noise(5, SEED + 1)
g = [["o"] * W for _ in range(H)]
for y in range(H):
    for x in range(W):
        dx, dy = (x - cx) / rx, (y - cy) / ry
        a = math.atan2(dy, dx)
        r = 1 + 0.10 * math.sin(3 * a + 1.3) + 0.07 * math.sin(5 * a + 0.4) + 0.05 * math.sin(8 * a + 2.0)
        da = (a - CFG["peninsula"] + math.pi) % (2 * math.pi) - math.pi
        r += 0.22 * math.exp(-(da ** 2) / 0.02)     # presqu'île (le coffre)
        r += (wobble(x, y) - 0.5) * 0.22
        if math.hypot(dx, dy) < r and 2 <= x < W - 2 and 2 <= y < H - 2:
            g[y][x] = "."

def land(x, y):
    return 0 <= x < W and 0 <= y < H and g[y][x] not in "o~"

# --- 2. La rivière (du nord au sud) et un lac à l'est ----------------------------
def river_x(y):
    return int(round(CFG["river"] + 2.6 * math.sin(y * 0.33 + 0.6) + 1.2 * math.sin(y * 0.9)))
for y in range(H):
    x0 = river_x(y)
    for x in (x0, x0 + 1):
        if g[y][x] != "o":
            g[y][x] = "~"
    if g[y][x0] == "o" and g[y][x0 + 1] == "o":
        continue
lake = CFG["lake"]
for y in range(H):
    for x in range(W):
        if ((x - lake[0]) / 3.6) ** 2 + ((y - lake[1]) / 2.4) ** 2 < 1:
            g[y][x] = "~"

# --- 3. Plages : la terre qui touche la mer ---------------------------------------
for y in range(H):
    for x in range(W):
        if g[y][x] == "." and any(0 <= x + dx < W and 0 <= y + dy < H and g[y + dy][x + dx] == "o"
                                  for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            g[y][x] = "p"

# --- 4. Lieux importants ----------------------------------------------------------
def nearest_grass(x, y):
    best = None
    for yy in range(H):
        for xx in range(W):
            if g[yy][xx] == "." and all(g[yy + dy][xx + dx] in ".p" for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
                d = (xx - x) ** 2 + (yy - y) ** 2
                if best is None or d < best[0]:
                    best = (d, xx, yy)
    return best[1], best[2]

yb = CFG["bridge_row"]
bx = river_x(yb)
assert g[yb][bx] == "~" and g[yb][bx + 1] == "~"
g[yb][bx] = g[yb][bx + 1] = "="
# Le socle de l'énigme est du côté du départ ; on arrive de l'autre côté du pont.
B = (bx - 1, yb) if CFG["start"] == "ouest" else (bx + 2, yb)
far = (bx + 2, yb) if CFG["start"] == "ouest" else (bx - 1, yb)
assert g[B[1]][B[0]] in ".p" and g[far[1]][far[0]] in ".p", "le pont doit toucher la terre des deux côtés"
g[B[1]][B[0]] = "B"
places = dict(CFG["places"])
places["L"] = None
for k, v in places.items():
    if v is None:
        continue
    x, y = nearest_grass(*v)
    places[k] = (x, y)
    g[y][x] = k
px, py = places["P"]
g[py + 1][px + 1] = "L"
places["L"] = (px + 1, py + 1)
assert g[py + 1][px + 1] == "L"

# --- 5. Chemins de sable ----------------------------------------------------------
def bfs_path(a, b, through_bridge=True):
    prev = {a: None}
    q = deque([a])
    while q:
        c = q.popleft()
        if c == b:
            break
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c[0] + d[0], c[1] + d[1])
            if n in prev or not (0 <= n[0] < W and 0 <= n[1] < H):
                continue
            ch = g[n[1]][n[0]]
            if ch in "o~" or (ch in "123456CM" and n != b):
                continue
            if ch == "=" and not through_bridge:
                continue
            prev[n] = c
            q.append(n)
    path, c = [], b
    while c is not None:
        path.append(c)
        c = prev.get(c)
    return path[::-1]

def carve(a, b):
    for (x, y) in bfs_path(a, b)[1:-1]:
        if g[y][x] in ".p":
            g[y][x] = "s"

hub = nearest_grass(*CFG["hub"])
carve(places["P"], B)
carve(far, hub)
for k in ("1", "2"):
    carve(places["P"], places[k])
for k in ("3", "4", "5", "6", "C", "M"):
    carve(hub, places[k])

# --- 6. Forêts, fleurs, rochers ---------------------------------------------------
forest = value_noise(6, SEED + 2)
flowers = value_noise(4, SEED + 3)
def near(x, y, chars, r):
    return any(0 <= x + dx < W and 0 <= y + dy < H and g[y + dy][x + dx] in chars
               for dx in range(-r, r + 1) for dy in range(-r, r + 1))
for y in range(H):
    for x in range(W):
        if g[y][x] != ".":
            continue
        if near(x, y, "s=BPL123456CM", 1) or near(x, y, "PL123456CMB", 2):
            continue
        f = forest(x, y)
        if f > 0.62 or (f > 0.5 and rnd.random() < 0.35) or rnd.random() < 0.025:
            g[y][x] = "T"
        elif flowers(x, y) > 0.72 and rnd.random() < 0.6:
            g[y][x] = "f"
        elif rnd.random() < 0.012:
            g[y][x] = "R"

# --- 7. Buissons et étincelles -----------------------------------------------------
free = [(x, y) for y in range(H) for x in range(W) if g[y][x] in ".f" and not near(x, y, "PLB123456CM", 1)]
rnd.shuffle(free)
def spaced(cell, taken, r):
    return all(abs(cell[0] - t[0]) + abs(cell[1] - t[1]) > r for t in taken)
sparks, bushes = [], []
for cell in free:
    if len(sparks) < 36 and spaced(cell, sparks, 4):
        sparks.append(cell)
for cell in free:
    if cell in sparks or not near(cell[0], cell[1], "T", 1) or near(cell[0], cell[1], "s", 0):
        continue
    if len(bushes) < 34 and spaced(cell, bushes, 2):
        bushes.append(cell)
for (x, y) in sparks:
    g[y][x] = "*"
for i, (x, y) in enumerate(bushes):
    g[y][x] = "g" if i % 5 < 2 else "b"

# --- 8. Vérifications : tout est accessible ----------------------------------------
WALK = set(".sfP LBp*") - {" "}
def reach(bridge, cut_bushes):
    ok = WALK | ({"="} if bridge else set()) | ({"b", "g"} if cut_bushes else set())
    seen = {places["P"]}
    q = deque([places["P"]])
    while q:
        c = q.popleft()
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c[0] + d[0], c[1] + d[1])
            if 0 <= n[0] < W and 0 <= n[1] < H and n not in seen and g[n[1]][n[0]] in ok:
                seen.add(n)
                q.append(n)
    return seen
def touches(cell, region):
    return any((cell[0] + dx, cell[1] + dy) in region for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
before, after, all_cut = reach(False, False), reach(True, False), reach(True, True)
for k in "12":
    assert touches(places[k], before), k
for k in "3456CM":
    assert not touches(places[k], before) and touches(places[k], after), k
for (x, y) in sparks:
    assert (x, y) in all_cut, ("étincelle enfermée", x, y)
for (x, y) in bushes:
    assert touches((x, y), all_cut), ("buisson inaccessible", x, y)
# Une étincelle ou un buisson qui ne serait accessible qu'en coupant d'autres buissons : on le retire.
for (x, y) in sparks:
    if (x, y) not in after:
        g[y][x] = "."

# --- 9. Les amis : une maison sur l'herbe, dans un coin dégagé (ils s'y promènent) ---------
def open_spot(x, y):
    best = None
    for yy in range(H):
        for xx in range(W):
            if g[yy][xx] != "." or (xx, yy) not in after or near(xx, yy, "PLB123456CM", 2):
                continue
            room = sum(g[yy + dy][xx + dx] in ".sf*p" for dx in (-1, 0, 1) for dy in (-1, 0, 1))
            if room < 7:
                continue
            d = (xx - x) ** 2 + (yy - y) ** 2
            if best is None or d < best[0]:
                best = (d, xx, yy)
    return [best[1], best[2]]
amis = {k: open_spot(*v) for k, v in CFG.get("amis", {}).items()}

data = json.load(open(OUT, encoding="utf-8")) if os.path.exists(OUT) else \
    json.load(open(OUT.replace(WORLD, "pied_des_montagnes"), encoding="utf-8"))
data["lignes"] = ["".join(r) for r in g]
data["amis"] = amis
legend = data["legende"]
legend["o"] = "mer (bloque le passage)"
legend["p"] = "plage"
data["legende"] = {k: legend[k] for k in ["o", "p"] + [k for k in legend if k not in ("o", "p")]}
with open(OUT, "w", encoding="utf-8") as f:
    f.write(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
print("\n".join(data["lignes"]))
print("étincelles", sum(r.count("*") for r in data["lignes"]), "buissons", len(bushes), "arbres", sum(r.count("T") for r in data["lignes"]))
