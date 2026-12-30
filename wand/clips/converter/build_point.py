"""Hogwarts Legacy right-arm clips (.psa) -> parent-relative turns for the wand script (work/pose.luau, and work/pose_next.luau for the newer spells). python -B build_point.py
The arm keeps the direction it has in Hogwarts, put on an upright GTA chest."""
import sys,os,glob,json,numpy as np;sys.dont_write_bytecode=True
import psa;from psa import *;from retarget import run,Z180
from build_levioso import lerp
H=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));nz=lambda v:v/np.linalg.norm(v,axis=-1,keepdims=True)
BONES=[f'SKEL_R_{x}' for x in('Clavicle','UpperArm','Forearm','Hand')]+[f'SKEL_R_Finger{a}{b}' for a in range(5) for b in range(4)]
GRIP=np.array([0.0655,0.0044,-0.0319]);AXIS=np.array([0.9583,0.1007,-0.2674]);TIP=GRIP+AXIS*.294;CLAV=28.0
#      name        source clip                              from   to     frames/s  release
CLIPS=[('wand_draw','Hu_BM_Wand_Equip_anm',0,.4,30),('wand_hold','Hu_BM_Wand_Ready_RArmReplace_anm',0,0,0),('wand_put','Hu_BM_Wand_Unequip_anm',0,1.0,30),
 ('wand_point','Hu_Cmbt_Atk_Cast_Fwd_Hvy_08_anm',1.18,1.18,0),
 ('cast_1','Hu_BM_RF_Cast_Casual_Fwd_04_anm',0,.90,30),('cast_2','Hu_Cmbt_Atk_Cast_Fwd_Lht_03_anm',0,.80,30),('cast_3','Hu_BM_RF_Cast_Casual_Fwd_03_anm',0,.80,30),
 ('cast_avada','Hu_Cmbt_Atk_Cast_Fwd_Hvy_04_anm',0,.95,30),('cast_accio','Hu_BM_RF_Cast_Casual_Fwd_Accio_anm',0,1.5,30)] # v0.8: the ones where Hogwarts' chest turns least
NEXT=[('cast_bombarda','Hu_Cmbt_Atk_Charge_Expulso_anm',0,.95,30),('cast_flipendo','Hu_BM_Spell_Flipendo_Fwd_anm',0,1.2,30),('cast_descendo','Hu_BM_RF_Cast_Casual_Fwd_Descendo_anm',0,.95,30),
 ('cast_crucio','Hu_Finisher_Crucio_anm',0,1.6,30),('cast_imperio','Hu_Finisher_Imperio_anm',0,1.4,30)]
def chest(src): # how far Hogwarts turns the chest from upright, in the body's own axes
    a=psa.read(glob.glob(f'{H}/source/**/{src}.psa',recursive=True)[0]);a['rot'][:,0]=qc(a['rot'][:,0]);a['pos'][:,0]=a['pos'][0,0];R=run(a);names,par,lr,lp=R['skel'];n=R['n'];W,_=fk(par,lr,lp);c=R['g']['SKEL_Spine6']
    w,_=fk(par,[R['tracks'].get((x,'rotation'),np.tile(lr[i],(n,1))) for i,x in enumerate(names)],[np.tile(lp[i],(n,1)) for i in range(len(names))]);return qn(qm(w[c],qc(np.tile(qm(Z180,W[c]),(n,1)))))
