"""Takes every file listed in assets.txt out of your own copy of Hogwarts Legacy. The game folder is only read.
  python -B get_exports.py <Hogwarts Legacy folder> <FortniteExport.exe> <out folder>
Give this repo's own folder as the out folder and the files land where the builders look for them. Files that are there already are kept.
The first run downloads two small unpacking libraries (Oodle and zlib-ng) into <out>/exporter-work. Needs numpy."""
import json, os, pathlib, struct, subprocess, sys
import numpy as np

if len(sys.argv) != 4: sys.exit(__doc__)
GAME, EXE, OUT = (pathlib.Path(a).absolute() for a in sys.argv[1:])
PAKS = GAME / "Phoenix" / "Content" / "Paks"; WORK = OUT / "exporter-work"
if not any(PAKS.glob("*.utoc")): sys.exit(f"no Hogwarts Legacy files in {PAKS}")
if not EXE.is_file(): sys.exit(f"not found: {EXE}")
if OUT == GAME or GAME in OUT.parents: sys.exit("the out folder must not be inside the game folder")
END = {"tex": ".png", "anim": ".psa", "mesh": ".psk", "raw": "", "wem": ".wem"}

def target(kind, path, folder):
    return OUT / folder / ((path.split("#")[1] if kind == "wem" else path.rsplit("/", 1)[1]) + END[kind])

def export(lines):
    WORK.mkdir(parents=True, exist_ok=True)
    cfg = WORK / "config.json"; lst = WORK / "list.txt"
    cfg.write_text(json.dumps({"fortnite": str(PAKS), "unreal_version": "GAME_HogwartsLegacy", "aes_key": "", "aes_url": "", "mappings_url": "", "use_fmodel": "no", "work": str(WORK)}), encoding="utf-8")
    lst.write_text("".join("\t".join(l) + "\n" for l in lines), encoding="utf-8")
    r = subprocess.run([str(EXE), "trial", str(lst), str(OUT)], env={**os.environ, "EMOTE_CONFIG": str(cfg)}, capture_output=True, text=True, encoding="utf-8", errors="replace")
    bad = [l for l in r.stdout.splitlines() if l.startswith("FAILED")]
    if bad or r.returncode: sys.exit("the exporter could not read everything:\n" + "\n".join(bad or [(r.stdout + r.stderr)[-1500:]]))

def chunks(data, head):  # head: size of a chunk's header; .bnk = name + size, .psk = name + kind + size + count
    at = 0
    while at + head <= len(data):
        name = data[at:at + (4 if head == 8 else 20)].split(b"\0")[0].decode()
        size, n = (1, struct.unpack_from("<I", data, at + 4)[0]) if head == 8 else struct.unpack_from("<ii", data, at + 24)
        yield name, size, n, data[at + head:at + head + size * n]; at += head + size * n

def cut(bank, wants):  # one sound bank -> its .wem files
    c = {name: d for name, _, _, d in chunks(bank.read_bytes(), 8)}
    where = {str(i): (o, n) for i, o, n in struct.iter_unpack("<3I", c["DIDX"])}
    for t in wants:
        if t.stem not in where: sys.exit(f"{t.stem} is not in {bank.name}")
        o, n = where[t.stem]; t.parent.mkdir(parents=True, exist_ok=True); t.write_bytes(c["DATA"][o:o + n])

def gltf(psk, pictures):  # .psk in centimetres, z up -> .gltf in metres, y up. Points, faces and picture positions stay the same.
    c = {name: (s, n, d) for name, s, n, d in chunks(psk.read_bytes(), 32)}
    s, n, w = c["VTXW0000"]; w = np.frombuffer(w, np.uint8).reshape(n, s)
    pos = np.frombuffer(c["PNTS0000"][2], "<f4").reshape(-1, 3)[w[:, :4].copy().view("<u4")[:, 0]] / 100
    pos = pos[:, [0, 2, 1]].astype("<f4"); uv = w[:, 4:12].copy().view("<f4"); uv[:, 1] = 1 - uv[:, 1]
    s, n, f = c["FACE0000"]; f = np.frombuffer(f, np.uint8).reshape(n, s)
    tri = f[:, :6].copy().view("<u2").astype("<u4")[:, [0, 2, 1]]; part = f[:, 6]
    flat = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]]); nm = np.zeros_like(pos)
    for k in range(3): np.add.at(nm, tri[:, k], flat)
    nm /= np.maximum(np.linalg.norm(nm, axis=1, keepdims=True), 1e-12)
    blob = bytearray(); views = []; acc = []
    def add(a, kind, number):
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes)); blob.extend(a.tobytes())
        d = dict(bufferView=len(views) - 1, componentType=number, count=len(a), type=kind)
        if kind == "VEC3": d.update(min=a.min(axis=0).tolist(), max=a.max(axis=0).tolist())
        acc.append(d); return len(acc) - 1
    at = dict(POSITION=add(pos, "VEC3", 5126), NORMAL=add(nm, "VEC3", 5126), TEXCOORD_0=add(uv, "VEC2", 5126)); many = range(len(pictures))
    prims = [dict(attributes=at, indices=add(tri[part == g].reshape(-1), "SCALAR", 5125), material=min(g, len(pictures) - 1)) for g in sorted(set(part.tolist()))]
    g = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=psk.stem)], meshes=[dict(primitives=prims)],
             buffers=[dict(uri=psk.stem + ".bin", byteLength=len(blob))], bufferViews=views, accessors=acc, images=[dict(uri=p) for p in pictures], textures=[dict(source=i) for i in many],
             materials=[dict(doubleSided=True, pbrMetallicRoughness=dict(baseColorTexture=dict(index=i), metallicFactor=0, roughnessFactor=0.8)) for i in many])
    psk.with_suffix(".bin").write_bytes(blob); psk.with_suffix(".gltf").write_text(json.dumps(g))

BROOMS = {"SK_MoonTrimmerBroom": ["T_MoonTrimmer_broom_D"], "SK_DarkWizardBroom_02": ["T_DarkWizard_Broom_02_D"], "SK_SilverArrowBroom": ["T_SilverArrow_Broom_D"], "SK_HouseBroom": ["T_House_Broom_P_D"],
          "SK_WildFireBroom": ["T_WildFire_D"], "SK_WindWispBroom": ["T_WindWisp_D", "T_WindWisp_lantern_D"], "SK_YewWeaverBroom": ["T_Broom_YewWeave_02_D"]}
text = (pathlib.Path(__file__).parent / "assets.txt").read_text(encoding="utf-8")
ALL = [tuple(l.split("\t")) for l in text.splitlines() if l.strip() and l[0] != "#"]
todo = [l for l in ALL if not target(*l).exists()]; banks = {}
for l in todo:
    if l[0] == "wem": banks.setdefault(l[1].split("#")[0], []).append(target(*l))
if todo: export([l for l in todo if l[0] != "wem"] + [("raw", b, "exporter-work/banks") for b in banks])
for b, wants in banks.items(): cut(WORK / "banks" / b.rsplit("/", 1)[1], wants)
for name, pictures in BROOMS.items(): gltf(OUT / "brooms" / "exports" / (name + ".psk"), [p + ".png" for p in pictures])
missing = [l for l in ALL if not target(*l).exists()]
print(f"{len(ALL)} files listed, {len(todo)} taken now, {len(missing)} missing, {len(BROOMS)} broom models converted")
for l in missing: print("missing", l[1])
sys.exit(bool(missing))
