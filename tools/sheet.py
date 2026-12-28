import json,glob,os,struct,pickle,zlib,numpy as np
T=pickle.load(open('/v/top.pkl','rb')); C=170
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def load(a):
    g=glob.glob(f'/v/m/**/hash_{a:016x}.gltf',recursive=True)
    if not g: return None
    j=json.load(open(g[0])); d=os.path.dirname(g[0]); B=[open(os.path.join(d,b['uri']),'rb').read() for b in j['buffers']]
    def acc(i):
        x=j['accessors'][i]; v=j['bufferViews'][x['bufferView']]; o=v.get('byteOffset',0)+x.get('byteOffset',0); n=NC[x['type']]; t=CT[x['componentType']]; sz=n*np.dtype(t).itemsize; st=v.get('byteStride',sz)
        r=np.frombuffer(B[v['buffer']],np.uint8,count=st*(x['count']-1)+sz,offset=o)
        r=np.lib.stride_tricks.as_strided(r,(x['count'],sz),(st,1)).copy(); return r.view(t).reshape(x['count'],n)
    V=[];F=[];n=0
    for m in j['meshes'][:1]:
        for p in m['primitives']:
            v=acc(p['attributes']['POSITION']).astype(float); f=acc(p['indices']).reshape(-1,3).astype(int) if 'indices' in p else np.arange(len(v)).reshape(-1,3)
            V.append(v);F.append(f+n);n+=len(v)
    return np.concatenate(V),np.concatenate(F)
def draw(a):
    im=np.full((C,C),255,np.uint8); r=load(a)
    if r is None: return im
    v,f=r; v=v-(v.max(0)+v.min(0))/2
    ya,pi=.7,.45; z=v[:,1] if v[:,1].ptp()>0 else v[:,2]
    R=np.array([[np.cos(ya),0,-np.sin(ya)],[np.sin(pi)*-np.sin(ya)*-1*-1,np.cos(pi),-np.sin(pi)*np.cos(ya)],[np.cos(pi)*np.sin(ya),np.sin(pi),np.cos(pi)*np.cos(ya)]])
    w=v@R.T; s=(C-14)/max(w[:,0].ptp(),w[:,1].ptp(),1e-6); X=w[:,0]*s+C/2; Y=C/2-w[:,1]*s; Z=w[:,2]*s
    zb=np.full((C,C),-1e9)
    if len(f)>9000: f=f[::len(f)//9000+1] if False else f
    for t in f[:40000]:
        x,y,q=X[t],Y[t],Z[t]; x0,x1,y0,y1=int(max(x.min(),0)),int(min(x.max()+1,C-1)),int(max(y.min(),0)),int(min(y.max()+1,C-1))
        d=(y[1]-y[2])*(x[0]-x[2])+(x[2]-x[1])*(y[0]-y[2])
        if abs(d)<1e-9 or x1<x0 or y1<y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
        l0=((y[1]-y[2])*(gx-x[2])+(x[2]-x[1])*(gy-y[2]))/d; l1=((y[2]-y[0])*(gx-x[2])+(x[0]-x[2])*(gy-y[2]))/d; l2=1-l0-l1
        m=(l0>=-.01)&(l1>=-.01)&(l2>=-.01); zz=l0*q[0]+l1*q[1]+l2*q[2]; b=zb[y0:y1+1,x0:x1+1]; m&=zz>b
        if not m.any(): continue
        e=np.cross(w[t[1]]-w[t[0]],w[t[2]]-w[t[0]]); e/=np.linalg.norm(e)+1e-12
        b[m]=zz[m]; im[y0:y1+1,x0:x1+1][m]=int(40+190*abs(e@np.array([.35,.55,.76])))
    return im
def png(p,a):
    h,w=a.shape; raw=b''.join(b'\0'+a[i].tobytes() for i in range(h)); c=lambda t,d:struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
    open(p,'wb').write(b'\x89PNG\r\n\x1a\n'+c(b'IHDR',struct.pack('>IIBBBBB',w,h,8,0,0,0,0))+c(b'IDAT',zlib.compress(raw))+c(b'IEND',b''))
import sys; from multiprocessing import Pool
if __name__=='__main__':
    al=[(s,a) for s,v in T.items() for a,_ in v]
    with Pool(8) as p: I=p.map(draw,[a for _,a in al],chunksize=1)
    for s in T:
        im=[i for (q,_),i in zip(al,I) if q==s]; W=9; H=-(-len(im)//W); G=np.full((H*C,W*C),255,np.uint8)
        for n,i in enumerate(im): i[0,:]=0;i[:,0]=0; G[n//W*C:n//W*C+C,n%W*C:n%W*C+C]=i
        png(f'/w/png/{s}.png',G); print(s,len(im),[n for _,n in T[s]])