def arm(src):
    f=glob.glob(f'{H}/source/**/{src}.psa',recursive=True)[0];a=psa.read(f);a['rot'][:,0]=qc(a['rot'][:,0]);a['pos'][:,0]=a['pos'][0,0]
    R=run(a);names,par,lr,lp=R['skel'];g=R['g'];W,P=fk(par,lr,lp);n=R['n'];has=lambda i:(names[i],'rotation') in R['tracks']
    w,p=fk(par,[R['tracks'][(names[i],'rotation')] if has(i) else np.tile(lr[i],(n,1)) for i in range(len(names))],[np.tile(lp[i],(n,1)) for i in range(len(names))])
    cl,up=g['SKEL_R_Clavicle'],g['SKEL_R_UpperArm'];base=qm(Z180,W[par[cl]]);B=np.tile(base,(n,1));upW=w[up]
    c=qn(qm(qc(B),w[cl]));d=qn(qm(qc(np.tile(lr[cl],(n,1))),c));d*=np.where(d[:,3:]<0,-1,1);ang=2*np.degrees(np.arccos(np.clip(d[:,3],-1,1)))
    k=np.minimum(1,CLAV/np.maximum(ang,1e-6))[:,None];ax=d[:,:3]/np.maximum(np.linalg.norm(d[:,:3],axis=1,keepdims=True),1e-9);h=np.radians(ang)[:,None]*k/2
    c2=qn(qm(np.tile(lr[cl],(n,1)),np.hstack([ax*np.sin(h),np.cos(h)])));t={'SKEL_R_Clavicle':c2,'SKEL_R_UpperArm':qn(qm(qc(qm(B,c2)),upW))}
    for b in BONES[2:]: 
        if (b,'rotation') in R['tracks']: t[b]=qn(R['tracks'][(b,'rotation')])
    return t,a['rate'],n,(names,par,lr,lp,g),ang.max()
def world(sk,t,n):
    names,par,lr,lp,g=sk;w,p=fk(par,[t[x] if x in t else np.tile(lr[i] if i else qm(Z180,lr[0]),(n,1)) for i,x in enumerate(names)],[np.tile(lp[i],(n,1)) for i in range(len(names))]);return np.array(w),np.array(p)
def measure(sk,t,n):
    w,p=world(sk,t,n);g=sk[4];S,E,D=(p[g['SKEL_R_'+x]] for x in('UpperArm','Forearm','Hand'));tip=D+qr(w[g['SKEL_R_Hand']],TIP);gr=D+qr(w[g['SKEL_R_Hand']],GRIP)
    el=180-np.degrees(np.arccos(np.clip((nz(E-S)*nz(D-E)).sum(1),-1,1)));off=np.degrees(np.arccos(np.clip((nz(tip-gr)*nz(D-S)).sum(1),-1,1)));return el,np.linalg.norm(D-S,axis=1),off,nz(tip-S)
def main(CLIPS,pose,about):
    out={};info={};names=None
    for c,src,t0,t1,fps in CLIPS:
        t,rate,n,sk,cl=arm(src);bs=[b for b in BONES if b in t];assert names in(None,bs);names=bs
        m=max(1,round((t1-t0)*fps)+1);at=np.linspace(t0*rate,min(t1*rate,n-1),m);i=np.minimum(at.astype(int),max(n-2,0));f=(at-i)[:,None]
        s={}
        for b in bs:
            v=t[b].copy()
            for q in range(1,n): v[q]*=1 if v[q]@v[q-1]>=0 else -1
            s[b]=qn(v[i]*(1-f)+v[np.minimum(i+1,n-1)]*f)
        cs=''
        if c.startswith('cast_'):
            v=chest(src)
            for q in range(n): v[q]*=1 if (v[q]@v[q-1]>=0 if q else v[q][3]>=0) else -1
            v=qn(v[i]*(1-f)+v[np.minimum(i+1,n-1)]*f);cs=''.join('%04x'%(int(round(x*32767))&0xffff) for x in v.ravel())
        Q=np.stack([s[b] for b in bs],1);el,re,off,d=measure(sk,s,m);L=(m-1)/fps if fps else 0
        out[c]=(m,L,''.join('%04x'%(int(round(v*32767))&0xffff) for v in Q.ravel()),cs);info[c]=dict(source=src,start_s=t0,length_s=round(L,3),frames=m,elbow_end=round(float(el[-1])),hand_to_shoulder_m=round(float(re[-1]),3),wand_off_arm=round(float(off[-1])),points=d[-1].round(2).tolist(),collarbone_max=round(float(cl)));print(c,info[c])
    open(H+'/work/'+pose,'w').write('\n'.join(['local BONES = { '+', '.join(f'"{b.lower()}"' for b in names)+' }','local CLIPS = {']+[f'    {k} = {{ n = {n}, len = {l:.4f}, q = "{q}", chest = "{cs}" }},' for k,(n,l,q,cs) in out.items()]+['}'])+'\n');json.dump(info,open(f'{H}/{about}','w'),indent=1);print(len(names),'bones',os.path.getsize(H+'/work/'+pose),'bytes')
if __name__=='__main__': main(CLIPS,'pose.luau','clips.json');main(NEXT,'pose_next.luau','clips_next.json')
