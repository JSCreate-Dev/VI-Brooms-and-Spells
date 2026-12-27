"""The sharp 1024 x 1024 pictures of all seven brooms, as .dgtex files for VISE.
  python -B build_pictures.py <VISE's scripts folder> <GTA VI folder> <exports folder> <out folder of build_brooms.py>
GTA VI's texture files are only read."""
import pathlib, subprocess, sys
from PIL import Image
from slots import SLOTS
if len(sys.argv) != 5: sys.exit(__doc__)
S, GAME, EXP, OUT = (pathlib.Path(a).absolute() for a in sys.argv[1:])
FROM = {"darkwizard": EXP / "T_DarkWizard_Broom_02_D.png", "silverarrow": EXP / "T_SilverArrow_Broom_D.png", "house": EXP / "T_House_Broom_G_D.png"}  # the others come from build_brooms.py
for b, (key, _, number) in SLOTS.items():
    im = Image.open(FROM.get(b, OUT / f"{b}_D.png")).convert("RGB").transpose(Image.FLIP_TOP_BOTTOM).resize((1024, 1024), Image.LANCZOS)  # GTA stores these upside down
    png = OUT / f"{b}_1024.png"; im.save(png); out = OUT / f"hl_{b}_hd.dgtex"
    r = subprocess.run([sys.executable, "-B", str(pathlib.Path(__file__).with_name("replace_picture.py")), str(S), "replace", "--pool", str(GAME / f"data/ttdb/props/ttdb_props_{number}_3.ttpf"), "--key", f"{key:016X}", "--png", str(png), "--out", str(out)], capture_output=True, text=True)
    if r.returncode: sys.exit(f"{b}:\n{r.stdout}{r.stderr}")
    print(out.name, out.stat().st_size)
