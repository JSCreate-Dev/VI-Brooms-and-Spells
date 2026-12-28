"""VI Brooms and Spells: installer and uninstaller. Started by Install.cmd and Uninstall.cmd.
Builds the mod from your own Hogwarts Legacy and GTA VI, then copies it into your VODKA folder. The two game folders are only read."""
import argparse, datetime, hashlib, http.client, json, os, pathlib, re, shutil, struct, subprocess, sys, urllib.request, zipfile

HERE = pathlib.Path(__file__).resolve().parent; APP = HERE.parent.parent  # the unpacked download
sys.path.insert(0, str(HERE))
VERSION = "1.0.1"
VISE = dict(version="1.0.1", sha="a9ae6ee1613e7694533bcde234d1968ea126f23f9d5bcb9406055f05698d5cff", folder="VISE-Runner-Bundle-1.0.1-windows-x64",
            url="https://github.com/letilav0/VISE/releases/download/v1.0.1/VISE-Runner-Bundle-1.0.1-windows-x64.zip")
OPENRAGE = dict(version="0.2.0", sha="0633b85f68acd25ee7643c19adfbb73c0c30a5cf9fac6d1a364e8dc1305926fa",
                url="https://github.com/ragetools/openrage/releases/download/v0.2.0/openrage-0.2.0-windows-x64.zip")
VISE_FILES = re.compile(r"(vise_core\.dll|xinput1_4\.dll|ViceHook\.dll|vise-bundle\.json|profiles/[^/]+\.json|plugins/vise-(luau|textures|vfs)\.asi|scripts/lib/[^/]+|licenses/VISE\.txt|licenses/Luau\.txt|licenses/vicehook\.txt)")
NEEDED = ("vise_core.dll", "xinput1_4.dll", "plugins/vise-luau.asi", "plugins/vise-textures.asi", "plugins/vise-vfs.asi", "profiles/1.0.2.1.json", "profiles/natives.1.0.2.1.json")
GTA_EXE = "game_scarlett_master.exe"; GTA_STAMP = (0x6AF783D4, 184995840)  # GTA VI 1.0.2.1: build time and size in memory
GTA_ARCHIVES = {  # size and fingerprint of the first 4 KB of the unchanged 1.0.2.1 archives
    "anim.rpf": (4407626384, "79c11c9a6757f246"), "appdata0.rpf": (8880, "ea861b74279d1b9b"), "audio.rpf": (28543454672, "43f1d84a5e0bc94c"),
    "common.rpf": (6642192, "c040051389977be2"), "data.rpf": (481544304, "f5e5bd896fdc782f"), "levels.rpf": (76155065056, "8db2d271d98d0957"),
    "movies.rpf": (8832481776, "df4ec7f127bbbf48"), "navmeshes.rpf": (6707512496, "fa6627a1cfa3b166"), "packs.rpf": (4798213264, "4244f3f704bbabbe"),
    "script.rpf": (4358960, "23b71621c81f27a5"), "shaders.rpf": (411695600, "25b693e22c226490"), "textures.rpf": (192585024, "032cd08a1eb43490"),
    "pack/story000/story000.rpf": (20022508672, "ec2ddcf5858af89d")}
OURS = "vi-brooms-and-spells"; SAVED = ("scripts/.data/broom_flight.json", "scripts/.data/wand_flashlight.json")
NEW_FOLDERS_KEPT = ("mods", "scripts", "plugins")
LOGFILE = APP / "install.log"

class Stop(Exception): pass
def private(s):  # no user name in the log
    s = str(s); home = str(pathlib.Path.home()); name = pathlib.Path.home().name
    for h in {home, home.replace("\\", "/"), home.replace("\\", "\\\\")}: s = re.sub(re.escape(h), "<home>", s, flags=re.I)
    return re.sub(rf"(?<![^\W_]){re.escape(name)}(?![^\W_])", "<user>", s, flags=re.I) if len(name) > 1 else s
def note(s):  # only into the log
    try:
        with open(LOGFILE, "a", encoding="utf-8") as f: f.write(private(s) + "\n")
    except OSError: pass
