"""Hogwarts' animated fire and smoke sequences -> single frames for VISE's overlay, coloured by Hogwarts' own material ramps (dark parts -> 'Min', bright parts -> 'Max', as light), then film tone curve.
VISE cannot turn a picture, so the turned ones are stored. python -B converter/books10.py"""
import numpy as np,pathlib;from PIL import Image
W=pathlib.Path(__file__).resolve().parents[1];R=W.parent;O=W/'scripts/wand_fx';T=R/'incendio-trial/textures'
def aces(x): return np.clip((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0,1)
def tone(c): # light -> screen, bright light goes towards white as in Unreal's film curve
    m=np.array([[.59719,.35458,.04823],[.076,.90834,.01566],[.0284,.13383,.83777]]);n=np.array([[1.60475,-.53108,-.07367],[-.10208,1.10813,-.00605],[-.00327,-.07276,1.07602]])
    v=c@m.T;v=(v*(v+.0245786)-.000090537)/(v*(.983729*v+.432951)+.238081);v=np.clip(v@n.T,0,1);return np.where(v<=.0031308,v*12.92,1.055*v**(1/2.4)-.055)
def lum(p,g): return np.asarray(Image.open(p).convert('RGB'),float).max(2)/255
def cell(a,g,k): h,w=a.shape[0]/g[1],a.shape[1]/g[0];y,x=divmod(k,g[0]);return a[round(y*h):round((y+1)*h),round(x*w):round((x+1)*w)]
def edge(n): y,x=np.mgrid[-1:1:n*1j,-1:1:n*1j];return np.clip((1-np.maximum(abs(x),abs(y)))/.08,0,1)
def save(name,i,gain,lo,hi,px,turn,flip):
    n=max(i.shape);p=np.zeros((n,n));y,x=(n-i.shape[0])//2,(n-i.shape[1])//2;p[y:y+i.shape[0],x:x+i.shape[1]]=i;i=np.clip(p*edge(n)*gain,0,1);im=Image.fromarray(i.astype('f4'))
    if flip: im=im.transpose(Image.FLIP_LEFT_RIGHT)
    if turn: im=im.rotate(turn,Image.BICUBIC)
    i=np.clip(np.asarray(im.resize((px,px),Image.LANCZOS) if n!=px else im,float),0,1)[...,None]
    c=tone((lo+(hi-lo)*i**2)*i*EXP);a=c.max(2);rgb=c/np.maximum(a,1e-4)[...,None] # straight colour, how bright it is goes into alpha: over the scene it then reads as light
    out=np.dstack([rgb,np.where(a<.01,0,a**1.55)]);Image.fromarray((out*255).round().astype('uint8')).save(O/f'{name}.png',optimize=True)
EXP=.42 # exposure: ours, there is no such number for GTA's screen
A=lambda *v:np.array(v,float)
BOOKS={ # name: file, grid, frames used, colours from the material named, size, turns, mirrored
 'ball':('VFX_T_FireballB_01_D',(5,5),[0,2,4,6,8,10,12,14,16,18,20,22],A(3,.42,0),A(100,10.015,1),1.0,192,(0,90,180,270)),         # VFX_MI_FireFlipbook_C
 'jet':('VFX_T_Fireball_Stream_D',(6,6),[0,2,4,6,8,10,12,14,17,20,23,26],A(3,.42,0),A(30,3,.3),1.2,176,(0,45,90,135,180,225,270,315)), # VFX_MI_Incendo_FireFB_Stream
 'dir':('VFX_T_Fireball_Dir_01_D',(5,5),[0,2,4,6,8,10,12,14,16,18],A(3,.488,.078),A(20,2.659,.729),1.15,192,(0,120,240)),             # VFX_MI_DragonFireFB_Dir
 'lick':('VFX_T_Fire_Torch_Med_Lick01_D',(5,5),[2,4,6,8,10,12,14,16,18,20],A(3,.499,.09),A(30,3.544,.6),1.2,192,(0,'m')),             # VFX_MI_Fire_Torch_Med_Lick01
 'burn':('VFX_T_Fire_Torch_FlipbookA_E',(8,8),list(range(0,64,4)),A(15,2.91,1.05),A(75,13.77,4.35),1.0,192,(0,'m')),                  # VFX_MI_TorchFire_Flipbook_CIN
}
def centre(fs): # the same cut-out for a whole sequence, so it does not jump about
    return fs
if __name__=='__main__':
    n=0;sheet=[]
    for name,(f,g,ks,lo,hi,gain,px,turns) in BOOKS.items():
        a=lum(T/f'{f}.png',g)
        for j,k in enumerate(ks):
            for t,turn in enumerate(turns): save(f'{name}_{j+1}_{t}',cell(a,g,k),gain,lo,hi,px,0 if turn=='m' else turn,turn=='m');n+=1
        sheet.append((name,len(ks)))
    a=np.asarray(Image.open(T/'VFX_T_Flames_8x4_03_D.png').convert('RGB'),float)/255;hi=A(3,1.582,.143) # VFX_MI_FireFlip_01 keeps the picture's own colours, times (3, 1.58, 0.14)
    for j,k in enumerate(range(1,25,2)):
        c=cell(a,(8,4),k)**2.2;c=tone(c*np.maximum(hi,.3)*1.1);m=c.max(2)*edge(c.shape[0]);rgb=c/np.maximum(c.max(2),1e-4)[...,None];im=Image.fromarray((np.dstack([rgb,m**1.35])*255).round().astype('uint8')).resize((256,256),Image.LANCZOS)
        for t in(0,1): (im.transpose(Image.FLIP_LEFT_RIGHT) if t else im).save(O/f'wild_{j+1}_{t}.png',optimize=True);n+=1
    sheet.append(('wild',12))
    s=Image.open(T/'VFX_T_SmokeThin_8x8_D.png');s=np.asarray(s,float)/255 # white, shape in alpha: tinted when drawn
    for j,k in enumerate(range(0,64,6)):
        c=cell(s,(8,8),k);im=np.full((128,128,4),255,'uint8');yy,xx=np.mgrid[-1:1:128j,-1:1:128j];im[...,3]=np.asarray(Image.fromarray((np.clip(c[...,3]*1.25,0,1)*255).astype('uint8')).resize((128,128),Image.LANCZOS),float)*np.clip((1-np.hypot(xx,yy))/.35,0,1);v=np.asarray(Image.fromarray((np.clip((c[...,0]-.6)*2.2,0,1)*255).astype('uint8')).resize((128,128)));im[...,:3]=(150+v*.41)[...,None]
        for t in(0,1): q=Image.fromarray(im);(q.rotate(180) if t else q).save(O/f'haze_{j+1}_{t}.png',optimize=True);n+=1
    sheet.append(('haze',11));print(n,'pictures; all',len(list(O.glob('*.png'))),sum(p.stat().st_size for p in O.glob('*.png'))/1e6,'MB')
    b=Image.new('RGB',(150*12,150*len(sheet)),(58,66,74))
    for r,(name,c) in enumerate(sheet):
        for j in range(min(c,12)): q=Image.open(O/f'{name}_{j+1}_0.png').resize((150,150));b.paste(q,(j*150,r*150),q)
    b.save(W/'work/books.png')
