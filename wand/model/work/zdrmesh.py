"""Decodes the meshes of a loose GTA VI drawable (positions, texture coordinates, normals, triangles) for checking."""
import sys,struct,pathlib,numpy as np
sys.dont_write_bytecode=True
V=pathlib.Path(__import__('os').environ['VISE_SCRIPTS']);sys.path[:0]=[str(V/'stream-prop'),str(V/'stream-texture')]
import zdr
def geoms(data,sys_size):
    r=zdr.Resource(data,sys_size);d=zdr.Drawable(r);out=[]
    for li,l in enumerate(d.lods):
        for m in l or []:
            for gi,g in enumerate(m.geometries):
                vb=r.gfx[g.vb.data:g.vb.data+g.vb.count*4];lo=np.frombuffer(vb,'<f4',3,96);sc=np.frombuffer(vb,'<f4',3,112);S={s:(o,z,e) for s,o,z,e in g.slots}
                n=(sorted(o for o,_,_ in S.values())+[len(vb)]);o0=S[0][0];nv=(n[n.index(o0)+1]-o0)//8
                q=np.frombuffer(vb,'<u8',nv,o0);z=(q>>8)&0xFFFFFF;y=(q&0xFF)|(((q>>32)&0xFFFF)<<8);x=q>>48
                P=np.stack([x*sc[2]+lo[2],y*sc[1]+lo[1],z*sc[0]+lo[0]],1).astype(float)
                U=None;us=zdr.f32(vb,124) or 4.0
                for s,(o,sz,e) in S.items():
                    if s in(0,4) or s==29: continue
                    if e==38 and sz==4 and U is None: U=np.frombuffer(vb,'<i2',nv*2,o).reshape(-1,2)/32767*us
                    if e==16 and sz==8 and U is None: U=np.frombuffer(vb,'<f4',nv*2,o).reshape(-1,2).astype(float)
                (fl,nc,nt,nr),cl,ib=zdr.clusters(r,g);tb=12+16*nc;T=np.frombuffer(ib,'<u4',nt,tb);R=np.frombuffer(ib,'<u2',nr,tb+4*nt).astype(int);ref=np.array([c[1]&0xFFFF for c in cl])
                b=ref[T>>21];F=np.stack([R[b+(T&127)],R[b+((T>>7)&127)],R[b+((T>>14)&127)]],1)
                out.append(dict(lod=li,g=gi,sh=m.shaders[gi],P=P,U=U,F=F,slots=g.slots))
    return out,r
def ratio(P,U,F):
    a,b,c=(P[F[:,i]] for i in range(3));A=np.linalg.norm(np.cross(b-a,c-a),axis=1).sum()/2
    a,b,c=(U[F[:,i]] for i in range(3));B=np.abs((b-a)[:,0]*(c-a)[:,1]-(b-a)[:,1]*(c-a)[:,0]).sum()/2
    return A,B,(A/B if B else 0)
