"""Builds any one-picture Hogwarts wand as its own loose GTA VI prop. Usage: python build_model.py elder
Reads the game's texture packs, the broom's donor files and the Hogwarts exports; writes only inside wand-models/built. Installs nothing."""
import sys,struct,subprocess,pathlib,re,json,hashlib,shutil,numpy as np
sys.dont_write_bytecode=True
from PIL import Image
M=pathlib.Path(__file__).resolve().parent;H0=M.parent;W=H0/'work';sys.path[:0]=[str(W),str(M)]
from psk import load; import zdrmesh as Z
from dgtex import mm3_64
GAME=pathlib.Path(__import__('os').environ['GTA6_DIR']);MT=pathlib.Path(__import__('os').environ['WAND_DONOR'])
PROP,TEX=Z.V/'stream-prop/stream_prop.py',Z.V/'stream-texture/stream_texture.py'
# name: (GTA prop name, mesh, colour picture, borrowed picture key, its pack, the prop it belongs to). One borrowed picture per wand, never a broom's or another wand's.
WANDS={'elder':('hl_wand_elder','SK_ElderWand','T_ElderWand_D',0x775AF8E7334FCB6C,'data/ttdb/props/ttdb_props_0_3.ttpf','prop_am_dictationmachine_01a')}
NAME,MESH,PIC,MIC_KEY,MIC_POOL,LENDER=WANDS[sys.argv[1]];H=M/'built'/NAME;H.mkdir(parents=True,exist_ok=True)
TAKEN={0xE4311782DAE8CAB1,0x490C3E6AE21ECA19,0x4F0E7BD68C5AD561,0xFB9893DAE764618E,0xDBB91FFD6F3DEDA1};assert MIC_KEY not in TAKEN and len({w[3] for w in WANDS.values()})==len(WANDS)
def run(*a):
    r=subprocess.run([sys.executable,'-I','-B',*map(str,a)],capture_output=True,text=True);assert r.returncode==0,r.stdout+r.stderr;return r.stdout.strip()
# 1. mesh: psk centimetres -> metres; tip turned from +Z to +X (the way the fingers point); origin stays at Hogwarts' own grip point
r=load(next((M/'all'/MESH).glob('*.psk')));P=np.frombuffer(r['PNTS0000'][2],'<f4').reshape(-1,3)/100.
wd=np.frombuffer(r['VTXW0000'][2],[('p','<i4'),('u','<f4'),('v','<f4'),('m','<i4')]);fc=np.frombuffer(r['FACE0000'][2],[('w','<u2',3),('m','u1'),('a','u1'),('s','<u4')])
N=np.frombuffer(r['VTXNORMS'][2],'<f4').reshape(-1,3);P=P[wd['p']&0xFFFF];U=np.stack([wd['u'],wd['v']],1).astype(float);F=fc['w'].astype(int)
turn=np.array([[0,0,1],[0,1,0],[-1,0,0]]);P=(P@turn.T).astype(float);N=(N@turn.T).astype(float)
def vol(F): a,b,c=(P[F[:,i]] for i in range(3));return (a*np.cross(b,c)).sum()/6
g=lambda F:np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])
print('as exported: volume %.2f cm3'%(vol(F)*1e6),'faces agreeing with normals %.3f'%((g(F)*N[F].mean(1)).sum(1)>0).mean())
if vol(F)<0: F=F[:,::-1]                                                       # outside in, like the broom
if ((g(F)*N[F].mean(1)).sum(1)>0).mean()<.5: N=-N
agree=((g(F)*N[F].mean(1)).sum(1)>0).mean();print('fixed: volume %.2f cm3, agree %.3f'%(vol(F)*1e6,agree));assert vol(F)>0 and agree>.97
A,B,D=Z.ratio(P,U,F);print('box',P.min(0).round(4),P.max(0).round(4),'density %.5f'%D,'uv',U.min(0).round(3),U.max(0).round(3))
with open(H/'wand.obj','w') as f:
    f.write('usemtl wand\n');f.writelines('v %.6f %.6f %.6f\n'%tuple(p) for p in P);f.writelines('vt %.6f %.6f\n'%(u,1-v) for u,v in U);f.writelines('vn %.5f %.5f %.5f\n'%tuple(n) for n in N)
    f.writelines('f '+' '.join(f'{i+1}/{i+1}/{i+1}' for i in t)+'\n' for t in F)
