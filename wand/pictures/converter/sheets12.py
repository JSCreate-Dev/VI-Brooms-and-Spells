"""Hogwarts' animated sequences -> sheets for VISE canvases (one picture in video memory per sheet, no file lookup when drawn).
Full source frames, more of them than v0.11, turned copies because the overlay cannot turn. python -B converter/sheets12.py  -> work/sheets/*.npz + previews"""
import numpy as np,pathlib,sys;from PIL import Image
W=pathlib.Path(__file__).resolve().parents[1];R=W.parent;sys.path.insert(0,str(W/'converter'))
import books10 as B
A=B.A;T=B.T;O=W/'work/sheets';O.mkdir(parents=True,exist_ok=True);LV=64
def tex(n): return next(p for s in('avada','levioso','accio','incendio') for p in (R/f'{s}-trial/textures').rglob(n+'.png'))
def rs(a,px): return np.clip(np.asarray(Image.fromarray(a.astype('f4')).resize((px,px),Image.LANCZOS),float),0,1)
def turn(a,t):
    if t=='m': return a[:,::-1]
    return a if not t else np.clip(np.asarray(Image.fromarray(a.astype('f4')).rotate(t,Image.BICUBIC),float),0,1)
def square(i): n=max(i.shape);p=np.zeros((n,n));y,x=(n-i.shape[0])//2,(n-i.shape[1])//2;p[y:y+i.shape[0],x:x+i.shape[1]]=i;return p
def pick(k,n): return [round(i*(k[1]-k[0])/(n-1))+k[0] for i in range(n)]
def ramp(lo,hi): # brightness -> colour of the Hogwarts material; alpha says how bright
    i=np.linspace(0,1,LV)[:,None];c=B.tone((lo+(hi-lo)*i**2)*i*B.EXP);a=c.max(1);c=c/np.maximum(a,1e-4)[:,None];c[0]=c[1] if a[1]>1e-3 else (1,.4,.1);return c,np.where(a<.01,0,a**1.55)
def sheet(name,cells,px,n,lut):
    """cells: list of 0..1 pictures; index 0 = nothing"""
    S=np.zeros((1024,1024),'uint8') if n*px<=1024 else None
    for k,c in enumerate(cells):
        y,x=divmod(k,n);q=np.round(np.clip(c,0,1)*(LV-1)).astype('uint8');q[0]=q[-1]=0;q[:,0]=q[:,-1]=0;S[y*px:y*px+px,x*px:x*px+px]=q
    rgb,al=lut;L=np.concatenate([rgb,al[:,None]],1);np.savez_compressed(O/f'{name}.npz',s=S,lut=(L*255).round().astype('uint8'),px=px,n=n,count=len(cells))
    im=(L*255).round().astype('uint8')[S];b=Image.new('RGBA',(1024,1024),(58,66,74,255));b.alpha_composite(Image.fromarray(im,'RGBA'));b.convert('RGB').save(O/f'{name}.png');return S
WHITE=(np.ones((LV,3)),np.linspace(0,1,LV))
def flip(name,f,g,ks,lo,hi,gain,px,n,turns,per):
    a=B.lum(T/f'{f}.png',g);C=[]
    for t in turns:
        for k in ks: i=square(B.cell(a,g,k));i=np.clip(i*B.edge(i.shape[0])*gain,0,1);C.append(rs(turn(i,t),px))
    out=[]
    for q in range(0,len(C),n*n): out.append(sheet(f'{name}{q//(n*n)+1}',C[q:q+n*n],px,n,ramp(lo,hi)))
    return out
