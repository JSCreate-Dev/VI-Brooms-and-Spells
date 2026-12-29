"""The eleven pictures of the four newer spells that sheet22.py puts into the sheet one1, in Hogwarts' colours. Lies beside books10.py in wand/pictures/converter.
  python -B sheets_next.py <folder with the textures> <folder with VFX_T_Flare01_D and VFX_T_Wisps_D> <out folder>
Needs numpy and Pillow."""
import sys,os,numpy as np;sys.dont_write_bytecode=True
from PIL import Image
import books10 as B
if len(sys.argv)!=4: sys.exit(__doc__)
A=B.A;CAP=100;DIRS=sys.argv[1:3];O=sys.argv[3]
def tex(n): return Image.open(next(p for p in (f'{d}/VFX_T_{n}.png' for d in DIRS) if os.path.exists(p))).convert('RGBA')
def light(n,ch=None):
    a=np.asarray(tex(n),float)/255
    if ch=='a': return a[...,3]
    if ch is not None: return a[...,ch]
    return a[...,:3].max(2)
def tint(i,lo,hi,gain=1.):
    lo,hi=A(*lo),A(*hi);k=min(1,CAP/max(hi.max(),lo.max()));lo,hi=lo*k,hi*k;i=np.clip(i*gain,0,1)[...,None];c=B.tone((lo+(hi-lo)*i**2)*i*B.EXP);a=c.max(2);return np.dstack([c/np.maximum(a,1e-4)[...,None],np.where(a<.01,0,a**1.55)])
def soft(i): return i*B.edge(max(i.shape))[:i.shape[0],:i.shape[1]] if i.shape[0]==i.shape[1] else i
def one(n,lo,hi,gain=1.,ch=None): return tint(soft(light(n,ch)),lo,hi,gain)
def frame(n,g,k,lo,hi,gain=1.,ch=None): return tint(soft(B.cell(light(n,ch),g,k)),lo,hi,gain)
P={
'Stupefy/wand_flash':lambda:one('Flare_Blue02_D',(.5,.002,.01),(20,1.6,1.1),1.1,'a'),
'Stupefy/hit_web':lambda:one('Magic_Web_White_wisp_D',(.5,.03,.05),(20,2,.8),1.3),
'Stupefy/hit_wisps_1':lambda:one('Stupify_Wisp_010_D',(.3,.034,.042),(4,.4,.16),1.1),
'Stupefy/shock_ring':lambda:one('WarpedRing_D',(1,.05,.04),(30,3,2.5),1.),
'Depulso/hit_wisp_1':lambda:frame('WispyMagic_D',(8,8),4,(.38,.28,1),(2.54,4.72,8),1.2),
'Depulso/hit_wisp_3':lambda:frame('WispyMagic_D',(8,8),36,(.38,.28,1),(2.54,4.72,8),1.2),
'Depulso/muzzle_caustic':lambda:one('Noise05_D',(.13,.69,2),(3.9,8,20),.9)*np.dstack([np.ones((1024,1024,3)),np.asarray(Image.fromarray(light('Circle_Sphere_D').astype('f4')).resize((1024,1024)))]),
'Depulso/ribbon_web':lambda:one('NoiseCaustics02_D',(.06,.1,.25),(2.83,3.52,4.06)),
'Depulso/flash_core':lambda:one('Flare01_D',(1.6,2.7,5),(16,27.3,50)),
'Expelliarmus/hit_burst':lambda:one('Wisps_D',(5,2.3,1),(50,38.6,11.3),1.1),
'Expelliarmus/ring_wisp':lambda:one('smoke2_D',(5,2.3,1),(50,49.5,23.8),.9),}
for n,make in P.items():
    q=Image.fromarray((np.clip(make(),0,1)*255).round().astype('uint8'),'RGBA');q.thumbnail((512,512),Image.LANCZOS);f=f'{O}/{n}.png';os.makedirs(os.path.dirname(f),exist_ok=True);q.save(f)
print(len(P),'pictures')
