"""The four new spells' pictures and icons -> the sheet one1, made 1024 instead of 512 wide: no further picture place of VISE's 16. Run after icons20.py and before packsheets.py.
  python -B sheet22.py <pictures folder of next-four> <folder with UI_T_depulso.png ...> <one1.npz of v0.21> <one1.npz to write>
All pictures are Hogwarts Legacy's own; the sheet keeps their brightness, the script gives them the spell's own colour. Needs numpy and Pillow."""
import sys, pathlib
import numpy as np
from PIL import Image, ImageFilter
PIC, ICON, SRC, OUT = map(pathlib.Path, sys.argv[1:5])
z = dict(np.load(SRC)); old = z["s"]; assert old.shape == (512, 512)
s = np.zeros((1024, 1024), old.dtype); s[:512, :512] = old
more = [tuple(m.split(",")) for m in z["more"] if not str(m).startswith("wand_")]
if "wand_back" in str(z["more"]): s[448:512, 320:512] = 0  # the wand at the top right is GTA's own since v0.21
def put(a, x, y, w, h, name, step=1):
    c = np.asarray(Image.fromarray(a.astype("f4")).resize((w - 2, h - 2), Image.LANCZOS), float).clip(0, 1)
    s[y + 1:y + h - 1, x + 1:x + w - 1] = (np.round(c * 63 / step) * step).clip(0, 63).astype("uint8"); more.append((name, x, y, w) + ((h,) if h != w else ()))
def light(p):
    q = np.asarray(Image.open(p).convert("RGBA"), float) / 255; a = q[..., :3].max(2) * q[..., 3]; a = a / max(np.quantile(a, .999), .01); return np.where(a < .03, 0, a).clip(0, 1)
C = 256
for n, x, y, w, h, name in (
    ("Depulso/flash_core", 512, 0, C, C, "f_core"), ("Depulso/muzzle_caustic", 768, 0, C, C, "f_caustic"),
    ("Depulso/ribbon_web", 512, 256, C, C, "f_web"), ("Stupefy/hit_web", 768, 256, C, C, "f_crack"),
    ("Stupefy/shock_ring", 512, 512, C, C, "f_ring"), ("Stupefy/hit_wisps_1", 768, 512, C, C, "f_threads"),
    ("Expelliarmus/hit_burst", 512, 768, C, C, "f_burst"), ("Expelliarmus/ring_wisp", 768, 768, C, C, "f_cloud"),
    ("Depulso/hit_wisp_1", 0, 768, C, C, "f_wisp1"), ("Depulso/hit_wisp_3", 256, 768, C, C, "f_wisp2"),
    ("Stupefy/wand_flash", 0, 704, C, 64, "f_streak")):
    a = light(PIC / f"{n}.png")
    if name == "f_streak": m = a.shape[0] // 2; q = a.shape[1] // 8; a = a[m - q:m + q]
    put(a, x, y, w, h, name, 2)
for i, n in enumerate(("depulso", "stupefy", "confringo", "Expelliarmus")):
    im = np.asarray(Image.open(ICON / f"UI_T_{n}.png").convert("RGBA"), float) / 255; white = im[..., :3].mean(2) * im[..., 3]
    dark = np.asarray(Image.fromarray((im[..., 3] * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(3)), float) / 255
    for k, a in enumerate((white, dark)): put(a, i * 64, 512 + 64 * k, 64, 64, ("icon_", "back_")[k] + n[:5].lower())
z["s"] = s; z["more"] = np.array([",".join(map(str, m)) for m in more]); OUT.parent.mkdir(parents=True, exist_ok=True); np.savez_compressed(OUT, **z)
Image.fromarray((s * 4).astype("uint8")).save(OUT.with_suffix(".png")); print(len(more), "small pictures in one1")