if __name__=='__main__':
    flip('jet','VFX_T_Fireball_Stream_D',(6,6),pick((0,26),12),A(3,.42,0),A(30,3,.3),1.2,170,6,(0,45,90,135,180,225,270,315),12)
    flip('ball','VFX_T_FireballB_01_D',(5,5),pick((0,17),12),A(3,.42,0),A(100,10.015,1),1.0,204,5,(0,180),12)
    flip('dir','VFX_T_Fireball_Dir_01_D',(5,5),pick((0,20),18),A(3,.488,.078),A(20,2.659,.729),1.15,170,6,(0,180),18)
    flip('lick','VFX_T_Fire_Torch_Med_Lick01_D',(5,5),pick((1,23),18),A(3,.499,.09),A(30,3.544,.6),1.2,170,6,(0,'m'),18)
    flip('burn','VFX_T_Fire_Torch_FlipbookA_E',(8,8),pick((0,63),36),A(15,2.91,1.05),A(75,13.77,4.35),1.0,170,6,(0,),36)
    # the wild flames keep their own colours: 63 of them, chosen from the picture itself
    a=np.asarray(Image.open(T/'VFX_T_Flames_8x4_03_D.png').convert('RGB'),float)/255;hi=A(3,1.582,.143);S=np.zeros((1024,1024,4),'uint8')
    for j,k in enumerate(range(0,32)):
        c=B.cell(a,(8,4),k)**2.2;c=B.tone(c*np.maximum(hi,.3)*1.1);m=c.max(2)*B.edge(c.shape[0]);rgb=c/np.maximum(c.max(2),1e-4)[...,None];y,x=divmod(j,6)
        S[y*170:y*170+170,x*170:x*170+170]=np.asarray(Image.fromarray((np.dstack([rgb,m**1.35])*255).round().astype('uint8')).resize((170,170),Image.LANCZOS))
    v=S.reshape(-1,4).astype(float);al=v[:,3]/255;pm=(v[:,:3]/255)*al[:,None];o=np.argsort(al,kind='stable');on=o[al[o]>.012] # order by strength, mean colour per step: smooth and cheap to pack
    st=np.where(al>.012,np.clip(np.round(al*(LV-1)),1,LV-1),0).astype('uint8');lut=np.zeros((LV,4))
    for q in range(1,LV):
        w=st==q
        if w.any(): lut[q,:3]=pm[w].sum(0)/max(al[w].sum(),1e-6);lut[q,3]=q/(LV-1)
    lut[0,:3]=lut[1,:3]
    np.savez_compressed(O/'wild1.npz',s=st.reshape(1024,1024),lut=(np.clip(lut,0,1)*255).round().astype('uint8'),px=170,n=6,count=32)
    b=Image.new('RGBA',(1024,1024),(58,66,74,255));b.alpha_composite(Image.fromarray((np.clip(lut,0,1)*255).round().astype('uint8')[st.reshape(1024,1024)],'RGBA'));b.convert('RGB').save(O/'wild1.png')
    # smoke with light on it: how thick it is, and how much of it faces down towards the fire (Hogwarts' own normals)
    d=np.asarray(Image.open(T/'VFX_T_Smoke_8x8_D.png').convert('RGBA').resize((2048,2048),Image.BOX),float)/255;nn=np.asarray(Image.open(T/'VFX_T_Smoke_8x8_01_N.png').convert('RGB'),float)/127.5-1;print('smoke',[(round(d[...,i].min(),2),round(d[...,i].mean(),3),round(d[...,i].max(),2)) for i in range(4)],'normals',[round(nn[...,i].mean(),3) for i in range(3)])
    al=d[...,3] if d[...,3].min()<.5 else d[...,0];D,L=[],[];yy,xx=np.mgrid[-1:1:256j,-1:1:256j];rim=np.clip((1-np.hypot(xx,yy))/.3,0,1)
    for k in pick((0,63),36):
        a=B.cell(al,(8,8),k)*rim;m=B.cell(nn,(8,8),k);D.append(rs(a,170));L.append(rs(a*np.clip(.15+.85*m[...,1],0,1)**1.3,170)) # +y of the normal picture points down the picture
    sheet('smoke1',D,170,6,WHITE);sheet('glowsmoke1',L,170,6,WHITE)
    # wisps, crackle, ink
    w=np.asarray(Image.open(tex('VFX_T_Whisp_One_512_8x8_D')).convert('RGBA'),float)/255;w=w[...,3]*(w[...,:3].max(2)>0);cs=[B.cell(w,(8,8),k) for k in range(64)];live=[k for k in range(64) if cs[k].max()>.15];ks=[live[round(i*(len(live)-1)/15)] for i in range(16)];top=max(cs[k].max() for k in ks);C=[]
    yy,xx=np.mgrid[-1:1:128j,-1:1:128j];r=np.clip((1-np.hypot(xx,yy))/.25,0,1)
    for t in range(4):
        for k in ks: C.append(turn(rs(cs[k]/top,128),t*90+20)*r)
    sheet('whisp1',C,128,8,WHITE);C=[];yy,xx=np.mgrid[-1:1:256j,-1:1:256j];r=np.clip((1-np.hypot(xx,yy))/.25,0,1)
    for f in('VFX_T_Wisps_D','VFX_T_Ink_Wisp_01_D','VFX_T_Inky_Smoke_D','VFX_T_SoftWisp_03_D'):
        a=np.asarray(Image.open(tex(f)).convert('RGB'),float).max(2)/255;a=np.clip(a/np.quantile(a,.998),0,1)
        for t in range(4): C.append(turn(rs(a,256),t*90)*r)
    sheet('still1',C,256,4,WHITE)
    # the four single pictures of v0.11, as they are: light, flare, soft smoke, trail
    F=W/'scripts/wand_fx';C=[]
    for f in('glow','flare','smoke','wisp'): i=Image.open(F/f'{f}.png').convert('RGBA');q=np.zeros((256,256));a=np.asarray(i,float)[...,3]/255;assert np.asarray(i)[...,:3][a>.02].min()>200,f;q[:a.shape[0],:a.shape[1]]=a;C.append(q)
    S=np.zeros((512,512),'uint8')
    for k,c in enumerate(C): y,x=divmod(k,2);S[y*256:y*256+256,x*256:x*256+256]=np.round(c*(LV-1))
    np.savez_compressed(O/'one1.npz',s=S,lut=(np.concatenate([WHITE[0],WHITE[1][:,None]],1)*255).round().astype('uint8'),px=256,n=2,count=4)
