"""Shared by build_brooms.py and build_house.py: reads an exported broom, writes a GTA VI prop."""
import json, pathlib, struct, sys
import numpy as np

COLOUR = 0xC8E8C282
PLAIN = {0xC6F46E79: (0x00CFBD18239C7B54, 0x24EA2A37), 0x1E77BF4C: (0x98B01D59A7FC169E, 0x58400F9A)}  # shine and bumps: two plain pictures the game has already

def setup(scripts, donor, exports, out):
    S, DR, EXP, OUT = (pathlib.Path(a).absolute() for a in (scripts, donor, exports, out)); (OUT / "obj").mkdir(parents=True, exist_ok=True)
    sys.path[:0] = [str(S / "stream-texture"), str(S / "stream-prop")]
    import rsc8, zdr, zdr_slots as zs, drawable_write as dw, stream_prop as sp
    from mesh import read_obj
    donor = DR.read_bytes()

    def sections(path):
        g = json.loads(path.read_text()); blob = (path.parent / g["buffers"][0]["uri"]).read_bytes()
        def acc(i):
            a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]; n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
            return np.frombuffer(blob, {5126: "<f4", 5125: "<u4"}[a["componentType"]], a["count"] * n, v["byteOffset"]).reshape(-1, n)
        out = []
        for p in g["meshes"][0]["primitives"]:
            at = p["attributes"]; P, N, U = (acc(at[k]).astype(float) for k in ("POSITION", "NORMAL", "TEXCOORD_0")); F = acc(p["indices"]).astype(int).reshape(-1, 3)[:, ::-1]
            out.append((np.concatenate([P * [1, -1, -1], -N * [1, -1, -1], U], 1), F))  # Hogwarts meshes are inside out for GTA
        return out

    def write_obj(path, V, F):
        with open(path, "w") as h:
            h.write("usemtl broom\n"); h.writelines("v %.6f %.6f %.6f\n" % tuple(q[:3]) for q in V); h.writelines("vt %.6f %.6f\n" % (q[6], 1 - q[7]) for q in V)
            h.writelines("vn %.5f %.5f %.5f\n" % tuple(q[3:6]) for q in V); h.writelines("f %d/%d/%d %d/%d/%d %d/%d/%d\n" % tuple(i + 1 for i in t for _ in range(3)) for t in F)

    def write_zdr(name, obj, slot):
        mesh = read_obj(str(obj), {}, only={"broom"})
        z = bytearray(zs.patch_slots(bytes(dw.transplant(donor, *sp.DEFAULT_DR_FLAGS, [[(0, mesh)]], 0, [60, 120, 240, 9998])), {**PLAIN, COLOUR: slot}))
        r = zdr.Resource(bytes(z[16:]), struct.unpack_from("<I", z, 8)[0] & rsc8.SYSTEM_SIZE_MASK); t = r.sp(r.sp(0xB0)); assert zdr.u16(r.sys, r.sp(0xB0) + 8) == 48
        for k in range(0, 12, 3): struct.pack_into("<f", z, 16 + t + 16 * k, 400.0)  # full detail at any riding distance
        (OUT / f"{name}.zdr").write_bytes(z)

    return sections, write_obj, write_zdr, OUT, EXP
