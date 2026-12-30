"""Hogwarts Legacy .psa -> one GTA VI clip dictionary (.zcd). Writes only inside this folder. python build_levioso.py"""
import os,json,shutil,numpy as np,psa
from psa import qc,qn; from retarget import run; from zcd_write import compile_clips,joaat
H=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A=os.path.join(os.path.dirname(H),'levioso-trial','animations')
DICT='hlspell@levioso'
CLIPS=[('levioso_lift','victim-lift','DW_Rct_Levitated_Start_anm'),('levioso_float','victim-float','DW_Rct_Levitated_Loop_01_anm'),('levioso_drop','victim-drop','DW_Rct_Levitated_End_anm'),
       ('levioso_land','victim-drop','DW_Rct_Levitated_Land_anm'),('levioso_cast','cast-unconfirmed','Hu_Cmbt_Atk_Cast_Fwd_Hvy_03_anm')]
TOL_R,TOL_T=6e-4,1e-3     # a part that moves less than this is stored as still (quaternion parts / metres)
def source(folder,name):
    f=os.path.join(A,folder,name+'.psa'); os.makedirs(H+'/source',exist_ok=True); shutil.copy2(f,H+'/source/'); a=psa.read(f)
    a['rot'][:,0]=qc(a['rot'][:,0])                     # root bone's keys are stored un-conjugated: without this the body is upside down
    T=a['n']/a['rate']; fps=(a['n']-1)/T                # psa rate = frames / length; the real frame rate uses frames - 1
    slide=a['pos'][:,0]-a['pos'][0,0]; a['pos'][:,0]=a['pos'][0,0]     # in place: the slide goes to root-motion.json
    return a,T,fps,slide
def lerp(v,n):
    if len(v)==n: return v
    t=np.linspace(0,len(v)-1,n); k=np.minimum(t.astype(int),len(v)-2); f=(t-k)[:,None]; return v[k]*(1-f)+v[k+1]*f
def tracks(R,n,run_on=False): # run_on: a turn keeps its sign from picture to picture, for clips that turn past half a turn
    out=[]
    for (b,k),v in R['tracks'].items():
        v=lerp(np.asarray(v,float),n)
        if k=='rotation':
            if run_on: v=qn(v); v=v*(-1 if v[0,3]<0 else 1); v=v*np.cumprod(np.r_[1,np.where((v[1:]*v[:-1]).sum(1)<0,-1,1)])[:,None]
            else: v=qn(v)*np.where(qn(v)[:,3:]<0,-1,1)
            c=v[0] if np.abs(v-v[0]).max()<TOL_R else None
        else: c=v[0] if np.abs(v-v[0]).max()<TOL_T else None
        if c is None:
            v=v.copy()
            for j in range(3):
                if np.ptp(v[:,j])<(TOL_R if k=='rotation' else TOL_T): v[:,j]=v[:,j].mean()
        out.append(dict(bone=b.lower(),kind='boneRotation' if k=='rotation' else 'boneTranslation',keyframes=[c.tolist()] if c is not None else v.tolist()))
    return out
def build(bits):
    clips=[];info={};motion={}
    for c,folder,name in CLIPS:
        a,T,fps,slide=source(folder,name); R=run(a); n=round(T*30)+1; info[c]=dict(source=name,source_frames=a['n'],length_s=round((n-1)/30,4),source_length_s=round(T,4),frames=n,source_fps=round(fps,2))
        clips.append(dict(name=c,fps=30,frames=n,root_space='native',tracks=tracks(R,n)))
        if np.abs(slide).max()>.005: motion[c]=dict(note='metres per 30 fps frame, forward = the way the ped faces; taken out of the clip',forward=[round(float(-x),4) for x in lerp(slide,n)[:,1]],scale_to_gta_body=round(R['scale'],4))
    return compile_clips(DICT,clips,11,bits),info,motion
if __name__=='__main__':
    for bits in(12,11,10,9):
        try: blob,info,motion=build(bits); break
        except SystemExit as e: print(bits,'bits:',e)
    else: raise SystemExit('does not fit in one dictionary')
    p=H+'/mods/stream/addon'; os.makedirs(p,exist_ok=True); open(f'{p}/{DICT}.zcd','wb').write(blob); json.dump(dict(dict=DICT,bits=bits,bytes=len(blob),clips=info),open(H+'/clips.json','w'),indent=1); json.dump(motion,open(H+'/root-motion.json','w'),indent=1)
    print(DICT,len(blob),'bytes',bits,'bits'); [print(k,v) for k,v in info.items()]; print({k:v['forward'][-1] for k,v in motion.items()})
