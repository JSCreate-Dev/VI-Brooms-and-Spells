"""Smoke flight poses: Hogwarts Legacy .psa -> GTA VI clip files (.zcd) for mods/stream/addon. No game file is edited.
  python -B build_smoke_clips.py <folder with the .psa files> <skeleton.glb> <VISE's scripts folder> <out folder>
One clip per file, named smokeflight@<id>. Every file is read back and compared with the source pose."""
import os, struct, sys, types
import numpy as np
if len(sys.argv) != 5: sys.exit(__doc__)
RAW, SKELETON, VISE, OUT = sys.argv[1:]
# the converter asks a config module for the skeleton
sys.modules['config'] = types.SimpleNamespace(SKEL=SKELETON)
sys.path[:0] = [os.path.join(VISE, 'stream-anim'), os.path.join(os.path.dirname(os.path.abspath(__file__)), 'converter')]
import zcd_write as zw, psa, zcd
from psa import qc, qm, qn
from retarget import run
from view import pose
GLIDE = 'Dem_Gliding_Loop_anm'
CLIPS = {'float': 'GhstM_BM_Float_Loop_Fwd_anm', 'glide': GLIDE, 'rolll': GLIDE, 'rollr': GLIDE}  # id: Hogwarts clip
ROLL = {'rolll': -1, 'rollr': 1}  # which way round the flight axis (+Y)
def fit(a):
    """The Dementor is about 1.8 x as tall as a person: bring the hip height down to the player's. Returns the size ratio."""
    ix = {n: i for i, n in enumerate(a['names'])}; leg = lambda p: np.linalg.norm(p[ix['LeftLeg']]) + np.linalg.norm(p[ix['LeftFoot']])
    size = leg(a['pos'][0]) / leg(a['rp']); a['pos'] = a['pos'].copy()
    if abs(size - 1) > .05: a['pos'][:, ix['Hips']] /= size
    return size
def channels(tracks, frames, bits, root_space='native'):
    """As zcd_write's, but the rebuilt quaternion component is the one that never crosses zero (the root sits near w = 0 here), kind 8 if none."""
    keyed = sorted((zw.TRACKS[t['kind']][0], zw._bone_hash(t['bone']), t['kind'], t['v']) for t in [dict(t, v=i) for i, t in enumerate(tracks)])
    ch, built = [], []
    for ti, (kh, bone, kind, i) in enumerate(keyed):
        v = np.asarray(tracks[i]['keyframes'], float); built.append((bone, kh, zw.TRACKS[kind][1]))
        if kind == 'boneRotation':
            v = v / np.linalg.norm(v, axis=1, keepdims=True); v = v.copy()
            for f in range(1, len(v)):
                if v[f] @ v[f - 1] < 0: v[f] *= -1
            if np.abs(v - v[0]).max() < 3e-4:
                q = v[0] if v[0, 3] >= 0 else -v[0]; ch.append(zw._Chan(0, ti, 0, tuple(q[:3]))); continue
            ok = [c for c in range(4) if (v[:, c] > 0).all() or (v[:, c] < 0).all()]; k = max(ok, key=lambda c: np.abs(v[:, c]).min()) if ok else None
            if k is not None and np.abs(v[:, k]).min() > .15:
                if v[0, k] < 0: v = -v
                cols = [c for c in range(4) if c != k]; ch.append(zw._Chan(7, ti, k, None))
            else: cols = list(range(4)); ch.append(zw._Chan(8, ti, 0, None))
        else: cols = range(3)
        for j, c in enumerate(cols):                          # stored packed: the rebuilt component is inserted at k
            col = v[:, c]
            ch.append(zw._Chan(2, ti, j, float(col[0])) if np.ptp(col) < 1e-6 else zw._Chan(4, ti, j, zw._quantize(list(map(float, col)), bits)))
    return built, ch
def block(ch, frames, nt):
    """zcd_write refuses kind 8; it has no parameters, so let it through as an extra list."""
    eight = [c for c in ch if c.kind == 8]
    if not eight:
        blob, n = BLOCK(ch, frames, nt); blob = bytearray(blob); struct.pack_into('<I', blob, 0x10, n + 0x20); return bytes(blob), n   # end of the lists counts the header, as in the game's own files
    blob, _ = BLOCK([c for c in ch if c.kind != 8], frames, nt); do, ie = struct.unpack_from('<2I', blob, 0xC); nf, st = struct.unpack_from('<2H', blob, 0x16)
    ca = 0x20 + do + nf * st; cnt = list(struct.unpack_from('<11H', blob, ca)); ids = [c.track << 2 for c in eight]; ids += [nt << 2] * (-len(ids) % 4); cnt[8] = len(eight)
    body = bytearray(blob[:ca] + struct.pack('<11H', *cnt) + blob[ca + 22:] + struct.pack(f'<{len(ids)}H', *ids)); n = len(body) - 0x20  # kinds 9 and 10 are empty, so 8 is last
    struct.pack_into('<I', body, 4, n); struct.pack_into('<I', body, 0x10, n + 0x20); return bytes(body), n
