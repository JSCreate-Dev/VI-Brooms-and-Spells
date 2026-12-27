"""v3 of the Elder Wand: v2 set up like the working brooms - colour picture only, the brooms' plain shine and relief, and their density number (3.0), so GTA asks for the whole picture. Writes only inside built/."""
import sys,struct,shutil,pathlib,hashlib;sys.dont_write_bytecode=True
M=pathlib.Path(__file__).resolve().parent;sys.path[:0]=[str(M),str(M.parent/'work')];import zdrmesh as Z,tangents;import zdr_slots
E=M/'built/hl_wand_elder';A='mods/stream/addon/hl_wand_elder.zdr';was=(E/A).read_bytes();z=bytearray(was)
for a in(0x35f0,0x3620,0x3650,0x3680):
    assert abs(struct.unpack_from('<f',z,a)[0]-.01556)<1e-4;struct.pack_into('<f',z,a,3.0)
for old,new,h in((0x05C4BF653E0D3100,0x00CFBD18239C7B54,0x24EA2A37),(0xE1180058E2FE02CE,0x98B01D59A7FC169E,0x58400F9A)):
    k=z.find(struct.pack('<Q',old));assert k>0 and z.find(struct.pack('<Q',old),k+1)<0;struct.pack_into('<Q',z,k,new);struct.pack_into('<I',z,k-16,h)
(E/A).write_bytes(z)
for n in('normal','specular'): (E/f'mods/textures/hl_wand_elder_{n}.dgtex').unlink(missing_ok=True)
d=[i for i,(p,q) in enumerate(zip(z,was)) if p!=q];print(len(d),'bytes changed');print(hashlib.sha256(z).hexdigest()[:12])
