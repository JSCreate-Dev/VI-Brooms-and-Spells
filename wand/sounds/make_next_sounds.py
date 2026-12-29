"""The 29 sounds of Depulso, Stupefy, Confringo and Expelliarmus from Hogwarts Legacy's own .wem files.
  python -B make_next_sounds.py <folder with the .wem files> <vgmstream-cli.exe> <out folder>
Volumes, pitches and delays are the ones stored in the game's sound banks; its filters and reverb are left out. Needs numpy."""
import os,struct,subprocess,sys,tempfile,wave,numpy as np
from fractions import Fraction
if len(sys.argv)!=4: sys.exit(__doc__)
SRC,VG,O=map(os.path.abspath,sys.argv[1:]);os.makedirs(O,exist_ok=True)
MIX={ # number, volume in dB, pitch in cents, delay in ms
"stupefy_whoosh": [(816070181, -2.0, 330.0, 0)],
       "stupefy_cast": [(132378569, -3.0, 12.5, 0), (516428893, 3.0, 475.0, 0), (859921039, 1.0, 438.0, 0)],
       "stupefy_travel": [(132378569, -3.0, 12.5, 0), (760267955, -13.0, 400.0, 0)],
       "stupefy_impact": [(768619034, 2.0, 0.0, 0), (18741705, 0.0, 0.0, 0)],
       "stupefy_surface": [(768619034, 2.0, 0.0, 0)],
       "confringo_cast": [(430158250, -3.0, -25.0, 0)],
       "confringo_travel": [(844552893, -12.0, 0.0, 0)],
       "confringo_impact": [(973475377, 4.0, 0.0, 0), (29823116, -3.0, 0.0, 0), (466261528, 8.0, 0.0, 0), (357573326, -11.0, -200.0, 0)],
       "confringo_surface": [(973475377, 4.0, 0.0, 0), (29823116, -3.0, 0.0, 0)],
       "confringo_fizzle": [(15021992, -8.0, 50.0, 0)],
       "depulso_whoosh": [(591204781, -10.0, -150.0, 0), (421766226, 2.0, -220.0, 0)],
       "depulso_cast": [(564712633, 3.0, 0.0, 0)],
       "depulso_impact": [(752355092, 2.0, 0.0, 0)],
       "depulso_surface": [(1041118922, -12.0, 710.0, 0), (968454259, -14.0, 710.0, 0)],
       "depulso_area": [(900983557, -5.0, 100.0, 0), (924872790, -3.0, -380.0, 0)],
       "expelliarmus_whoosh": [(824972279, 2.0, 0.0, 0), (595873189, -3.0, 0.0, 0)],
       "expelliarmus_cast": [(834523886, -6.0, 50.0, 0)],
       "expelliarmus_travel": [(498258066, 4.0, 930.0, 0)],
       "expelliarmus_impact": [(349925104, 4.0, 0.0, 0)],
       "expelliarmus_surface": [(1040088057, -11.0, 0.0, 0), (10335155, -11.0, 150.0, 0)],
       "expelliarmus_fizzle": [(556846388, -8.0, 150.0, 0)]}
VOICE={'stupefy': (363419286, 328707962), 'confringo': (438771299, 49705785), 'depulso': (701421980, 506632400), 'expelliarmus': (200180193, 82631989)} # male, female
def resample(x,up,down):
    m=max(up,down);half=10*m;h=np.sinc(np.arange(-half,half+1)/m)*np.kaiser(2*half+1,5.0);h*=up/h.sum();n=-(-len(x)*up//down);at=np.arange(n)*down+half;first=np.maximum(-(-(at-2*half)//up),0);out=np.zeros((n,x.shape[1]))
    for k in range(2*half//up+2):
        i=first+k;j=at-i*up;ok=(j>=0)&(i<len(x));out[ok]+=h[j[ok]][:,None]*x[i[ok]]
    return out
def read(p):
    b=open(p,'rb').read();at=12
    while at+8<=len(b):
        n=struct.unpack_from('<I',b,at+4)[0]
        if b[at:at+4]==b'fmt ': _,ch,rate,_,_,bits=struct.unpack_from('<HHIIHH',b,at+8)
        if b[at:at+4]==b'data': return np.frombuffer(b[at+8:at+8+n],'<f4' if bits==32 else '<i2').reshape(-1,ch).astype(float),rate
        at+=8+n+n%2
def loud(m):
    o=f'{TMP}/{m}.wav'
    if not os.path.exists(o):
        r=subprocess.run([VG,'-i','-W','4','-o',o,f'{SRC}/{m}.wem'],capture_output=True,text=True)
        if r.returncode: sys.exit(f'vgmstream could not read {m}.wem: '+r.stdout+r.stderr)
    return read(o)
def save(name,a,rate):
    with wave.open(f'{O}/{name}.wav','wb') as w: w.setparams((a.shape[1],2,rate,0,'NONE',''));w.writeframes(np.round(a*32767).astype('<i2').tobytes())
with tempfile.TemporaryDirectory() as TMP:
    for name,layers in MIX.items():
        P=[]
        for m,db,c,d in layers:
            a,rate=loud(m);f=Fraction(48000/(rate*2**(c/1200))).limit_denominator(2000)
            if f!=1: a=resample(a,f.numerator,f.denominator)
            if a.shape[1]==1: a=np.repeat(a,2,1)/2**.5
            P.append(np.vstack([np.zeros((d*48,2)),a*10**(db/20)]))
        out=np.zeros((max(map(len,P)),2))
        for a in P: out[:len(a)]+=a
        save(name,out*(10**(-1/20)/np.abs(out).max()),48000)
    for s,v in VOICE.items():
        for k,m in zip(('male','female'),v): save(f'{s}_voice_{k}',*loud(m))
print(len(MIX)+2*len(VOICE),'sounds')