BLOCK = zw._block_bytes; zw._build_channels = channels; zw._block_bytes = block

def roll(R, sign, n=31):
    """First second of the glide, blended back to its first frame, plus one full turn of the whole body about the flight axis through the pelvis."""
    T = {}; ease = lambda x: x * x * (3 - 2 * x); f = np.arange(n) / (n - 1); back = ease(np.clip((f - .5) / .5, 0, 1))[:, None]
    for k, v in R['tracks'].items():
        v = np.asarray(v, float); v = v[:n].copy() if v.ndim == 2 else np.tile(v, (n, 1)); first = v[:1]
        if k[1] == 'rotation': v = np.where((v * first).sum(1, keepdims=True) < 0, -v, v); v = qn(v * (1 - back) + first * back)
        else: v = v * (1 - back) + first * back
        T[k] = v
    h = np.radians(360) * ease(f) * sign / 2; q = np.stack([0 * h, np.sin(h), 0 * h, np.cos(h)], 1); rr, rt = ('SKEL_ROOT', 'rotation'), ('SKEL_ROOT', 'translation')
    pel = np.array([pose(R['skel'], T, i)['SKEL_Pelvis'] for i in range(n)])
    T[rt] = pel + psa.qr(q, T[rt] - pel); T[rr] = qn(qm(q, T[rr])); R['tracks'] = T; R['n'] = n
def make(cid):  # one clip; several run at the same time
    name = CLIPS[cid]
    p = os.path.join(RAW, name + '.psa')
    if not os.path.exists(p): sys.exit('not found: ' + p)
    a = psa.read(p); a['rot'][:, 0] = qc(a['rot'][:, 0])      # root keys are stored un-conjugated (the upside-down rider fix)
    size = fit(a)
    R = run(dict(a, rate=30.)); n = R['n']
    root = ('SKEL_ROOT', 'translation'); rt = np.array(R['tracks'][root], float); travel = rt[-1] - rt[0]
    rt = rt - np.linspace(0, 1, n)[:, None] * (travel * [1, 1, 0]); R['tracks'][root] = rt                                     # no sideways or forward travel over a loop
    rt = rt - np.mean([pose(R['skel'], R['tracks'], f)['SKEL_Pelvis'] for f in range(0, n, 5)], axis=0) * [1, 1, 0]            # the pelvis over the player's own position
    if cid == 'float': rt = rt - [0, 0, .22]                       # whole body lower, so float -> glide does not drop
    R['tracks'][root] = rt
    if cid in ROLL: roll(R, ROLL[cid]); n = R['n']
    for step in (1, 2, 3):                                    # long clips: fewer keys per second until they fit one page
        k = np.arange(0, n, step); fps = 30 / step
        tr = [dict(bone=b, kind='boneRotation' if t == 'rotation' else 'boneTranslation', keyframes=np.asarray(v)[k]) for (b, t), v in R['tracks'].items()
              for v in [v if np.ndim(v) == 2 else np.tile(v, (n, 1))]]
        try: blob = zw.compile_clips('smokeflight@' + cid, [dict(name=cid, fps=fps, frames=len(k), tracks=tr, root_space='native')], 11, 12); break
        except SystemExit as e: blob = None
    if not blob: sys.exit(f'{cid}: too long, {n} frames')
    D = zcd.parse(blob[16:]); an = D['anims'][0]; names = {zcd.joaat(x): x for x in R['skel'][0]}
    T = {(names[b], 'rotation' if t == zcd.ROT else 'translation'): v[:, :4 if t == zcd.ROT else 3] for (b, t), (ty, v) in an['tracks'].items()}
    J = ('SKEL_Pelvis', 'SKEL_Head', 'SKEL_L_Hand', 'SKEL_R_Hand', 'SKEL_L_Foot', 'SKEL_R_Foot'); er = []
    for j, f in enumerate(k):
        A, B = pose(R['skel'], T, j), pose(R['skel'], R['tracks'], f); er += [np.linalg.norm(A[x] - B[x]) * 100 for x in J]
    P = pose(R['skel'], T, 0); up = P['SKEL_Head'][2] - P['SKEL_Pelvis'][2]
    open(os.path.join(OUT, f'smokeflight@{cid}.zcd'), 'wb').write(blob)
    A, B = pose(R['skel'], T, 0), pose(R['skel'], T, len(k) - 1); seam = max((float(np.linalg.norm(A[x] - B[x]) * 100), x) for x in A if x.startswith('SKEL_'))
    return dict(size=round(float(size), 3), seam_cm=(round(seam[0], 2), seam[1]), ms=round(D['clips'][0]['duration'] * 1000), fps=fps, bytes=len(blob), err_cm=round(float(max(er)), 2), head_above_pelvis=round(float(up), 2))

if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(min(6, os.cpu_count() or 2)) as pool:
        for n, (cid, info) in enumerate(zip(CLIPS, pool.map(make, CLIPS)), 1): print(f'{n}/{len(CLIPS)}', cid, info, flush=True)
