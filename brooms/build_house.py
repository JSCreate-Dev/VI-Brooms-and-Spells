"""The House broom with moving ribbons: its three hanging strips are cut off and into five short pieces each. Every piece is a small prop that broom_flight.luau swings.
  python -B build_house.py <VISE's scripts folder> <Prop_Am_Camera_Action_01a.#dr> <exports folder> <out folder>
A piece's origin is its upper joint and it hangs along +y. The joints are printed as RIBBONS for broom_flight.luau."""
import pathlib, sys
import numpy as np
if len(sys.argv) != 5: sys.exit(__doc__)
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from shapes import setup
PIECES, LAP = 5, 0.006
sections, write_obj, write_zdr, OUT, EXP = setup(*sys.argv[1:])
from slots import SLOTS
V, F, base = [], [], 0
for v, f in sections(EXP / "SK_HouseBroom.gltf"): V.append(v); F.append(f + base); base += len(v)
V, F = np.concatenate(V), np.concatenate(F); V[:, 2] -= V[:, 2].min(); P = V[:, :3]
# parts that hang together
_, inv = np.unique(np.round(P, 5), axis=0, return_inverse=True); inv = inv.ravel(); par = np.arange(inv.max() + 1)
def root(x):
    while par[x] != x: par[x] = par[par[x]]; x = par[x]
    return x
for t in inv[F]: a, b, c = map(root, t); par[b] = a; par[root(c)] = a
lab = np.array([root(i) for i in inv])
strips = []  # the parts that hang more than 25 cm below the handle, and where they start to swing
for i in np.unique(lab[F[:, 0]]):
    k = lab == i
    if P[k, 1].max() > 0.3: strips.append((i, 0.10 if P[k, 2].min() > 1.5 else 0.07))
if len(strips) != 3: sys.exit(f"{len(strips)} ribbons found instead of 3")
strips.sort(key=lambda s: -P[lab == s[0], 2].max())

def clip(tris, lo, hi):  # keeps what lies between lo and hi
    for sign, lim in ((1, lo), (-1, -hi)):
        out = []
        for t in tris:
            d = sign * t[:, 1] - lim; poly = []
            for i in range(3):
                a, b, da, db = t[i], t[(i + 1) % 3], d[i], d[(i + 1) % 3]
                if da >= 0: poly.append(a)
                if (da >= 0) != (db >= 0): poly.append(a + (b - a) * da / (da - db))
            for i in range(1, len(poly) - 1): out.append(np.stack([poly[0], poly[i], poly[i + 1]]))
        tris = out
    return tris

def make(name, tris):
    flat = np.asarray(tris).reshape(-1, 8); flat[:, 3:6] /= np.maximum(np.linalg.norm(flat[:, 3:6], axis=1, keepdims=True), 1e-9)
    q, ix = np.unique(np.round(flat, 7), axis=0, return_inverse=True); f = ix.reshape(-1, 3); f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    write_obj(OUT / "obj" / f"{name}.obj", q, f); write_zdr(name, OUT / "obj" / f"{name}.obj", SLOTS["house"][:2])

cut = np.zeros(len(F), bool); rest = []
for (i, top), letter in zip(strips, "abc"):
    mine = lab[F[:, 0]] == i; cut |= mine; tris = [V[t] for t in F[mine]]; top = -top; end = P[lab == i, 1].max()
    rest += clip(tris, -9, top + LAP); ys = np.linspace(top, end, PIECES + 1); joints = []
    for y in ys:
        s = np.concatenate(clip(tris, max(y - .012, top - .012), min(y + .012, end))); joints.append([(s[:, 0].min() + s[:, 0].max()) / 2, y, (s[:, 2].min() + s[:, 2].max()) / 2])
    for k in range(PIECES):
        t = np.array(clip(tris, ys[k] - (LAP if k else 0), ys[k + 1] + (LAP if k < PIECES - 1 else 1))); t[:, :, :3] -= joints[k]; make(f"hl_house_ribbon_{letter}{k + 1}", t)
    print(letter, "{" + ",".join("{%.4f,%.4f,%.4f}" % tuple(x) for x in joints) + "}")
make("hl_broom_house", [V[t] for t in F[~cut]] + rest)
print("hl_broom_house and", 3 * PIECES, "ribbon pieces")
