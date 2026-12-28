"""Hogwarts' own four spell icons -> the free corner of the sheet one1, so they cost no picture place of VISE's 16. Run after sheets12.py and before packsheets.py.
  python -B icons20.py <folder with UI_T_levioso.png, UI_T_accio.png, UI_T_incendio.png, UI_T_avadakedavra.png> [folder with one1.npz, else ../work/sheets] [wand_icon.png from build_icon.py]
The third: the wand itself for the display at the top right; without it the display shows the spell alone.
An icon that is missing is left out: the wand then shows the spell's name alone. Needs numpy and Pillow."""
import sys, pathlib
import numpy as np
from PIL import Image, ImageFilter
SRC = pathlib.Path(sys.argv[1]); SHEETS = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path(__file__).resolve().parents[1] / "work/sheets"
PX, X, Y = 64, 320, 256  # the picture "wisp" uses only the first 64 columns of its cell: 192 x 256 beside it are free
f = SHEETS / "one1.npz"; z = dict(np.load(f)); s = z["s"].copy(); assert s.shape == (512, 512) and z["lut"].shape == (64, 4)
more = []
s[Y:, X:] = 0
for i, n in enumerate(("levioso", "accio", "incendio", "avadakedavra")):
    p = SRC / f"UI_T_{n}.png"
    if not p.is_file(): print("missing:", p.name, "- the name alone is shown"); continue
    im = np.asarray(Image.open(p).convert("RGBA"), float) / 255; white = im[..., :3].mean(2) * im[..., 3]
    dark = np.asarray(Image.fromarray((im[..., 3] * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(3)), float) / 255  # what lies behind it: the whole shape, a little larger
    for k, a in enumerate((white, dark)):
        c = np.asarray(Image.fromarray(a.astype("f4")).resize((PX - 2, PX - 2), Image.LANCZOS), float).clip(0, 1); x, y = X + (i * 2 + k) % 3 * PX, Y + (i * 2 + k) // 3 * PX
        s[y + 1:y + PX - 1, x + 1:x + PX - 1] = np.round(c * 63).astype("uint8"); more.append((("icon_", "back_")[k] + n[:5], x, y, PX))
W = pathlib.Path(sys.argv[3]) if len(sys.argv) > 3 else None
if W and W.is_file():
    im = Image.open(W).convert("RGBA"); im = im.crop(im.getbbox()); q = np.asarray(im, float) / 255; al = q[..., 3]; li = q[..., :3] @ [.2126, .7152, .0722] * al; li = np.clip(li / np.quantile(li[al > .9], .97), 0, 1) ** .8
    for k, a in enumerate((al, li)): # its whole shape, and its light: 150 x 32 each in the free row at the bottom
        c = np.asarray(Image.fromarray(a.astype("f4")).resize((148, 30), Image.LANCZOS), float).clip(0, 1); y = 448 + 32 * k
        s[y + 1:y + 31, X + 1:X + 149] = np.round(c * 63).astype("uint8"); more.append((("wand_back", "wand_light")[k], X, y, 150, 32))
else: print("no wand picture given: the display shows the spell alone")
z["s"] = s; z["more"] = np.array([",".join(map(str, m)) for m in more]); np.savez_compressed(f, **z); print(len(more), "small pictures in one1")
