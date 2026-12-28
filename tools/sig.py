import pickle,numpy as np
D=pickle.load(open('/v/int.pkl','rb')); R,nokey,box=pickle.load(open('/v/res.pkl','rb'))
def mlos(b):
    n=len(b)//8*8; q=np.frombuffer(b[:n],np.uint64); f=np.frombuffer(b[:n],np.float32); w=np.frombuffer(b[:n],np.uint32)
    m=len(q)-16
    ok=(q[:m]!=0)&(q[1:m+1]==0)&(q[2:m+2]==0)&(q[3:m+3]==0)&(q[4:m+4]==0)
    out=[]
    for i in np.nonzero(ok)[0]:
        i=int(i)
        if f[2*i+26]==5.0 and w[2*i+27]==w[2*i+28]!=0: out.append((int(q[i]),[float(x) for x in f[2*i+14:2*i+20]],int(w[2*i+27])))
    return out
good=sum(k[0] in [x[0] for x in mlos(D[f])] for f,k,e in R); print('check',good,len(R))
M={}; multi=0
for f,b in D.items():
    r=mlos(b); multi+=len(r)>1
    for k,bb,h in r: M[k]=(f,bb,h)
print('mlos',len(M),'files with several',multi,'unmapped',sum(k not in box for k in M))
pickle.dump(M,open('/v/mlo.pkl','wb'))
