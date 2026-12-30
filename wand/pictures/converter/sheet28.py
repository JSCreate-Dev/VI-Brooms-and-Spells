"""The symbols of Glacius, Bombarda, Descendo, Flipendo, Petrificus Totalus, Arresto Momentum, Crucio and Imperio -> the sheet one1. Run after sheet22.py and before packsheets.py.
  python -B sheet28.py <folder with UI_T_glacius.png ...> <one1.npz to read> <one1.npz to write>
The pictures are Hogwarts Legacy's own. Needs numpy and Pillow."""
import sys, pathlib
import numpy as np
from PIL import Image, ImageFilter
if len(sys.argv) != 4: sys.exit(__doc__)
ICON, SRC, OUT = map(pathlib.Path, sys.argv[1:]); PX = 64
AT = {  # name on the sheet: picture, place of the symbol, place of its dark edge
    "glaci": ("glacius", (256, 512), (256, 576)), "bomba": ("expulso", (320, 512), (320, 576)), "desce": ("Descendo", (384, 512), (384, 576)), "flipe": ("flipendo", (448, 512), (448, 576)),
    "petri": ("Petrificus", (0, 640), (64, 640)), "arres": ("arrestomomentum", (128, 640), (192, 640)), "cruci": ("spell_Crucio", (256, 640), (320, 640)), "imper": ("imperius", (384, 640), (448, 640))}
z = dict(np.load(SRC)); s = z["s"].copy(); more = [str(m) for m in z["more"]]
assert s.shape == (1024, 1024), "sheet22.py comes first"
for name, (file, *places) in AT.items():
    src = Image.open(ICON / f"UI_T_{file}.png").convert("RGBA"); im = np.asarray(src, float) / 255; w = src.size[0]
    white = im[..., :3].mean(2) * im[..., 3]
    dark = np.asarray(Image.fromarray((im[..., 3] * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9 * w // 256 | 1)).filter(ImageFilter.GaussianBlur(3 * w / 256)), float) / 255
    for kind, a, (x, y) in zip(("icon_", "back_"), (white, dark), places):
        c = np.asarray(Image.fromarray(a.astype("f4")).resize((PX - 2, PX - 2), Image.LANCZOS), float).clip(0, 1); p = np.zeros((PX, PX))
        p[1:-1, 1:-1] = np.round(c * 63)
        assert p.any() and not s[y:y + PX, x:x + PX].any(), f"{kind}{name}: empty, or its place is taken"
        s[y:y + PX, x:x + PX] = p.astype(s.dtype); more.append(f"{kind}{name},{x},{y},{PX}")
z["s"] = s; z["more"] = np.array(more); np.savez_compressed(OUT, **z); print(2 * len(AT), "symbols added to one1")
