"""Tells the game about the new props: adds every broom, ribbon and chip to a copy of GTA VI's own list am_electronics.
  python -B build_list.py <VISE's scripts folder> <am_electronics.#typ> <folder with all hl_broom_*, hl_house_ribbon_* and hl_chip_* .zdr files> <out .ztyp>"""
import pathlib, struct, sys
if len(sys.argv) != 5: sys.exit(__doc__)
S, TYP, IN, OUT = (pathlib.Path(a).absolute() for a in sys.argv[1:])
sys.path[:0] = [str(S / "stream-texture"), str(S / "stream-prop")]
import map_types as mt, stream_prop as sp
OLD = ["moontrimmer", "darkwizard", "silverarrow", "house"]; NEW = ["wildfire", "windwisp", "yewweaver"]
NAMES = [f"hl_broom_{b}" for b in OLD] + [f"hl_house_ribbon_{r}{i}" for r in "abc" for i in range(1, 6)] + [f"hl_chip_{b}" for b in OLD] + [f"hl_{k}_{b}" for b in NEW for k in ("broom", "chip")]
missing = [n for n in NAMES if not (IN / f"{n}.zdr").is_file()]
if missing: sys.exit("not found: " + ", ".join(missing))

def add(typ, flags, names):
    m = mt.Meta(typ); arr, ptrs = mt._archetypes(m); p = mt._find(m, ptrs, sp.DEFAULT_MODEL); old = len(ptrs)
    ib, lb = p & mt.BLOCK_MASK, m.u64(arr) & mt.BLOCK_MASK; size = m.structs[m.blocks[ib - 1][0]][0]; at = m.where(p, size); item = bytes(m.s[at:at + size])
    off = mt._grow_block(m, ib, size, item * len(names)); fresh = [ib | (off + size * k) << 20 for k in range(len(names))]
    for n, q in zip(names, fresh): mt._rename(m, m.where(q), sp.DEFAULT_MODEL, n)
    lo = mt._grow_block(m, lb, 8, struct.pack(f"<{old + len(names)}Q", *ptrs, *fresh)); struct.pack_into("<Q", m.s, arr, lb | lo << 20); struct.pack_into("<HH", m.s, arr + 8, *[old + len(names)] * 2)
    for n, q in zip(names, fresh):  # size of the model, and how far away it still gets its sharp picture
        z = (IN / f"{n}.zdr").read_bytes(); q = m.where(q); m.s[q + 0x40:q + 0x68] = z[0x40:0x4C] + z[0x50:0x5C] + z[0x30:0x40]; struct.pack_into("<f", m.s, q + m.field("CBaseArchetypeDef", "hdTextureDist"), 100.0)
    return old, old + len(names), mt.resource(bytes(m.s), *flags)

old, new, data = add(TYP.read_bytes(), sp.DEFAULT_TYP_FLAGS, NAMES)
OUT.parent.mkdir(parents=True, exist_ok=True); OUT.write_bytes(data); print("props in the list:", old, "->", new)
