"""Reads and writes the surface direction (tangent) GTA VI keeps in the top 12 bits of a packed normal."""
import struct,numpy as np
import zdrmesh as Z,zdr,rsc8
def frame(N):
    s=np.where(N[:,2]>=0,1.,-1.);a=-1/(s+N[:,2]);c=N[:,0]*N[:,1]*a;E=np.stack([1+s*N[:,0]**2*a,s*c,-s*N[:,0]],1);return E,np.cross(N,E)
def normals(w):
    x=(w&1023)/1023*2-1;y=((w>>10)&1023)/1023*2-1;z=1-abs(x)-abs(y);k=z<0
    N=np.stack([np.where(k,(1-abs(y))*np.where(x>=0,1,-1),x),np.where(k,(1-abs(x))*np.where(y>=0,1,-1),y),z],1);return N/np.linalg.norm(N,axis=1)[:,None]
def from_uv(P,U,F,N):
    e1,e2=P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]];d1,d2=U[F[:,1]]-U[F[:,0]],U[F[:,2]]-U[F[:,0]];q=np.sign(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0])[:,None]
    T,B=(e1*d2[:,1:]-e2*d1[:,1:])*q,(e2*d1[:,:1]-e1*d2[:,:1])*q;TV,BV=np.zeros_like(P),np.zeros_like(P)
    for i in range(3): np.add.at(TV,F[:,i],T);np.add.at(BV,F[:,i],B)
    TV-=(TV*N).sum(1)[:,None]*N;l=np.linalg.norm(TV,axis=1);TV/=np.where(l>0,l,1)[:,None];return TV,(np.cross(N,TV)*BV).sum(1)>=0,l>1e-12
def each(z):
    """yields (mesh, file offset of its normals, words) for every real geometry of an RSC8 .zdr"""
    n=struct.unpack_from('<I',z,8)[0]&rsc8.SYSTEM_SIZE_MASK;g,r=Z.geoms(bytes(z[16:]),n)
    gs=[q for l in zdr.Drawable(r).lods for m in l or [] for q in m.geometries]
    for x,q in zip(g,gs):
        if len(x['F'])<10: continue
        o=16+n+q.vb.data+{s:o for s,o,_,_ in q.slots}[4];yield x,o,np.frombuffer(bytes(z[o:o+4*len(x['P'])]),'<u4')
def decode(w):
    N=normals(w);E1,E2=frame(N);t=(w>>20&1023)/1024*2*np.pi;return N,np.cos(t)[:,None]*E1-np.sin(t)[:,None]*E2,(w>>30&1)>0,(w>>31&1)>0
def write(z):
    seen=set()
    for x,o,w in each(z):
        if o in seen: continue
        seen.add(o);N=normals(w);T,h,ok=from_uv(x['P'],x['U'],x['F'],N);E1,E2=frame(N);t=-np.arctan2((T*E2).sum(1),(T*E1).sum(1))
        b=(np.round(t/(2*np.pi)*1024).astype(int)%1024).astype('<u4')|(h.astype('<u4')<<10)|0x800;new=(w&0xFFFFF)|(b<<20);z[o:o+4*len(w)]=new.astype('<u4').tobytes()
        _,T2,h2,p=decode(new);print('surface directions: %d points, %d without one, read back within %.2f degrees, left/right %s'%(len(w),(~ok).sum(),np.degrees(np.arccos(np.clip((T*T2).sum(1)[ok],-1,1))).max(),(h2==h).all()))
