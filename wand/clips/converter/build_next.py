"""Hit clips of the newer spells -> ../mods/stream/addon/hlspell@*.zcd. Lies beside build_victims.py in wand/clips/converter; the clips are read from ../source. Same steps and settings as build_victims.py (hlspell@victims). python -B build_next.py"""
import sys,json,os,numpy as np;sys.dont_write_bytecode=True
from concurrent.futures import ProcessPoolExecutor
import psa,build_levioso as L;from psa import *;from retarget import run;from build_victims import same_way
H=L.H
D={'hlspell@depulso':[('depulso_start','Hu_Rct_KnckBck_Start_anm'),('depulso_tumble_1','Hu_Rct_Send_Bwd_Tumble_Loop_anm'),('depulso_tumble_2','Hu_Rct_Send_Bwd_Tumble_Loop_02_anm')],
'hlspell@stupefy':[('stupefy_hitch','DW_Rct_Hitch_Bwd_anm')],
'hlspell@confringo':[('confringo_down_back','DW_Rct_KnckDn_Hvy_anm'),('confringo_down_front','DW_Rct_KnckDn_Fwd_Hvy_anm'),('confringo_splat_back','DW_Rct_KnckDn_Hvy_Splat_anm'),('confringo_splat_front','DW_Rct_KnckDn_Fwd_Hvy_Splat_anm')],
'hlspell@expelliarmus':[('expelliarmus_disarmed','DW_Rct_Stumble_Bwd_Disarmed_anm'),('expelliarmus_stumble','DW_Rct_Stumble_Bwd_anm'),('expelliarmus_pickup','DW_Rct_Wand_PickUp_anm')],
'hlspell@glacius':[('glacius_shakeoff','Hu_Rct_Frozen_ShakeOff_anm'),('glacius_shakeoff_2','Hu_Rct_Frozen_ShakeOff_v2_anm')],
'hlspell@descendo':[('descendo_grnd','Hu_Rct_Descendo_Grnd_anm'),('descendo_start','Hu_Rct_Descendo_Grnd_Start_anm'),('descendo_loop','Hu_Rct_Descendo_Grnd_Loop_anm'),('descendo_end','Hu_Rct_Descendo_Grnd_End_anm')],
'hlspell@popup':[('popup_back','DW_Rct_PopUp_Bwd_01_anm'),('popup_front','DW_Rct_PopUp_Fwd_01_anm'),('popup_air','DW_Rct_PopUp_InAir_Bwd_01_anm')],
'hlspell@petrificus':[('petrificus_start','Hu_Rct_Spell_Petrificus_Start_anm'),('petrificus_loop','Hu_Rct_Spell_Petrificus_Loop_anm'),('petrificus_splat','Hu_Rct_Spell_Petrificus_SplatGround_anm'),('petrificus_hold','Hu_Rct_Spell_Petrificus_SplatGround_Hold_anm'),('petrificus_getup','Hu_Rct_Spell_Petrificus_GetUp_anm'),('petrificus_end','Hu_Rct_Spell_Petrificus_End_anm')],
'hlspell@crucio':[('crucio_start','DW_Cmbt_Rct_Mandrake_Start_anm'),('crucio_loop','DW_Cmbt_Rct_Mandrake_Loop_anm'),('crucio_end','DW_Cmbt_Rct_Crucio_End_01_anm')],
'hlspell@imperio':[('imperio_start','DW_Rct_Stumble_Bwd_Dazed_Start_anm'),('imperio_loop','DW_Rct_Stumble_Bwd_Dazed_Loop_anm'),('imperio_end','DW_Rct_Stumble_Bwd_Dazed_End_v2_anm')]}
TURNS={'hlspell@depulso':'run'}|dict.fromkeys(('hlspell@glacius','hlspell@descendo','hlspell@popup','hlspell@petrificus','hlspell@crucio','hlspell@imperio'),'root') # clips whose turns run on past half a turn, see zcd_write.py
def source(name):
    a=psa.read(f'{H}/source/{name}.psa');a['rot'][:,0]=qc(a['rot'][:,0]);slide=a['pos'][:,0]-a['pos'][0,0];a['pos'][:,0]=a['pos'][0,0];R=run(a);same_way(R);return a,R,slide,round(a['n']/a['rate']*30)+1
def one(d):
    clips=[];info={};way={}
    for c,name in D[d]:
        a,R,slide,n=source(name);clips.append(dict(name=c,fps=30,frames=n,root_space='native',tracks=L.tracks(R,n,d in TURNS)));s=L.lerp(slide,n)*R['scale']
        info[c]=dict(source=name,frames=n,length_s=round((n-1)/30,3),source_frames=a['n'],source_length_s=round(a['n']/a['rate'],3))
        way[c]=dict(back=[round(float(x),3) for x in s[:,1]],side=[round(float(x),3) for x in s[:,0]],up=[round(float(x),3) for x in s[:,2]])
    for bits in(12,11,10,9):
        try: b=L.compile_clips(d,clips,11,bits,turns=TURNS.get(d));break
        except SystemExit as e: err=e
    else: raise RuntimeError(f'{d}: {err}')
    open(f'{H}/mods/stream/addon/{d}.zcd','wb').write(b);return d,len(b),bits,info,way
if __name__=='__main__':
    with ProcessPoolExecutor(4) as ex: Q=list(ex.map(one,D))
    for d,b,k,i,w in Q:
        print(d,b,'bytes',k,'bits')
        for c,v in i.items(): print('  ',c,v['frames'],'frames',v['length_s'],'s; travel at the end back/side/up m',[w[c][x][-1] for x in('back','side','up')],'highest up',max(w[c]['up']))
