"""Riding clips: Hogwarts Legacy .psa -> GTA VI clip files (.zcd) for mods/stream/addon. No game file is edited.
  python -B build_clips.py <folder with the .psa files> <skeleton.glb> <VISE's scripts folder> <out folder>
One clip per file, named hlbroom@<id>. Every file is read back and compared with the source pose."""
import json, os, struct, sys, tempfile, types
import numpy as np
if len(sys.argv) != 5: sys.exit(__doc__)
RAW, SKELETON, VISE, OUT = sys.argv[1:]
# the converter asks a config module for the skeleton
sys.modules['config'] = types.SimpleNamespace(SKEL=SKELETON)
sys.path[:0] = [os.path.join(VISE, 'stream-anim'), os.path.join(os.path.dirname(os.path.abspath(__file__)), 'converter')]
import zcd_write as zw, psa, zcd
from psa import qc
from retarget import run
from view import pose
N = 'Hu_Broom_FlyNoStirrups_'; I = 'Hu_Broom_NoStirrups_Idlebreak_Hover_'; R_ = 'Hu_Broom_Fly_Rct_Impact_'; H_ = 'Hu_Broom_Hover_Rct_Impact_'
CLIPS = {  # id: Hogwarts clip
 'idle_look': I + 'Look_LR_anm', 'idle_cheek': I + 'RubCheek_anm', 'idle_stretch': I + 'Stretch_v1_anm', 'idle_bugs': I + 'SwatBugs_v1_anm', 'idle_wave': I + 'Wave_v1_anm',
 'go_fwd': 'Hu_Broom_Flynostirrups_Hover_Fly_Fwd_anm', 'go_left': 'Hu_Broom_Flynostirrups_Hover_Fly_Lft_anm', 'go_right': 'Hu_Broom_Flynostirrups_Hover_Fly_Rht_anm',
 'mount_walk': 'Hu_Broom_Mount_Fly_fWalk_anm', 'mount_water': 'Hu_Broom_Mount_Hover_fWater_anm', 'mount_land': 'Hu_Broom_Mount_Hover_Land_anm',
 'hit_l': R_ + 'Lht_Lft_anm', 'hit_r': R_ + 'Lht_Rht_anm', 'hit_f': R_ + 'Lht_Fwd_anm', 'hit_b': R_ + 'Lht_Bwd_anm',
 'hvy_l': R_ + 'Hvy_Lft_anm', 'hvy_r': R_ + 'Hvy_Rht_anm', 'hvy_f': R_ + 'Hvy_Fwd_anm', 'hvy_b': R_ + 'Hvy_Bwd_anm',
 'hhit_l': H_ + 'Lht_Lft_anm', 'hhit_r': H_ + 'Lht_Rht_anm', 'hhit_f': H_ + 'Lht_Fwd_anm', 'hhit_b': H_ + 'Lht_Bwd_anm',
 'smash': 'Hu_BroomSpline_Fly_Fast_Rct_Smash_anm', 'hardfront': N + 'Collision_Front_hard_anm', 'reach': 'Hu_Broom_Fly_Reach_anm',
 'revelio_fly': 'Hu_Broom_Fly_Fast_Cast_Revelio_anm', 'revelio_hover': 'Hu_Broom_Hover_Cast_Revelio_anm',
 'fastroll_l': 'Hu_BroomSpline_Fly_Fast_BarrelRoll_Lft_anm', 'fastroll_r': 'Hu_BroomSpline_Fly_Fast_BarrelRoll_Rht_anm',
 'fall_fly': 'Hu_Broom_Fly_Rct_Death_anm', 'fall_hover': 'Hu_Broom_Hover_Rct_Death_anm',
}
# the riding clips themselves (were dance clips inside anim.rpf before)
CLIPS.update({
 'mount': 'Hu_Broom_Mount_Hover_anm', 'mountrun': 'Hu_Broom_Mount_Fly_fJog_anm', 'mountair': 'Hu_Broom_Mount_Hover_fAir_anm', 'intofly': N + 'Hover_IntoFly_anm', 'intohover': N + 'Fly_IntoHover_anm',
 'hover': N + 'Hover_Idle_anm', 'hup': N + 'Hover_Idle_Up_anm', 'hdn': N + 'Hover_Idle_Dn_anm', 'hl': N + 'Hover_Idle_Lft_anm', 'hr': N + 'Hover_Idle_Rht_anm',
 'fwd': N + 'Idle_Fwd_anm', 'sl': N + 'Slow_Lft_anm', 'sr': N + 'Slow_Rht_anm', 'sup': N + 'Slow_Up_anm', 'sdn': N + 'Slow_Dn_anm',
 'fl': N + 'Fast_Lft_anm', 'fr': N + 'Fast_Rht_anm', 'fup': N + 'Fast_Up_anm', 'fdn': N + 'Fast_Dn_anm',
 'tfwd': N + 'Turbo_Fwd_anm', 'tl': N + 'Turbo_Lft_anm', 'tr': N + 'Turbo_Rft_anm', 'tup': N + 'Turbo_Up_anm', 'tdn': N + 'Turbo_Dwn_anm',
 'dis': 'Hu_Broom_NoStirrups_Dismount_anm', 'disrun': 'Hu_Broom_Dismount_2Jog_anm', 'disair': 'Hu_Broom_Dismount_JumpAir_anm', 'disdive': 'Hu_Broom_Dismount_Dive_anm',
 'rolll': N + 'BarrelRoll_Turbo_left_anm', 'rollr': N + 'BarrelRoll_Turbo_right_anm'})
