import pickle,collections,numpy as np,json
M=pickle.load(open('/v/mlo.pkl','rb')); A=pickle.load(open('/v/arch.pkl','rb')); P,L=pickle.load(open('/v/placed.pkl','rb')); D=pickle.load(open('/v/int.pkl','rb')); box=pickle.load(open('/v/res.pkl','rb'))[2]
ak=np.array(sorted(A),np.uint64)
good=lambda p,q:max(map(abs,p[:2]))<13000 and abs(p[2])<900 and max(map(abs,p[:2]))>5 and abs(sum(x*x for x in q[4:8])-1)<.02
inst={}
for k,v in P.items():
    s={}
    for g,fn,p,q in v:
        if good(p,q): s[(round(p[0]),round(p[1]))]=(p,q[4:8],g)
    inst[k]=list(s.values())
print('interiors with a place',sum(bool(v) for v in inst.values()),'instances',sum(map(len,inst.values())),collections.Counter(len(v) for v in inst.values()).most_common(8))
# loot by interior: entities between this MLO and the next one of its file belong to it only if the file has one MLO
byfile=collections.defaultdict(list)
for k,(f,bb,h) in M.items(): byfile[f].append(k)
loot={}
for f,b in D.items():
    n=len(b)//8*8; a=np.frombuffer(b[:n],np.uint64); u=np.frombuffer(b[:n],np.float32)
    j=np.searchsorted(ak,a); j[j==len(ak)]=0; e=[]
    for i in np.nonzero(ak[j]==a)[0]:
        i=int(i)
        if i*2+15>len(u): continue
        p=u[i*2+6:i*2+9]; s=u[i*2+13:i*2+15]; q=u[i*2-4:i*2]
        if np.all(np.isfinite(p)) and np.all(abs(p)<300) and .05<s[0]<20 and .05<s[1]<20 and A[int(a[i])][2]: e.append((i*8,int(a[i]),tuple(map(float,p))))
    ks=byfile.get(f,[])
    for k in ks:
        bb=M[k][1]
        # a file of several: by the interior's own box
        loot[k]=[(h,p) for o,h,p in e if len(ks)==1 or all(bb[t]-1<=p[t]<=bb[t+3]+1 for t in range(3))]
c=collections.Counter(); 
for k,v in loot.items():
    if inst.get(k):
        for x in {A[h][0][6:] for h,_ in v}: c[(x,k in box)]+=1
print('interiors holding each kind, (kind, on the pause map):',sorted(c.items()))
it=collections.defaultdict(collections.Counter)
for k,v in loot.items():
    for h,_ in v: it[A[h][0][6:]][(A[h][2][0],tuple(A[h][4]))]+=1
for a in ('drugs','commodities','robbery','containers','pickups'): print(a,it[a].most_common(12))
real=[(h,p) for h,p,g in L if A[h][2] and max(map(abs,p[:2]))>5 and max(map(abs,p[:2]))<13000 and abs(p[2])<900]
u={(h,round(p[0]),round(p[1]),round(p[2])):p for h,p in real}
print('loose with item',len(u),collections.Counter(A[k[0]][0][6:] for k in u))
pickle.dump((inst,loot,u),open('/v/houses.pkl','wb'))
