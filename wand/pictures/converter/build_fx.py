"""Hogwarts' own pictures as see-through sprites for VISE's overlay, and the jagged line of its lightning picture as numbers. python -B build_fx.py"""
import numpy as np,json,pathlib;from PIL import Image
W=pathlib.Path(__file__).resolve().parents[1];S=W.parent;O=W/'scripts/wand_fx';O.mkdir(parents=True,exist_ok=True)
def lum(p): return np.asarray(Image.open(S/p).convert('RGB'),float).max(2)/255
def put(n,a,size):
    a=np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).resize(size,Image.LANCZOS)) # white, see-through where the picture is black: the script tints it
    e=np.minimum(1,np.minimum.reduce([np.arange(size[0])[None,:]*np.ones(size[::-1]),np.arange(size[0])[::-1][None,:]*np.ones(size[::-1]),np.arange(size[1])[:,None]*np.ones(size[::-1]),np.arange(size[1])[::-1][:,None]*np.ones(size[::-1])])/6)
    im=np.full((size[1],size[0],4),255,'uint8');im[...,3]=(a*e).round();Image.fromarray(im).save(O/n);print(n,size,'mean',round(float(im[...,3].mean()),1))
put('flare.png',lum('avada-trial/textures/VFX_T_Flare01_D.png'),(256,256))
put('glow.png',lum('avada-trial/textures/VFX_T_FlareWisp_D.png'),(256,256))
put('wisp.png',lum('accio-trial/textures/VFX_T_Wisp_01_D.png'),(256,64))
f=lum('incendio-trial/textures/VFX_T_FireballB_01_D.png');n=5;c=len(f)//n
for i,k in enumerate((0,4,8,12)): y,x=k//n,k%n;put(f'fire_{i+1}.png',f[y*c:(y+1)*c,x*c:(x+1)*c]*1.3,(128,128))
k=lum('avada-trial/textures/VFX_T_Smoke_8x8_D.png');c=len(k)//8;put('smoke.png',k[2*c:3*c,3*c:4*c]*1.2,(128,128)) # one frame of its smoke
l=lum('avada-trial/textures/VFX_T_LightningTrailSingle_E.png');y=[]
for x in np.linspace(0,l.shape[1]-1,48).astype(int): r=l[:,x];w=(r>=r.max()*.95);y.append(np.arange(len(r))[w].mean())
y=np.array(y);y=1-2*y/(len(l)-1);y-=y.mean();y/=abs(y).max();json.dump(y.round(3).tolist(),open(W/'work/bolt.json','w'));print('bolt',y.round(2).tolist())
