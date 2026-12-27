"""v4 of the Elder Wand: all three Hogwarts pictures at 1024 (colour, relief, shine) in the sewing machine's slots. Same shape and density number (3.0) as the installed v3.
Writes only inside built/hl_wand_elder/v4-1024. python -B build_v4.py"""
import sys,struct,pathlib,hashlib,subprocess;sys.dont_write_bytecode=True
M=pathlib.Path(__file__).resolve().parent;sys.path[:0]=[str(M),str(M.parent/'work')]
import numpy as np,zdrmesh as Z,zdr_slots;from dgtex import mm3_64;from PIL import Image
GAME=pathlib.Path(__import__('os').environ['GTA6_DIR']);O=M/'built/hl_wand_elder/v4-1024';TEX=Z.V/'stream-texture/stream_texture.py'
SRC=M/'built/hl_wand_elder/mods/stream/addon/hl_wand_elder.zdr';z=bytearray(SRC.read_bytes());assert hashlib.sha256(z).hexdigest()[:12]=='df16c7cdc8a6','not the installed v3'
lend=next(p for p in (M/'slots/dr').rglob('hash_%016x*'%mm3_64('prop_am_sewing_01a')) if p.is_file()).read_bytes()
h32=lambda k:struct.unpack_from('<I',lend,lend.find(struct.pack('<Q',k))-16)[0]
NEW={'diffuse':(0xDD0BE7995D1F8A37,3,'T_ElderWand_D'),'specular':(0xDF0C30996726C9A3,3,'T_ElderWand_SRO'),'normal':(0xFCAEAF3571427BBA,2,'T_ElderWand_N')}
BROOMS={0x874B4AE86FEAD92F,0x1B71EDBADAB1B7E8,0xF91FE763B23CAA40,0x6817C7A51582D236,0xA105282D2F6F2839,0x82C14566B933398D,0xCB4BAB040E91077A,0x4428E73FA1E39D6A,0x594228E9ABD43636,0xAA804AC9E043A939,0xE4311782DAE8CAB1,0x490C3E6AE21ECA19,0x4F0E7BD68C5AD561,0xFB9893DAE764618E}
assert not BROOMS&{v[0] for v in NEW.values()}
def point(at,old,new): # exact place: the donor's unused second material names the same plain pictures and stays as it is
    assert struct.unpack_from('<Q',z,at)[0]==old,hex(at);struct.pack_into('<Q',z,at,new);struct.pack_into('<I',z,at-16,h32(new))
point(0x5a18,0x775AF8E7334FCB6C,NEW['diffuse'][0]);point(0x5a78,0x00CFBD18239C7B54,NEW['specular'][0]);point(0x5a98,0x98B01D59A7FC169E,NEW['normal'][0])
point(0x5bb8,0x490C3E6AE21ECA19,NEW['diffuse'][0])                                   # left over from the broom's donor
a=O/'mods/stream/addon';t=O/'mods/textures';a.mkdir(parents=True,exist_ok=True);t.mkdir(parents=True,exist_ok=True)
(a/'hl_wand_elder.zdr').write_bytes(z);(a/'hl_wand_elder.ztyp').write_bytes(SRC.with_suffix('.ztyp').read_bytes())
for lab,(key,pool,pic) in NEW.items():
    im=np.asarray(Image.open(M/'textures'/(pic+'.png')).convert('RGB'),float);im=im.reshape(1024,2,1024,2,3)
    if lab=='normal': v=(im/127.5-1).mean((1,3));v/=np.linalg.norm(v,axis=2)[...,None];im=(v+1)*127.5     # shrink as directions
    elif lab=='diffuse': im=(((im/255)**2.2).mean((1,3))**(1/2.2))*255                                      # as light
    else: im=im.mean((1,3))
    f=O/f'wand_{lab}.png';Image.fromarray(im.round().clip(0,255).astype('uint8')).save(f)
    r=subprocess.run([sys.executable,'-I','-B',str(TEX),'replace','--pool',str(GAME/f'data/ttdb/props/ttdb_props_{pool}_3.ttpf'),'--key',f'0x{key:016X}','--png',str(f),'--out',str(t/f'hl_wand_elder_{lab}.dgtex')],capture_output=True,text=True);assert r.returncode==0,r.stdout+r.stderr;print(r.stdout.strip()[-200:])
for s in zdr_slots.read_slots(bytes(z)): print(s['name'],'%016X'%s['key'])
print('density',[struct.unpack_from('<f',z,x)[0] for x in(0x35f0,0x3620,0x3650,0x3680)],'bytes changed',sum(p!=q for p,q in zip(z,SRC.read_bytes())),'any broom slot left:',any(struct.pack('<Q',k) in z for k in BROOMS))
for p in sorted((O/'mods').rglob('*.*')): print(p.relative_to(O),p.stat().st_size,hashlib.sha256(p.read_bytes()).hexdigest()[:12])