def say(s=""): print(s, flush=True); note(s)
def sha(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        while b := f.read(1 << 20): h.update(b)
    return h.hexdigest()

# ---- finding things ----
def read_json(p):
    try: return json.loads(pathlib.Path(p).read_text(encoding="utf-8-sig"))
    except (OSError, ValueError): return {}

def launcher(): return read_json(pathlib.Path(os.environ.get("APPDATA", "")) / "app.skuza.vodka/launcher-config.json").get("paths", {})

def steam():
    try:
        import winreg
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam") as k: root = pathlib.Path(winreg.QueryValueEx(k, "SteamPath")[0])
        text = (root / "steamapps/libraryfolders.vdf").read_text(encoding="utf-8", errors="replace")
        return [root] + [pathlib.Path(p.replace("\\\\", "\\")) for p in re.findall(r'"path"\s+"([^"]+)"', text)]
    except (OSError, ImportError): return []

def is_hogwarts(p): return any((p / "Phoenix/Content/Paks").glob("*.utoc"))
def is_gta(p): return (p / GTA_EXE).is_file() and (p / "levels.rpf").is_file()
def is_vodka(p): return (p / "vodka.exe").is_file()

def hogwarts_places():
    for p in steam(): yield p / "steamapps/common/Hogwarts Legacy"
    for f in pathlib.Path(os.environ.get("PROGRAMDATA", "C:/ProgramData"), "Epic/EpicGamesLauncher/Data/Manifests").glob("*.item"):
        d = read_json(f)
        if "hogwarts" in str(d.get("DisplayName", "")).lower() and d.get("InstallLocation"): yield pathlib.Path(d["InstallLocation"])
    for d in "CDEFGH":
        for t in ("SteamLibrary/steamapps/common/Hogwarts Legacy", "Program Files/Epic Games/HogwartsLegacy", "Epic Games/HogwartsLegacy", "Games/Hogwarts Legacy", "Hogwarts Legacy"): yield pathlib.Path(f"{d}:/") / t
def gta_places():
    if launcher().get("gameDir"): yield pathlib.Path(launcher()["gameDir"])
def vodka_places():
    for p in (APP, APP.parent): yield p  # unpacked inside the VODKA folder
    if launcher().get("larpExe"): yield pathlib.Path(launcher()["larpExe"]).parent

def usable(p, good):
    try: return p.is_dir() and good(p)
    except OSError: return False

def ask_folder(what, good, hint, first="Type or paste the folder, or press Enter to stop: "):
    for _ in range(3):
        answer = input(first).strip().strip('"')
        if not answer: break
        p = pathlib.Path(answer); p = p.parent if p.is_file() else p
        if usable(p, good): return p.absolute()
        print(f"That's not the right folder. {hint}\n")
    raise Stop(f"No folder was chosen for {what}, so nothing was changed. {hint}")

def found(places, good):
    out = {}
    for p in places():
        if usable(p, good): p = p.absolute(); out.setdefault(os.path.normcase(p), p)
    return list(out.values())

def find(what, given, places, good, hint):  # a game folder: it is only read
    if given:
        if usable(pathlib.Path(given), good): return pathlib.Path(given).absolute()
        raise Stop(f"{what} is not in {given}. {hint}")
    have = found(places, good)
    if have:
        say(f"Found {what}: {have[0]}")
        if ARGS.yes or not input("Press Enter to use it, or type n to choose another folder: ").strip().lower().startswith("n"): return have[0]
    elif ARGS.yes: raise Stop(f"{what} was not found. {hint}")
    else: say(f"I could not find {what}. {hint}")
    return ask_folder(what, good, hint)

def inside(v):  # what is in a VODKA folder already, in plain words
    out = []; m = read_json(manifest_path(v)); ver = vise_version(v)
    if m.get("files"): out.append(f"this mod, version {m.get('version', 'unknown')}")
    elif any((v / "mods/stream/addon").glob("hl_*")) or (v / "scripts/broom_flight.luau").is_file(): out.append("brooms or a wand that this installer did not put there")
    if ver and not m.get("vise_installed"): out.append(f"VISE {ver}")
    mine = m.get("files", {}); other = lambda d, *t: [p for p in (v / d).iterdir() if (p.suffix.lower() in t) and p.relative_to(v).as_posix() not in mine] if (v / d).is_dir() else []
    n = len([p for p in other("scripts", ".luau", ".lua") if not p.name.startswith(("broom_flight", "wand_flashlight"))]) + len(other("mods", ".asi", ".dll")) + len([p for p in other("plugins", ".asi") if not p.name.startswith("vise-")])
    if n: out.append("other mods")
    return "This folder already has " + ", ".join(out) + "." if out else "This is a VODKA folder without mods."

def find_vodka(removing=False):  # the folder that gets changed: always shown in full, and never without a yes
    hint = "It's the folder that contains vodka.exe."; good = (lambda p: is_vodka(p) and manifest_path(p).is_file()) if removing else is_vodka
    if ARGS.vodka:
        v = pathlib.Path(ARGS.vodka)
        if not usable(v, is_vodka): raise Stop(f"VODKA is not in {ARGS.vodka}. {hint}")
        have = [v.absolute()]
    else: have = found(vodka_places, good)
    if ARGS.yes:
        if len(have) == 1: return have[0]
        raise Stop("There is more than one VODKA folder. Say which with --vodka." if have else f"VODKA was not found. {hint}")
    v = have[0] if len(have) == 1 else None
    if len(have) > 1:
        say("I found more than one VODKA folder:")
        for n, p in enumerate(have, 1): say(f"  {n}. {p}\n     {inside(p)}")
        while v is None:
            a = input("Type the number of the one to use, or o for another folder: ").strip().lower()
            if a == "o": break
            if a.isdigit() and 1 <= int(a) <= len(have): v = have[int(a) - 1]
    elif not have: say(f"I could not find {'this mod in a VODKA folder' if removing else 'your VODKA folder'}. {hint}")
    while True:
        if v is None: v = ask_folder("VODKA", is_vodka, hint)
        say(f"\n{'Remove the mod from' if removing else 'Install into'} this folder?\n  {v}\n  {inside(v)}")
        a = ""
        while a not in ("y", "yes", "n", "no"): a = input("Type y for yes, or n to choose another folder: ").strip().lower()
        if a[0] == "y": say(f"Chosen: {v}"); return v
        v = None

def visual_cpp():  # the programs that read the games need it, and so does VODKA
    d = pathlib.Path(os.environ.get("SystemRoot", "C:/Windows")) / "System32"
    if not all((d / f).is_file() for f in ("msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll")):
        raise Stop("Windows is missing the Microsoft Visual C++ runtime, which this installer and VODKA both need. Get it from Microsoft, install it, then start this again:\nhttps://aka.ms/vs/17/release/vc_redist.x64.exe")

def yes(question):
    if ARGS.yes: return True
    return input(f"{question} [y/n] ").strip().lower() in ("y", "yes")

def gta_stamp(p):
    with open(p, "rb") as f:
        head = f.read(4096)
    pe = struct.unpack_from("<I", head, 0x3C)[0]
    return struct.unpack_from("<I", head, pe + 8)[0], struct.unpack_from("<I", head, pe + 24 + 56)[0]

def running():
    r = subprocess.run(["tasklist", "/fo", "csv", "/nh"], capture_output=True, text=True, errors="replace").stdout.lower()
    return [n for n in ("vodka.exe", "vodka-launcher.exe", GTA_EXE) if f'"{n}"' in r]
def closed():
    r = running()
    if r: raise Stop("Close the game and the VODKA launcher first (" + ", ".join(r) + " is still running), then start this again.")

def about_pc():  # what helps when somebody sends the log
    w = sys.getwindowsversion(); note(f"Windows {w.major}.{w.minor}.{w.build}, {os.cpu_count()} threads, installer folder {APP}")
    for p in {APP.anchor, pathlib.Path.home().anchor}:
        try: note(f"free on {p} {shutil.disk_usage(p).free / 1e9:.1f} GB")
        except OSError: pass

def whole():  # antivirus programs sometimes take a file away
    want = read_json(HERE / "files.json"); bad = []
    for r, n in want.items():
        try: ok = (APP / r).stat().st_size == n
        except OSError: ok = False
        if not ok: bad.append(r)
    if bad: raise Stop("Some files of this download are missing or damaged:\n  " + "\n  ".join(bad[:8]) + (f"\n  and {len(bad) - 8} more" if len(bad) > 8 else "") + "\nYour antivirus may have removed them, or the zip was not fully extracted. Look in your antivirus history, then extract the whole zip again into a new folder.")

def only_one():  # two installers at once would get in each other's way
    import msvcrt
    f = open(APP / "running.lock", "w")
    try: msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
    except OSError: raise Stop("The installer is already running in another window.")
    return f

def synced(*folders):
    roots = {os.path.normcase(os.environ[k]) for k in ("OneDrive", "OneDriveConsumer", "OneDriveCommercial") if os.environ.get(k)}
    for p in folders:
        if any(os.path.normcase(str(p)).startswith(r + os.sep) for r in roots): say(f"\nNote: {p} is synced by OneDrive. That can lock files while they are copied. If something fails, pause OneDrive or move the folder.")

def writable(p):
    t = p / f"{OURS}-write-test.tmp"
    try: t.write_text("x"); t.unlink()
    except OSError: raise Stop(f"Windows does not let me write in this folder, so nothing was changed:\n  {p}\nIt may be read-only, inside Program Files, or protected by your antivirus (\"controlled folder access\"). Move it somewhere else, for example C:\\Games, or allow it.")

def changed_archives(gta):  # edited by another mod; a missing or unreadable one is not our business
    out = []
    for r, (size, head) in GTA_ARCHIVES.items():
        try:
            with open(gta / r, "rb") as f: same = (gta / r).stat().st_size == size and hashlib.sha256(f.read(4096)).hexdigest()[:16] == head
        except OSError: continue
        if not same: out.append(r.rsplit("/", 1)[-1])
    return out

def low_drives():  # VODKA warns when the drive of its shader cache or of the Windows page file has under 20 GB free
    ps = [launcher().get("cacheDir") or os.environ.get("APPDATA", "")]
    try:
        import winreg
        with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management") as k: ps += [re.sub(r"^\\\?\?\\", "", p) for p in winreg.QueryValueEx(k, "ExistingPageFiles")[0]]
    except (OSError, ImportError): pass
    out = {}
    for d in {pathlib.Path(p).anchor.upper() for p in ps if p}:
        try: gb = shutil.disk_usage(d).free / 2**30
        except (OSError, ValueError): continue
        if gb < 20: out[d] = gb
    return out

# ---- VISE ----
def vise_version(v):
    if not (v / "vise_core.dll").is_file(): return None
    return str(read_json(v / "vise-bundle.json").get("version") or "unknown")

def download(what, name):  # a fixed version from its official release page, only used when it is exactly the published file
    z = APP / "downloads" / what["url"].rsplit("/", 1)[1]
    if z.is_file() and sha(z) == what["sha"]: return z
    say(f"Downloading {name} {what['version']} from its official release page"); z.parent.mkdir(exist_ok=True); tmp = z.with_suffix(".part"); tmp.unlink(missing_ok=True)
    try:
        with urllib.request.urlopen(what["url"], timeout=60) as r, open(tmp, "wb") as f: shutil.copyfileobj(r, f)
    except (OSError, http.client.HTTPException):
        if subprocess.run(["curl.exe", "-sSL", "--fail", "-m", "600", "-o", str(tmp), what["url"]], capture_output=True).returncode or not tmp.is_file():
            raise Stop(f"{name} could not be downloaded, so nothing was installed. Check your internet connection and start this again.\nYou can also download it yourself from {what['url']} and put the zip in the downloads folder next to Install.cmd.")
    if sha(tmp) != what["sha"]: tmp.unlink(); raise Stop(f"The {name} download is not the file its makers published, so it was thrown away and nothing was installed. Try again later.")
    tmp.replace(z); return z

def get_openrage():
    with zipfile.ZipFile(download(OPENRAGE, "OpenRage")) as a:
        exe = [i for i in a.infolist() if i.filename.replace("\\", "/").rsplit("/", 1)[-1] == "openrage-cli.exe"]
        if len(exe) != 1: raise Stop("The OpenRage download is incomplete, so nothing was installed.")
        t = APP / "tools/openrage-cli.new"; t.write_bytes(a.read(exe[0])); t.replace(APP / "tools/openrage-cli.exe")

def get_vise(work):
    z = download(VISE, "VISE"); to = work / "vise"
    files = {}
    with zipfile.ZipFile(z) as a:
        for i in a.infolist():
            r = i.filename.removeprefix(VISE["folder"] + "/")
            if not i.is_dir() and VISE_FILES.fullmatch(r) and ".." not in r:
                (to / r).parent.mkdir(parents=True, exist_ok=True); (to / r).write_bytes(a.read(i)); files[r] = to / r
    missing = [n for n in NEEDED if n not in files]
    if missing: raise Stop("The VISE download is incomplete: " + ", ".join(missing))
    return files

# ---- install ----
def manifest_path(v): return v / OURS / "installed.json"
def other_type_list(v, manifest):
    mine = manifest.get("files", {}); r = "mods/stream/am_electronics.ztyp"
    for f in (v / "mods").rglob("am_electronics.*typ") if (v / "mods").is_dir() else ():
        rel = f.relative_to(v).as_posix()
        if rel not in mine and not (rel == r and (v / "mods/stream/addon/hl_broom_moontrimmer.zdr").is_file()): return rel

def write_manifest(v, m):
    p = manifest_path(v); p.parent.mkdir(exist_ok=True); t = p.with_suffix(".tmp"); t.write_text(json.dumps(m, indent=1), encoding="utf-8"); t.replace(p)

def free(p):  # a write-protected file can't be replaced or removed otherwise
    if p.is_file(): p.chmod(0o666)
    return p

def put(v, sources, aside, versions, vise=()):  # sources: path in the VODKA folder -> new file. The list is written first, so an interrupted install can be undone.
    old = read_json(manifest_path(v)); had = old.get("files", {}); m = dict(versions, files={}, folders=old.get("folders", []), aside=old.get("aside", [])); store = v / OURS / "replaced"
    for r in {q for s in sources for q in [x.as_posix() for x in pathlib.PurePosixPath(s).parents] if q != "."}:
        if not (v / r).exists() and r not in m["folders"]: m["folders"].append(r)
    new = {r: sha(p) for r, p in sources.items()}
    for r, h in new.items():
        e = dict(sha=h); f = v / r
        if r in vise: e["vise"] = True
        if r in had: e["replaced"] = had[r].get("replaced", False)
        elif f.is_file():
            e["replaced"] = True; (store / r).parent.mkdir(parents=True, exist_ok=True); shutil.copy2(f, store / r)
            if sha(f) != sha(store / r): raise Stop(f"Could not make a safe copy of {r}. Nothing was changed.")
        m["files"][r] = e
    for r in aside:
        (store / r).parent.mkdir(parents=True, exist_ok=True); shutil.copy2(v / r, store / r); m["aside"] = m["aside"] + [r] if r not in m["aside"] else m["aside"]
    gone = {r: e for r, e in had.items() if r not in new}
    m["files"].update(gone); write_manifest(v, m)
    try:
        if had and not old.get("complete"):
            for r in m["aside"]:  # the last install was cut off
                if (v / r).is_file() and (store / r).is_file() and sha(v / r) == sha(store / r): free(v / r).unlink()
        for r in aside: free(v / r).unlink()
        for r, p in sources.items():
            (v / r).parent.mkdir(parents=True, exist_ok=True); t = (v / r).with_name(pathlib.PurePosixPath(r).name + ".new"); free(t); shutil.copy2(p, t); free(v / r); t.replace(v / r)
            if sha(v / r) != new[r]: raise OSError(f"{r} did not arrive whole")
    except OSError as e:
        note(repr(e)); why = f"Copying stopped at {r}. Another program may be using that file, or your antivirus blocked it."
        if had: raise Stop(f"{why}\nStart Install.cmd again to finish.")
        take_out(v, quiet=True); raise Stop(f"{why}\nEverything was put back as it was.")
    for r in gone: take_back(v, r, m, store)
    m["complete"] = True; write_manifest(v, m); return m

def take_back(v, r, m, store):  # removes one of our files and puts the replaced one back; False if someone changed it since
    e = m["files"][r]; f = v / r
    if f.is_file() and sha(f) != e["sha"] and not (e.get("replaced") and sha(f) == sha(store / r)): return False
    if e.get("replaced"):
        if not f.is_file() or sha(f) != sha(store / r): f.parent.mkdir(parents=True, exist_ok=True); free(f); shutil.copy2(store / r, f)
        else: shutil.copystat(store / r, f)
        free(store / r).unlink()
    elif f.is_file(): free(f).unlink()
    del m["files"][r]; return True

def used_by_others(v, m):  # other VISE scripts or plugins that would stop working without VISE
    mine = m["files"]; out = [p.name for p in (v / "scripts").glob("*.lua*") if p.relative_to(v).as_posix() not in mine] if (v / "scripts").is_dir() else []
    return out + [p.name for p in (v / "plugins").glob("*.asi") if p.relative_to(v).as_posix() not in mine]

def take_out(v, quiet=False):
    m = read_json(manifest_path(v)); store = v / OURS / "replaced"
    if not m.get("files"): raise Stop("This mod is not installed in that folder (no list of its files was found), so nothing was changed.")
    for r in m["files"]:  # half-copied files of an interrupted install
        t = v / (r + ".new")
        if t.is_file(): free(t).unlink()
    others = used_by_others(v, m) if m.get("vise_installed") else []; vise = {r for r in m["files"] if m["files"][r].get("vise")} if others else set()
    left = [r for r in list(m["files"]) if r not in vise and not take_back(v, r, m, store)]
    for r in list(m.get("aside", [])):
        if (store / r).is_file():
            if not (v / r).exists(): shutil.copy2(store / r, v / r)
            (store / r).unlink()
        m["aside"].remove(r)
    if m.get("vise_installed") and not others and (v / "vise.log").is_file(): (v / "vise.log").unlink()
    shutil.rmtree(v / OURS, ignore_errors=True) if not left and not any(store.rglob("*.*")) or not left and not vise else write_manifest(v, m)
    for d in sorted(m.get("folders", []), key=len, reverse=True):
        try: (v / d).rmdir()
        except OSError: pass
    if quiet: return
    if left: say("These files were changed after the install, so I left them alone:\n  " + "\n  ".join(left))
    if vise: say("VISE stays, because these use it too: " + ", ".join(others))
    kept = [r for r in SAVED if (v / r).is_file()]
    if kept: say("Your keys and settings were kept in scripts/.data in case you come back.")

def install():
    say(f"VI Brooms and Spells {VERSION}, {datetime.datetime.now():%Y-%m-%d %H:%M}\n"); closed(); writable(APP); about_pc(); whole(); visual_cpp(); lock = only_one()
    hl = find("Hogwarts Legacy", ARGS.hogwarts, hogwarts_places, is_hogwarts, "You need your own copy installed. It's the folder that contains Phoenix.")
    gta = find("GTA VI", ARGS.gta, gta_places, is_gta, f"It's the folder that contains {GTA_EXE}.")
    if gta_stamp(gta / GTA_EXE) != GTA_STAMP: raise Stop("This mod needs GTA VI 1.0.2.1, and yours is another version. Nothing was changed.")
    v = find_vodka(); writable(v); synced(v, APP)
    old = read_json(manifest_path(v)); have = vise_version(v); own_vise = bool(old.get("vise_installed")); ours = {r for r, e in old.get("files", {}).items() if e.get("vise")}
    clash = other_type_list(v, old)
    if clash: raise Stop(f"Another mod already brings its own version of a game file this one needs: {clash}. The two can't be used together yet, so nothing was changed.")
    if have is None and (v / "xinput1_4.dll").is_file() and "xinput1_4.dll" not in old.get("files", {}): raise Stop("There is an xinput1_4.dll in your VODKA folder that is not from VISE. This mod needs that place for VISE. Remove the mod it belongs to first.")
    if have and not own_vise and have != VISE["version"]:
        say(f"\nYou have VISE {have}. This mod was made and tested with VISE {VISE['version']}. I can put {VISE['version']} in its place and keep a copy of your files. Uninstall brings them back. Your other VISE mods might need {have}.")
        if not yes(f"Use VISE {VISE['version']}?"): raise Stop("Nothing was changed.")
    if have and not own_vise and have == VISE["version"]:
        missing = [n for n in NEEDED if not (v / n).is_file()]
        if missing: say("Your VISE is missing some parts, they will be added: " + ", ".join(missing))
    work = pathlib.Path(ARGS.work).absolute() if ARGS.work else APP / "work"
    if len(str(work)) > 150: raise Stop("This folder's path is too long for Windows. Move it somewhere shorter, for example C:\\VI-Brooms-and-Spells, and start again.")
    if len(str(v)) > 200: raise Stop("The path of your VODKA folder is too long for Windows. Move it somewhere shorter and start again.")
    need = 0.7 if (work / "out").is_dir() else (2.5 if work.anchor.lower() == v.anchor.lower() else 2)
    for p, gb in ((work.parent, need), (v, 0.5)):
        if shutil.disk_usage(p).free < gb * 1e9: raise Stop(f"Not enough free space on {p.anchor} You have {shutil.disk_usage(p).free / 1e9:.1f} GB free and I need about {gb} GB. Nothing was changed.")
    print("\nNothing in the Hogwarts Legacy or GTA VI folders will be changed.")
    if not yes("Start? It takes about 5 to 15 minutes."): raise Stop("Nothing was changed.")
    from build_all import build
    work.mkdir(parents=True, exist_ok=True); stamp = work / "version.txt"  # a build of another version is not reused
    if not stamp.is_file() or stamp.read_text() != VERSION: shutil.rmtree(work / "done", ignore_errors=True); shutil.rmtree(work / "out", ignore_errors=True); stamp.write_text(VERSION)
    use_vise = own_vise or bool(ours - {"vise.ini"}) or have != VISE["version"] or any(not (v / n).is_file() for n in NEEDED); vise = get_vise(work) if use_vise else {}
    if have == VISE["version"] and not own_vise: vise = {r: p for r, p in vise.items() if r in ours or not (v / r).is_file()}  # yours stays as it is
    if not (v / "vise.ini").is_file() or "vise.ini" in old.get("files", {}): vise["vise.ini"] = HERE / "vise.ini"
    if not (work / "done/donors").is_file(): get_openrage()
    say("\nBuilding the mod")
    try: out = build(hl, gta, APP / "tools", work, say)
    except RuntimeError as e: 
        net = re.search(r"HttpRequest|No such host|SocketException|SSL connection|NameResolution|actively refused|timed out", str(e))
        space = shutil.disk_usage(work).free < 1e8
        why = "\n\nThis step needs the internet once. Check your connection, and whether a proxy, VPN or antivirus blocks github.com." if net else "\n\nThe drive is full." if space else ""
        raise Stop(f"Building stopped, and nothing was installed.\n{e}{why}\n\nStart Install.cmd again to carry on from here.")
    sources = {p.relative_to(out).as_posix(): p for p in sorted(out.rglob("*")) if p.is_file()}; n = len(sources); sources.update(vise)
    if running(): raise Stop("Everything is built, but the game or the VODKA launcher is open now, so nothing was copied yet.\nClose them and start Install.cmd again. It carries on from here and only takes a moment.")
    say(f"\nCopying into {v}")
    aside = [p.relative_to(v).as_posix() for p in (v / "plugins").glob("vise-*.asi") if p.relative_to(v).as_posix() not in sources] if have and not own_vise and have != VISE["version"] else []
    m = put(v, sources, aside, dict(version=VERSION, vise_installed=own_vise or have is None), vise)
    if not ARGS.keep_work: shutil.rmtree(work, ignore_errors=True)
    say(f"\nDone. {n} files of the mod" + (f" and VISE {VISE['version']}" if vise else "") + " are in place.\nStart GTA VI with VODKA. F1 gets you on a broom, Home takes out the wand.")
    odd = changed_archives(gta)
    if odd and not (v / "mods/vicerpf_mods.dll").is_file(): say(f"\nNote: another mod changed your GTA VI files ({', '.join(odd)}). If the game closes within seconds, that is why, not this mod.")
    for d, gb in sorted(low_drives().items()): say(f"\nNote: {d} has {gb:.0f} GB free. VODKA will warn about that, because it wants at least 20 GB there.")

def uninstall():
    say(f"VI Brooms and Spells, uninstall, {datetime.datetime.now():%Y-%m-%d %H:%M}\n"); closed(); lock = only_one()
    v = find_vodka(removing=True)
    if not manifest_path(v).is_file(): raise Stop(f"This mod is not installed in {v}, so nothing was changed.")
    take_out(v); say("\nDone. VI Brooms and Spells is removed.")

def main(argv=None):
    global ARGS
    for f in (sys.stdout, sys.stderr): f.reconfigure(errors="replace") if hasattr(f, "reconfigure") else None
    a = argparse.ArgumentParser(); a.add_argument("what", choices=("install", "uninstall"))
    for o in ("--hogwarts", "--gta", "--vodka", "--work"): a.add_argument(o)
    a.add_argument("--yes", action="store_true", help="answer every question with yes"); a.add_argument("--keep-work", action="store_true"); ARGS = a.parse_args(argv); code = 1
    try: (install if ARGS.what == "install" else uninstall)(); code = 0
    except Stop as e: say(f"\n{e}")
    except KeyboardInterrupt: say("\nStopped. Start Install.cmd again to carry on, or Uninstall.cmd to go back.")
    except Exception: import traceback; note(traceback.format_exc()); say("\nSomething unexpected went wrong.")
    if code: say(f"\nNeed help? Send this file. Your Windows user name is left out of it:\n  {LOGFILE}")
    return code

if __name__ == "__main__": sys.exit(main())
