"""Hogwarts' Crucio reaction -> mods/stream/addon/hlspell@struck.zcd"""
import sys,json,numpy as np;sys.dont_write_bytecode=True
import psa,build_levioso as L;from psa import *;from retarget import run
H=L.H;DICT='hlspell@struck';CLIPS=[('struck_start','DW_Cmbt_Rct_Mandrake_Start_02_anm'),('struck_loop','DW_Cmbt_Rct_Mandrake_Loop_02_anm')]
def same_way(R): # a turn and its negative are the same turn; made alike before frames are mixed
    for (b,k),v in R['tracks'].items():
        if k=='rotation':
            v=np.array(v,float)
            for i in range(1,len(v)): v[i]*=1 if v[i]@v[i-1]>=0 else -1
            R['tracks'][(b,k)]=v
def build(bits):
    clips=[];info={};way={}
    for c,name in CLIPS:
        a=psa.read(f'{H}/source/{name}.psa');a['rot'][:,0]=qc(a['rot'][:,0]);T=a['n']/a['rate'];slide=a['pos'][:,0]-a['pos'][0,0];a['pos'][:,0]=a['pos'][0,0]
        nm=a['names'];N=len(nm);w,p=fk(a['par'],[a['rot'][:,i] for i in range(N)],[a['pos'][:,i] for i in range(N)]);p=np.array(p);f=[nm.index(x) for x in('LeftToeBase','RightToeBase','LeftFoot','RightFoot','Head','Hips')];low=p[f,:,2].min(0)
        R=run(a);same_way(R);n=round(T*30)+1;clips.append(dict(name=c,fps=30,frames=n,root_space='native',tracks=L.tracks(R,n)));back=L.lerp(slide,n)[:,1]*R['scale']
        info[c]=dict(source=name,frames=n,length_s=round((n-1)/30,3),source_frames=a['n'],lowest_point_m={t:round(float(low[min(int(t*a['rate']),a['n']-1)]),2) for t in(0,.25,.5,1,2,3,3.9,5)});way[c]=[round(float(x),2) for x in back[::6]]
    return L.compile_clips(DICT,clips,11,bits),info,way
if __name__=='__main__':
    for bits in(12,11,10,9):
        try: blob,info,way=build(bits);break
        except SystemExit as e: print(bits,'bits:',e)
    else: raise SystemExit('does not fit')
    open(f'{H}/mods/stream/addon/{DICT}.zcd','wb').write(blob);json.dump(info,open(H+'/struck-clips.json','w'),indent=1)
    print(DICT,len(blob),'bytes',bits,'bits');[print(k,v) for k,v in info.items()];print({k:v[-1] for k,v in way.items()})