# 2. drawable + its own archetype file (the broom's am_electronics.ztyp is not touched)
out=H/'mods/stream';shutil.rmtree(out,ignore_errors=True)
print(run(PROP,'--obj',H/'wand.obj','--name',NAME,'--shader','0','--donor-dr',MT/'Prop_Am_Camera_Action_01a.#dr','--donor-typ',MT/'am_electronics.#typ','--out',out))
zdrp,ztyp=out/'addon'/f'{NAME}.zdr',out/'addon'/f'{NAME}.ztyp';z=bytearray(zdrp.read_bytes());t=bytearray(ztyp.read_bytes())
key=struct.pack('<Q',mm3_64(NAME));hits=[i-8 for i in range(len(t)) if t[i:i+8]==key and t[i+24:i+32]==key];assert len(hits)==1,hits
o=hits[0]+0x40;old=struct.unpack_from('<10f',t,o);t[o:o+0x28]=z[0x40:0x4C]+z[0x50:0x5C]+z[0x30:0x40];print('size record',[round(v,3) for v in old],'->',[round(v,3) for v in struct.unpack_from('<10f',t,o)]);assert abs(old[9]-.064)<.001
ztyp.write_bytes(t)
# 3. texture density: stored per geometry as surface area / texture area (checked against the stock camera); the tool leaves the donor's
for a,was in ((0x35f0,.015943),(0x3620,.016092),(0x3650,.016097),(0x3680,.016039)):
    assert abs(struct.unpack_from('<f',z,a)[0]-was)<1e-5,'density is not where the broom had it';struct.pack_into('<f',z,a,D)
# 4. slots: colour -> the lender prop's picture (replaced below); shine and relief -> the same prop's (also replaced)
mic=next(p for p in (M/'slots/dr').rglob('hash_%016x*'%mm3_64(LENDER)) if p.is_file()).read_bytes();mk=mic.find(struct.pack('<Q',MIC_KEY));mich=struct.unpack_from('<I',mic,mk-16)[0]
import zdr_slots
for s in zdr_slots.read_slots(bytes(z)): pass
def point(oldkey,newkey,newhash):
    k=z.find(struct.pack('<Q',oldkey));assert k>0 and z.find(struct.pack('<Q',oldkey),k+1)<0;struct.pack_into('<Q',z,k,newkey);struct.pack_into('<I',z,k-16,newhash)
point(0xE4311782DAE8CAB1,MIC_KEY,mich);h32=lambda k:struct.unpack_from('<I',mic,mic.find(struct.pack('<Q',k))-16)[0]
SPEC,BUMP=(0x05C4BF653E0D3100,'data/ttdb/props/ttdb_props_0_3.ttpf'),(0xE1180058E2FE02CE,'data/ttdb/props/ttdb_props_2_3.ttpf') # the same prop's own shine and relief pictures
point(0xFB9893DAE764618E,SPEC[0],h32(SPEC[0]));point(0x4F0E7BD68C5AD561,BUMP[0],h32(BUMP[0]))
# surface direction (top 12 bits of the packed normal): bit 11 = present, bit 10 = handedness, low 10 = turn from a fixed frame. Read from the stock camera, 1.00 agreement.
import tangents;tangents.write(z)
zdrp.write_bytes(z);print(run(TEX,'slots',zdrp))
# 5. pictures: upright, as Hogwarts has them (GTA reads from the top row, checked on the stock camera); both games' green points down the rows
tx=H/'mods/textures';tx.mkdir(parents=True,exist_ok=True)
for lab,pic,key_,pool in (('diffuse',PIC,MIC_KEY,MIC_POOL),('normal',PIC[:-1]+'N',*BUMP),('specular',PIC[:-1]+'SRO',*SPEC)):
    im=Image.open(M/'textures'/(pic+'.png')).convert('RGB')
    if lab=='normal': # shrink as directions, not as colours
        a=np.asarray(im,float)/127.5-1;k=a.shape[0]//512;a=a.reshape(512,k,512,k,3).mean((1,3));a/=np.linalg.norm(a,axis=2)[...,None];im=Image.fromarray(((a+1)*127.5).round().clip(0,255).astype('uint8'))
    im.save(H/f'wand_{lab}.png');print(run(TEX,'replace','--pool',GAME/pool,'--key',f'0x{key_:016X}','--png',H/f'wand_{lab}.png','--out',tx/f'{NAME}_{lab}.dgtex'))
for p in sorted((H/'mods').rglob('*.*')): print(p.relative_to(H),p.stat().st_size,hashlib.sha256(p.read_bytes()).hexdigest()[:16])
