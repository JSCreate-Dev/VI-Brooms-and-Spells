"""Reads the few GTA VI 1.0.2.1 files the builders start from out of your own copy of the game. The game folder is only read.
  python -B get_donors.py <GTA VI folder> <openrage-cli.exe> <sixng.exe> <out folder>
Tested with OpenRage 0.2.0 (MIT) and SixNG 0.53.0 (GPL-3). The first run takes some minutes: SixNG makes an index of anim.rpf and packs.rpf in <out>/sixng."""
import hashlib, pathlib, shutil, subprocess, sys, tempfile

if len(sys.argv) != 5: sys.exit(__doc__)
GAME, OPENRAGE, SIXNG, OUT = (pathlib.Path(a).absolute() for a in sys.argv[1:])
EXE = GAME / "game_scarlett_master.exe"
for p in (GAME / "levels.rpf", GAME / "packs.rpf", GAME / "anim.rpf", EXE, OPENRAGE, SIXNG):
    if not p.is_file(): sys.exit(f"not found: {p}")
if OUT == GAME or GAME in OUT.parents: sys.exit("the out folder must not be inside the game folder")

IN = "levels/americas/props/electronics/"
FILES = [  # file, its archive inside levels.rpf, its entry there (hash of the name), first letters of its sha256 in 1.0.2.1
    ("Prop_Am_Camera_Action_01a.#dr", "am_electronics", "450f449e3d93f610", "8889e8337ccc65ce"),            # shape every prop is built on
    ("am_electronics.#typ", "am_electronics_metadata", "dcdc332dbdb1bf13", "526138731e9a0b95"),            # list the new props are added to
    ("hash_bd782219251ecde1", "am_electronics", "bd782219251ecde1", "09161cd17435119b"),                   # prop_am_sewing_01a: the wand borrows its pictures
    ("hash_c06b63a546887f28", "am_electronics", "c06b63a546887f28", "c38f1f25de783332"),                   # prop_am_dictationmachine_01a: the same, first step
]
SKELETON = ("skeleton.glb", "80ce802d75a265fa")  # the player's body, for the animations
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()

def run(*a):
    r = subprocess.run([str(x) for x in a], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode: sys.exit(f"{pathlib.Path(a[0]).name} stopped with an error:\n{(r.stdout + r.stderr)[-1500:]}")

OUT.mkdir(parents=True, exist_ok=True)
for name, archive, entry, _ in FILES:
    if (OUT / name).exists(): continue
    (OUT / "names").mkdir(exist_ok=True); (OUT / "names/vocabulary.txt").write_text("".join(IN + f[1] + "\n" for f in FILES))  # the names OpenRage has to know
    with tempfile.TemporaryDirectory(dir=OUT) as t:
        run(OPENRAGE, "rpf9", "extract", GAME / "levels.rpf", t, IN + archive, "--entry", "0x" + entry, "--decrypt", "--exe", EXE, "--names", OUT / "names")
        got = [p for p in pathlib.Path(t).rglob("hash_*") if p.is_file()]
        if len(got) != 1: sys.exit(f"{name}: {len(got)} files instead of 1, is this GTA VI 1.0.2.1?")
        shutil.move(got[0], OUT / name)
if not (OUT / SKELETON[0]).exists():
    run(SIXNG, "index", "anim", "packs", "--game", GAME, "--work", OUT / "sixng", "--quiet")
    run(SIXNG, "outfit", "player_story000_00", "-o", OUT / SKELETON[0], "--game", GAME, "--work", OUT / "sixng", "--quiet")

bad = 0
for name, want in [(f[0], f[3]) for f in FILES] + [SKELETON]:
    have = sha(OUT / name); ok = have.startswith(want); bad += not ok
    print("ok       " if ok else "DIFFERENT", name, (OUT / name).stat().st_size, have[:16])
sys.exit(f"{bad} file(s) are not the ones from GTA VI 1.0.2.1" if bad else 0)
