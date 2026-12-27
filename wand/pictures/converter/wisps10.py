"""Hogwarts' wisps, crackle and ink pictures for Levioso, Accio and Avada Kedavra: white, how bright they are in alpha, coloured when drawn. python -B converter/wisps10.py"""
import numpy as np,pathlib;from PIL import Image
W=pathlib.Path(__file__).resolve().parents[1];R=W.parent;O=W/'scripts/wand_fx'
def tex(n): return next(p for s in('avada','levioso','accio') for p in (R/f'{s}-trial/textures').rglob(n+'.png'))
def put(name,a,px,turn):
    im=Image.fromarray(a.astype('f4')).resize((px,px),Image.LANCZOS);a=np.asarray(im.rotate(turn,Image.BICUBIC) if turn else im,float);y,x=np.mgrid[-1:1:px*1j,-1:1:px*1j];a=np.clip(a,0,1)*np.clip((1-np.hypot(x,y))/.25,0,1)
    o=np.full((px,px,4),255,'uint8');o[...,3]=(a*255).round();Image.fromarray(o).save(O/f'{name}.png',optimize=True)
n=0
w=np.asarray(Image.open(tex('VFX_T_Whisp_One_512_8x8_D')).convert('RGBA'),float)/255;w=w[...,3]*(w[...,:3].max(2)>0);print('whisp',w.shape,round(w.max(),2),round(w.mean(),3));c=w.shape[0]//8
cells=[w[k//8*c:k//8*c+c,k%8*c:k%8*c+c] for k in range(64)];live=[k for k in range(64) if cells[k].max()>.15];ks=[live[round(i*(len(live)-1)/11)] for i in range(12)];top=max(cells[k].max() for k in ks)
for j,k in enumerate(ks):
    for t in range(4): put(f'whisp_{j+1}_{t}',cells[k]/top,128,t*90+20);n+=1
for name,f in(('arc','VFX_T_Wisps_D'),('ink','VFX_T_Ink_Wisp_01_D'),('curl','VFX_T_Inky_Smoke_D'),('soft','VFX_T_SoftWisp_03_D')):
    a=np.asarray(Image.open(tex(f)).convert('RGB'),float).max(2)/255;a/=np.quantile(a,.998)
    for t in range(4): put(f'{name}_1_{t}',a,224,t*90);n+=1
print(n,'pictures, all',len(list(O.glob('*.png'))),round(sum(p.stat().st_size for p in O.glob('*.png'))/1e6,2),'MB')
b=Image.new('RGB',(12*130,3*130),(58,66,74))
for j in range(12): q=Image.open(O/f'whisp_{j+1}_0.png').resize((128,128));b.paste(q,(j*130,0),q)
for r,nm in enumerate(('arc','ink','curl','soft')):
    for t in range(3): q=Image.open(O/f'{nm}_1_{t}.png').resize((128,128));b.paste(q,((r*3+t)*130,130),q)
b.save(W/'work/wisps.png')
