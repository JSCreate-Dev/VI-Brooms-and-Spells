"""Hogwarts brooms -> GTA VI props: all but the House broom (build_house.py), and the picture keepers of all seven brooms.
  python -B build_brooms.py <VISE's scripts folder> <Prop_Am_Camera_Action_01a.#dr> <exports folder> <out folder>
Writes hl_broom_*.zdr, hl_chip_*.zdr, <name>_D.png (for build_pictures.py) and placement.json (where the hands go, for broom_flight.luau). No game file is changed."""
import json, pathlib, sys
import numpy as np
from PIL import Image, ImageDraw
if len(sys.argv) != 5: sys.exit(__doc__)
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from shapes import setup
sections, write_obj, write_zdr, OUT, EXP = setup(*sys.argv[1:])
from slots import SLOTS  # broom: picture slot in the game (key, name hash) and its texture file

BROOMS = {  # model, colour picture, colour picture of the second part
    "moontrimmer": ("SK_MoonTrimmerBroom", "T_MoonTrimmer_broom_D.png", None),
    "darkwizard": ("SK_DarkWizardBroom_02", "T_DarkWizard_Broom_02_D.png", None),
    "silverarrow": ("SK_SilverArrowBroom", "T_SilverArrow_Broom_D.png", None),
    "wildfire": ("SK_WildFireBroom", "T_WildFire_D.png", None),
    "windwisp": ("SK_WindWispBroom", "T_WindWisp_D.png", "T_WindWisp_lantern_D.png"),
    "yewweaver": ("SK_YewWeaverBroom", "T_Broom_YewWeave_02_D.png", None),
}
def lantern(tris, body, png, glass):  # paints the glass picture into an unused corner of the broom's picture and moves the glass onto it
    size = 1024; cov = Image.new("L", (size, size)); d = ImageDraw.Draw(cov)
    for t in body: d.polygon([(u % 1 * size, v % 1 * size) for u, v in t[:, 6:8]], fill=255, outline=255)
    a = np.pad(np.asarray(cov) > 0, 1).astype(int).cumsum(0).cumsum(1); C = 48
    free = np.argwhere(a[C:, C:] - a[:-C, C:] - a[C:, :-C] + a[:-C, :-C] == 0); assert len(free), "no unused corner for the lantern glass"
    y, x = np.maximum(free[0] - 1, 0); k = png.width / size
    png.paste(glass.resize((round(C * k), round(C * k)), Image.LANCZOS), (round(x * k), png.height - round((y + C) * k)))  # v counts from the bottom of the picture
    tris = tris.copy(); uv = tris[:, :, 6:8]; lo = uv.min((0, 1)); span = np.maximum(uv.max((0, 1)) - lo, 1e-6)
    tris[:, :, 6:8] = (np.array([x, y]) + 8 + (uv - lo) / span * (C - 16)) / size; return tris

def handle_points(tris):  # corners of the long joined-up parts only (over 0.3 m), so a lantern hanging at the grip is not measured as handle
    q = tris[:, :, :3].reshape(-1, 3); u, ix = np.unique(q.round(4), axis=0, return_inverse=True); ix = ix.reshape(-1, 3); lab = np.arange(len(u))
    while True:
        low = lab[ix].min(1); nxt = lab.copy()
        for c in range(3): np.minimum.at(nxt, ix[:, c], low)
        if (nxt == lab).all(): break
        lab = nxt
    z0 = np.full(len(u), np.inf); z1 = -z0; np.minimum.at(z0, lab, u[:, 2]); np.maximum.at(z1, lab, u[:, 2])
    return u[(z1 - z0)[lab] > 0.3]

place = {}
for b, (model, pic, second) in BROOMS.items():
    parts = sections(EXP / f"{model}.gltf"); png = Image.open(EXP / pic).convert("RGB"); obj = OUT / "obj" / f"hl_broom_{b}.obj"
    if b in ("moontrimmer", "darkwizard", "silverarrow"):  # the first brooms: their corners stay as they are, and their hand places were set by eye in broom_flight.luau
        (V, F), = parts; V = V.copy(); V[:, 2] -= V[:, 2].min()
    else:
        parts = [V[F] for V, F in parts]
        if second:
            parts.sort(key=len); assert len(parts) == 2; parts[0] = lantern(parts[0], parts[1], png, Image.open(EXP / second).convert("RGB"))
        tris = np.concatenate(parts); low = tris[:, :, 2].min(); tris[:, :, 2] -= low; grip = -low + 0.52  # one skeleton for all brooms: the riding clips hold it 0.52 m ahead of its origin
        p = handle_points(tris); near = p[(np.abs(p[:, 2] - grip) < .05) & (np.abs(p[:, 0]) < .05)]; assert len(near), "nothing at the grip"
        cx, cy = ((near[:, k].min() + near[:, k].max()) / 2 for k in (0, 1))
        place[f"hl_broom_{b}"] = {"grip": [round(cx, 3), round(cy, 3), round(grip, 3)], "brush": [round(cx, 3), round(cy, 3), 0], "handle_height": round(np.ptp(near[:, 1]), 3), "handle_width": round(np.ptp(near[:, 0]), 3)}
        flat = tris.reshape(-1, 8); flat[:, 3:6] /= np.maximum(np.linalg.norm(flat[:, 3:6], axis=1, keepdims=True), 1e-9)
        V, F = np.unique(np.round(flat, 7), axis=0, return_inverse=True); F = F.reshape(-1, 3); F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    write_obj(obj, V, F); write_zdr(f"hl_broom_{b}", obj, SLOTS[b][:2]); png.save(OUT / f"{b}_D.png"); print(f"hl_broom_{b}", len(F), "triangles")

# A chip is an almost invisible speck that uses a broom's picture. The script keeps one near the player, so the game has the picture ready when you pick the broom in the wheel.
r = .0025; chip = OUT / "obj" / "chip.obj"
v = [(r, r, r), (r, -r, -r), (-r, r, -r), (-r, -r, r)] + [(.4, .4, .4)] * 3 + [(-.4, -.4, -.4)] * 3  # the last six make it count as 0.8 m wide, so it is not skipped for being small
f = [(0, 1, 2), (0, 3, 1), (0, 2, 3), (1, 3, 2), (4, 5, 6), (7, 8, 9)]
chip.write_text("usemtl broom\n" + "".join("v %f %f %f\n" % p for p in v) + "".join("vt %f %f\n" % (.05 + .01 * (i % 3), .5 + .01 * (i % 2)) for i in range(10)) + "vn 0 0 1\n" + "".join("f " + " ".join(f"{i+1}/{i+1}/1" for i in t) + "\n" for t in f))
for b, slot in SLOTS.items(): write_zdr(f"hl_chip_{b}", chip, slot[:2])
(OUT / "placement.json").write_text(json.dumps(place, indent=1)); print(len(SLOTS), "chips")
