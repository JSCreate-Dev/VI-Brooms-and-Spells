"""work/sheets/*.npz -> scripts/lib/wand_sheet_<name>.luau: prediction from the neighbours + Huffman + base64, unpacked by wand_sheets.luau. Without loss. python -B converter/packsheets.py"""
import numpy as np,heapq,base64,pathlib,re
W=pathlib.Path(__file__).resolve().parents[1];O=W/'scripts/lib';O.mkdir(parents=True,exist_ok=True);MAXL=12;RUN=32
WHAT={ # sheet: [name, first cell, pictures in the sequence, turns, first turn]
 'jet1':[('jet',0,12,3,0)],'jet2':[('jet',0,12,3,3)],'jet3':[('jet',0,12,2,6)],'ball1':[('ball',0,12,2,0)],'dir1':[('dir',0,18,2,0)],'lick1':[('lick',0,18,2,0)],'burn1':[('burn',0,36,1,0)],'wild1':[('wild',0,32,1,0)],
 'smoke1':[('haze',0,36,1,0)],'glowsmoke1':[('lit',0,36,1,0)],'whisp1':[('whisp',0,16,4,0)],'still1':[('arc',0,1,4,0),('ink',4,1,4,0),('curl',8,1,4,0),('soft',12,1,4,0)],'one1':[('glow',0,1,0,0),('flare',1,1,0,0),('smoke',2,1,0,0),('wisp',3,1,0,0)]}
def symbols(s):
    h,w=s.shape;s=s.astype(int);l=np.zeros_like(s);l[:,1:]=s[:,:-1];u=np.zeros_like(s);u[1:]=s[:-1];ul=np.zeros_like(s);ul[1:,1:]=s[:-1,:-1];mx,mn=np.maximum(l,u),np.minimum(l,u);pr=np.where(ul>=mx,mn,np.where(ul<=mn,mx,l+u-ul));r=(s-pr)%64;out=[]
    for y in range(h):
        x=0;row=s[y];rr=r[y]
        while x<w:
            if x+RUN<=w and not row[x:x+RUN].any(): out.append(64);x+=RUN
            else: out.append(int(rr[x]));x+=1
    return out
def lengths(c):
    c=np.array(c)
    while True:
        h=[(int(n),i,(i,)) for i,n in enumerate(c) if n];heapq.heapify(h);L=[0]*len(c)
        while len(h)>1:
            a=heapq.heappop(h);b=heapq.heappop(h)
            for i in a[2]+b[2]: L[i]+=1
            heapq.heappush(h,(a[0]+b[0],min(a[1],b[1]),a[2]+b[2]))
        if max(L)<=MAXL: return L
        c=np.where(c>0,(c+1)//2+1,0)
def pack(name):
    z=np.load(W/f'work/sheets/{name}.npz');s=z['s'];q=symbols(s);L=lengths(np.bincount(q,minlength=65));code={};k=0
    for ln in range(1,MAXL+1):
        for i in range(65):
            if L[i]==ln: code[i]=format(k,f'0{ln}b');k+=1
        k<<=1
    bits=''.join(code[i] for i in q);bits+='0'*(-len(bits)%6);v=np.frombuffer(bits.encode(),'uint8').reshape(-1,6)-48;v=v@np.array([32,16,8,4,2,1]);d=(v+48).astype('uint8').tobytes().decode() # 6 bits a letter: '0' to 'o'
    d=d.replace('\\','p') # the only letter of these that means something in a string
    more=[m.split(',') for m in z['more']] if 'more' in z.files else [];extra='    more = { '+', '.join(f'{{ "{m[0]}", {", ".join(m[1:])} }}' for m in more)+' }, -- small pictures in the free corner: name, place, size\n' if more else ''
    t=f'--!strict\n-- Hogwarts Legacy pictures for the wand, packed by converter/packsheets.py; unpacked by wand_sheets.luau. Not for hand editing.\nreturn {{\n    size = {s.shape[0]}, cell = {int(z["px"])}, grid = {int(z["n"])}, run = {RUN},\n    lut = "{z["lut"].tobytes().hex()}",\n    len = "{"".join("%x"%i for i in L)}",\n    names = {{ '+', '.join(f'{{ "{a}", {b}, {c}, {e}, {f} }}' for a,b,c,e,f in WHAT[name])+f' }},\n{extra}    d = "{d}",\n}}\n'
    (O/f'wand_sheet_{name}.luau').write_text(t,newline='\n');return len(t),len(q)
if __name__=='__main__':
    tot=0
    for n in WHAT: a,b=pack(n);tot+=a;print(n,a,'bytes',b,'symbols',"TOO BIG" if a>262144 else '')
    print('all',tot)