CLIPS.update({'crashwall': 'Hu_Broom_Fly_Rct_Collision_Wall_anm', 'bumpfront': R_ + 'Lht_Fwd_anm', 'crashleft': R_ + 'Hvy_Lft_anm', 'crashright': R_ + 'Hvy_Rht_anm'})
for unused in ('hvy_f', 'hvy_b', 'smash', 'hardfront', 'reach', 'revelio_fly', 'revelio_hover', 'fall_hover'): del CLIPS[unused]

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

def make(cid):  # one clip; several run at the same time
    name = CLIPS[cid]
    p = os.path.join(RAW, name + '.psa')
    if not os.path.exists(p): sys.exit('not found: ' + p)
    a = psa.read(p); a['rot'][:, 0] = qc(a['rot'][:, 0])      # root keys are stored un-conjugated (the upside-down rider fix)
    R = run(dict(a, rate=30.)); n = R['n']
    for step in (1, 2, 3):                                    # long clips: fewer keys per second until they fit one page
        k = np.arange(0, n, step); fps = 30 / step
        tr = [dict(bone=b, kind='boneRotation' if t == 'rotation' else 'boneTranslation', keyframes=np.asarray(v)[k]) for (b, t), v in R['tracks'].items()
              for v in [v if np.ndim(v) == 2 else np.tile(v, (n, 1))]]
        try: blob = zw.compile_clips('hlbroom@' + cid, [dict(name=cid, fps=fps, frames=len(k), tracks=tr, root_space='native')], 11, 12); break
        except SystemExit as e: blob = None
    if not blob: sys.exit(f'{cid}: too long, {n} frames')
    D = zcd.parse(blob[16:]); an = D['anims'][0]; names = {zcd.joaat(x): x for x in R['skel'][0]}
    T = {(names[b], 'rotation' if t == zcd.ROT else 'translation'): v[:, :4 if t == zcd.ROT else 3] for (b, t), (ty, v) in an['tracks'].items()}
    J = ('SKEL_Pelvis', 'SKEL_Head', 'SKEL_L_Hand', 'SKEL_R_Hand', 'SKEL_L_Foot', 'SKEL_R_Foot'); er = []
    for j, f in enumerate(k):
        A, B = pose(R['skel'], T, j), pose(R['skel'], R['tracks'], f); er += [np.linalg.norm(A[x] - B[x]) * 100 for x in J]
    P = pose(R['skel'], T, 0); up = P['SKEL_Head'][2] - P['SKEL_Pelvis'][2]
    open(os.path.join(OUT, f'hlbroom@{cid}.zcd'), 'wb').write(blob)
    return dict(ms=round(D['clips'][0]['duration'] * 1000), fps=fps, bytes=len(blob), err_cm=round(float(max(er)), 2), head_above_pelvis=round(float(up), 2))

if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(min(6, os.cpu_count() or 2)) as pool:
        for n, (cid, info) in enumerate(zip(CLIPS, pool.map(make, CLIPS)), 1): print(f'{n}/{len(CLIPS)}', cid, info, flush=True)
