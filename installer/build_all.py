"""Builds every file of the mod from your own Hogwarts Legacy and GTA VI. Both game folders are only read.
  python -B build_all.py <Hogwarts Legacy folder> <GTA VI folder> <tools folder> <work folder>
The finished files land in <work folder>/out, laid out like the folder to install into. If it is stopped, run it again: finished steps are skipped.
The tools folder holds exporter/FortniteExport.exe, openrage-cli.exe, sixng.exe and vgmstream/vgmstream-cli.exe."""
import os, pathlib, shutil, subprocess, sys, threading, time
from concurrent.futures import ThreadPoolExecutor

REPO = pathlib.Path(__file__).resolve().parent.parent
CODE = ("brooms", "gta", "hogwarts", "wand", "vise-tools")

class Stopped(Exception): pass

def build(hogwarts, gta, tools, work, say=print):
    hogwarts, gta, tools, work = (pathlib.Path(p).absolute() for p in (hogwarts, gta, tools, work))
    done = work / "done"; logs = work / "logs"; out = work / "out"; add = out / "mods/stream/addon"
    # a step that was cut off may have left half a file behind, so it starts clean
    if not (done / "exports").exists():
        for d in ("brooms", "wand"): shutil.rmtree(work / d, ignore_errors=True)
    if not (done / "donors").exists(): shutil.rmtree(work / "gta-files", ignore_errors=True)
    for d in (done, logs, add, work / "appdata", work / "t", out / "mods/textures", out / "scripts/lib"): d.mkdir(parents=True, exist_ok=True)
    for c in CODE: shutil.copytree(REPO / c, work / c, dirs_exist_ok=True, ignore=shutil.ignore_patterns("__pycache__"))
    vise = work / "vise-tools"; gf = work / "gta-files"; b, w = work / "brooms", work / "wand"; made = b / "made"
    for d in ("clips/mods/stream/addon", "clips/work", "pictures/work", "pictures/scripts/wand_fx", "model/wand-models/slots/dr"): (w / d).mkdir(parents=True, exist_ok=True)
    env = {**{k: x for k, x in os.environ.items() if not k.startswith("PYTHON")}, "PYTHONNOUSERSITE": "1", **({"DOTNET_ROOT": str(tools / "dotnet"), "DOTNET_MULTILEVEL_LOOKUP": "0"} if (tools / "dotnet").is_dir() else {}), "GTA6_DIR": str(gta), "VISE_SCRIPTS": str(vise), "WAND_DONOR": str(gf), "PYTHONDONTWRITEBYTECODE": "1", "PYTHONUTF8": "1", "APPDATA": str(work / "appdata"), "LOCALAPPDATA": str(work / "appdata"), "TEMP": str(work / "t"), "TMP": str(work / "t")}  # OpenRage keeps a cache there
    vgm = tools / "vgmstream/vgmstream-cli.exe"; lock = threading.Lock(); stop = threading.Event(); start = time.time()

    def py(folder, *args):
        if stop.is_set(): raise Stopped
        r = subprocess.run([sys.executable, "-B", *map(str, args)], cwd=folder, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace")
        name = pathlib.Path(str(args[0])).stem; (logs / f"{name}.log").write_text(r.stdout + r.stderr, encoding="utf-8")
        if r.returncode: raise RuntimeError(f"{name} did not finish:\n" + (r.stdout + r.stderr).strip()[-1200:])

    def take(folder, pattern, to):
        files = sorted(folder.glob(pattern))
        if not files: raise RuntimeError(f"nothing was made in {folder.name} ({pattern})")
        to.mkdir(parents=True, exist_ok=True)
        for f in files: shutil.copy2(f, to / f.name)

    def donors():
        py(work, "gta/get_donors.py", gta, tools / "openrage-cli.exe", tools / "sixng.exe", gf); shutil.copy2(gf / "skeleton.glb", w / "clips/work/skeleton.glb")
        for f in gf.glob("hash_*"): shutil.copy2(f, w / "model/wand-models/slots/dr" / f.name)
        shutil.rmtree(gf / "sixng", ignore_errors=True)  # its index, a quarter of a gigabyte
    def exports(): py(work, "hogwarts/get_exports.py", hogwarts, tools / "exporter/FortniteExport.exe", work)
    def shapes():
        for s in ("build_brooms.py", "build_house.py"): py(b, s, vise, gf / "Prop_Am_Camera_Action_01a.#dr", b / "exports", made)
        py(b, "build_list.py", vise, gf / "am_electronics.#typ", made, made / "am_electronics.ztyp")
        take(made, "hl_*.zdr", add); take(made, "am_electronics.ztyp", out / "mods/stream")
    def pictures(): py(b, "build_pictures.py", vise, gta, b / "exports", made); take(made, "hl_*_hd.dgtex", out / "mods/textures")
    def riding(): py(b, "build_clips.py", b / "animations", gf / "skeleton.glb", vise, b / "clips"); take(b / "clips", "*.zcd", add)
    def smoke(): py(b, "build_smoke_clips.py", b / "animations", gf / "skeleton.glb", vise, b / "smoke-clips"); take(b / "smoke-clips", "smokeflight@*.zcd", add)
    def sounds():
        py(b, "build_sounds.py", b / "sounds-raw", vgm, out / "scripts/broom_sounds")
        py(w, "sounds/make_spell_sounds.py", w / "sounds-raw", vgm, out / "scripts/wand_sounds"); py(w, "sounds/make_next_sounds.py", w / "sounds-raw", vgm, out / "scripts/wand_sounds")
    def icon():
        m = w / "model/wand-models"
        try:  # the wand works without its icon
            psk = next((m / "all/SK_ElderWand").rglob("*.psk"), None)
            if not psk: raise RuntimeError("no wand model for the icon")
            py(w, "icon/build_icon.py", psk, m / "textures/T_ElderWand_D.png", vise / "stream-texture/stream_texture.py", gta, w / "icon/made"); [take(w / "icon/made", f, out / "mods/textures") for f in ("hl_wand_icon.dgtex", "hl_wand_hand.dgtex")]
        except RuntimeError as e:
            (logs / "icon-problem.log").write_text(str(e), encoding="utf-8")
            with lock: say("  Note: the wand's icon could not be made, so the flashlight's icon stays. Everything else works.\n  " + str(e).strip()[-300:])
    def spells():
        c = w / "pictures/converter"
        for s in ("build_fx.py", "books10.py", "wisps10.py", "sheets12.py"): py(c, s)
        png = w / "icon/made/wand_icon.png"; py(c, "icons20.py", w / "pictures/icons", w / "pictures/work/sheets", *([png] if png.is_file() else []))
        four, one = w / "next-four/pictures", w / "pictures/work/sheets/one1.npz"
        py(c, "sheets_next.py", w / "next-four/textures", w / "avada-trial/textures", four); py(c, "sheet22.py", four, w / "pictures/icons", one, one); py(c, "sheet28.py", w / "pictures/icons", one, one); py(c, "packsheets.py")
        shutil.copytree(w / "pictures/scripts/wand_fx", out / "scripts/wand_fx", dirs_exist_ok=True); take(w / "pictures/scripts/lib", "wand_sheet_*.luau", out / "scripts/lib")
    def casting():
        c = w / "clips/converter"
        for s in ("build_levioso.py", "build_victims.py", "build_next.py", "build_struck.py", "build_point.py", "pack_clips.py"): py(c, s)
        take(w / "clips/mods/stream/addon", "*.zcd", add); take(w / "clips/scripts/lib", "wand_clips*.luau", out / "scripts/lib")
    def wand():
        m = w / "model/wand-models"; shutil.rmtree(m / "built", ignore_errors=True)
        py(m, "build_model.py", "elder"); py(m, "safe_build.py"); py(m, "build_v4.py")
        shutil.copytree(m / "built/hl_wand_elder/v4-1024/mods", out / "mods", dirs_exist_ok=True)
    def scripts():
        py(w / "runtime", "converter/pack.py"); take(w / "runtime/scripts", "*.luau", out / "scripts"); take(w / "runtime/scripts/lib", "*.luau", out / "scripts/lib"); take(b / "scripts", "*.luau", out / "scripts"); take(b / "scripts/lib", "*.luau", out / "scripts/lib")
        for d in ("spell_book/folio", "spell_book/wheel", "wand_fx"): take(w / "runtime/scripts" / d, "*.png", out / "scripts" / d)  # our own pictures: the book, the wheel and the ice

    # name, what the player reads, function, steps it needs
    steps = [("exports", "Reading models, moves, pictures and sounds from Hogwarts Legacy", exports, ()), ("donors", "Reading a few files from GTA VI", donors, ()), ("scripts", "Scripts", scripts, ()),
             ("sounds", "Broom and spell sounds", sounds, ("exports",)), ("icon", "Wand icon", icon, ("exports",)), ("spells", "Spell pictures", spells, ("exports", "icon")), ("shapes", "Broom models", shapes, ("exports", "donors")),
             ("pictures", "Broom pictures", pictures, ("shapes",)), ("riding", "Riding moves", riding, ("exports", "donors")), ("smoke", "Smoke flight moves", smoke, ("exports", "donors")), ("casting", "Casting moves", casting, ("exports", "donors")), ("wand", "Elder Wand", wand, ("exports", "donors"))]
    ready = {n: threading.Event() for n, *_ in steps}; count = [0]; errors = []
    def one(name, text, job, needs):
        try:
            for n in needs:
                while not ready[n].wait(0.2):
                    if stop.is_set(): return
            old = (done / name).exists(); t = time.time()
            if not old: job(); (done / name).write_text("ok")
            with lock: count[0] += 1; say(f"  [{count[0]}/{len(steps)}] {text}: " + ("done before" if old else f"done, {time.time() - t:.0f} s"))
            ready[name].set()
        except Stopped: pass
        except Exception as e:
            stop.set()
            with lock: errors.append(f"{text}: {e}")
    with ThreadPoolExecutor(len(steps)) as pool: list(pool.map(lambda s: one(*s), steps))
    if errors: raise RuntimeError("\n".join(errors))
    say(f"  Everything is built, {(time.time() - start) / 60:.1f} minutes"); return out

if __name__ == "__main__":
    if len(sys.argv) != 5: sys.exit(__doc__)
    try: build(*sys.argv[1:])
    except RuntimeError as e: sys.exit(str(e))
