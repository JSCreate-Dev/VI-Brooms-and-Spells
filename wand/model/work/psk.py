import struct,numpy as np
def load(p):
    b=open(p,'rb').read();o=0;r={}
    while o+32<=len(b):
        n=b[o:o+20].split(b'\0')[0].decode();_,s,c=struct.unpack_from('<iii',b,o+20);r[n]=(s,c,b[o+32:o+32+s*c]);o+=32+s*c
    return r
def arr(ch,dt):
    s,c,d=ch;dt=np.dtype(dt);assert dt.itemsize==s,(dt.itemsize,s);return np.frombuffer(d,dt,c)
