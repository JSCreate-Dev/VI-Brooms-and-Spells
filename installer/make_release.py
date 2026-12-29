"""Puts the download together: our code plus the programs it runs. No game file goes in.
  python -B make_release.py --python <Python 3.12 folder with numpy and Pillow> --dotnet <dotnet folder> --exporter <built exporter folder> --exporter-license <file> --cue4parse <its source folder> --imagesharp-license <file>
      --sixng <folder with sixng.exe> --vgmstream <folder> --out <new folder>"""
import argparse, pathlib, shutil, sys
a = argparse.ArgumentParser()
for o in ("python", "dotnet", "exporter", "exporter-license", "cue4parse", "imagesharp-license", "sixng", "vgmstream", "out"): a.add_argument("--" + o, required=True, type=pathlib.Path)
A = a.parse_args(); REPO = pathlib.Path(__file__).resolve().parent.parent; OUT = A.out
if OUT.exists(): sys.exit(f"{OUT} is already there")
skip = shutil.ignore_patterns("__pycache__", "*.pyc", "*.pdb"); lic = OUT / "licenses"; lic.mkdir(parents=True)
def tree(a, b, ignore=skip): shutil.copytree(a, b, ignore=ignore)
def one(a, b): b.parent.mkdir(parents=True, exist_ok=True); shutil.copy2(a, b)
# Python, without the parts nothing here uses
for f in ("python.exe", "python3.dll", "python312.dll", "vcruntime140.dll", "vcruntime140_1.dll", "LICENSE.txt"): one(A.python / f, OUT / "python" / f)
tree(A.python / "DLLs", OUT / "python/DLLs", shutil.ignore_patterns("_test*", "_ctypes_test*", "tcl*", "tk*", "_tkinter*", "*.ico", "*.cat", "__pycache__"))
tree(A.python / "Lib", OUT / "python/Lib", shutil.ignore_patterns("site-packages", "test", "tests", "idlelib", "tkinter", "turtledemo", "ensurepip", "lib2to3", "__pycache__"))
site = A.python / "Lib/site-packages"
for d in ["numpy", "PIL"] + [p.name for p in site.iterdir() if p.name in ("numpy.libs", "pillow.libs") or p.name.startswith(("numpy-", "pillow-"))]:
    tree(site / d, OUT / "python/Lib/site-packages" / d, shutil.ignore_patterns("__pycache__", "tests", "*.lib", "*.pyi", "RECORD", "direct_url.json"))
# .NET, which the Hogwarts Legacy reader needs
newest = lambda d: max((p for p in d.iterdir() if p.name.startswith("10.0.")), key=lambda p: [int(x) for x in p.name.split(".")])
rt = newest(A.dotnet / "shared/Microsoft.NETCore.App"); fx = A.dotnet / "host/fxr" / rt.name
tree(rt, OUT / "tools/dotnet/shared/Microsoft.NETCore.App" / rt.name); tree(fx, OUT / "tools/dotnet/host/fxr" / rt.name)
for f in ("LICENSE.txt", "ThirdPartyNotices.txt"): one(A.dotnet / f, OUT / "tools/dotnet" / f)
tree(A.exporter, OUT / "tools/exporter", shutil.ignore_patterns("*.pdb", "osx", "win-arm64", "win-x86")); one(A.exporter_license, lic / "exporter-GPL-3.0.txt")
for f in ("LICENSE", "NOTICE"): one(A.cue4parse / f, lic / f"CUE4Parse-{f}.txt")
one(A.imagesharp_license, lic / "ImageSharp-LICENSE.txt"); one(REPO / "exporter/PACKAGES.txt", lic / "exporter-packages.txt")
one(A.sixng / "sixng.exe", OUT / "tools/sixng.exe"); one(A.sixng / "LICENSE", lic / "sixng-GPL-3.0.txt")
for f in sorted((REPO / "installer/licenses").iterdir()): one(f, lic / f.name)  # texts the programs do not bring along
tree(A.vgmstream, OUT / "tools/vgmstream", shutil.ignore_patterns("*.zip")); one(A.vgmstream / "COPYING", lic / "vgmstream-COPYING.txt")
for d in ("brooms", "gta", "hogwarts", "wand", "vise-tools"): tree(REPO / d, OUT / "app" / d)
for f in ("install.py", "build_all.py", "known.json", "vise.ini"): one(REPO / "installer" / f, OUT / "app/installer" / f)
for f in ("Install.cmd", "Uninstall.cmd"): one(REPO / "installer" / f, OUT / f)
for f in ("README.md", "LICENSE", "THIRD-PARTY.md"):
    if (REPO / f).is_file(): one(REPO / f, OUT / f)
    else: print("not there yet:", f)
import json
size = {p.relative_to(OUT).as_posix(): p.stat().st_size for p in sorted(OUT.rglob("*")) if p.is_file()}
(OUT / "app/installer/files.json").write_text(json.dumps(size, indent=0), encoding="utf-8")  # install.py checks that nothing went missing
print("files", sum(p.is_file() for p in OUT.rglob("*")), "MB", round(sum(p.stat().st_size for p in OUT.rglob("*") if p.is_file()) / 1e6))
