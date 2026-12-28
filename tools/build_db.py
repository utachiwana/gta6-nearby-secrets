import pickle,re,glob,collections,numpy as np,json,hashlib
A=pickle.load(open('/v/arch.pkl','rb')); inst,loot,loose=pickle.load(open('/v/houses.pkl','rb')); T=pickle.load(open('/v/top.pkl','rb')); box=pickle.load(open('/v/res.pkl','rb'))[2]
K={}
def put(s,ix,kind):
    for i in ix: K[T['am_ld_'+s][i][0]]=kind
put('commodities',(1,3,6,7,9,10,12,13,14,17,23),'cash'); put('commodities',(8,),'bag'); put('commodities',(2,4,11,15,16,18,19,20,22),'drugs')
put('drugs',(5,17,19),'drugs'); put('containers',(10,11),'bag'); put('pickups',(5,),'chute')
top={a for v in T.values() for a,_ in v}
for a,v in A.items():
    if v[0]=='am_ld_commodities' and v[2] and a not in top:
        w,l,_=v[4]
        if .12<=w<=.17 and .23<=l<=.29: K[a]='drugs'
        elif .06<=w<=.11 and .16<=l<=.21: K[a]='cash'
def spots(f,c):
    t=open('/w/comp/completionist_%s.luau'%f,encoding='utf8').read(); s=t[t.index('id = "%s", name'%c):]; e=s.find('\n    } },'); e2=s.find('\n} },'); e=min(x for x in (e,e2,len(s)) if x>0); 
    return [tuple(map(float,m.groups())) for m in re.finditer(r'\{ "[^"]+", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)',s[:e])]
F={'data':['card','flamingo','hoop','doubloon','ocio','stickup','smash','bank','payday','gang','bookswap'],'extra':['art','style','waink','tag','mural','underwater','kitty','drug'],'activities':['jump','base','bridge','knife','sit','race','trial','range','drone','pool','golf','arcade','gym','playlist','book','watch'],'more':['egg','safe','safeb'],'lists':['kirk','dive','wyman']}
C={c:spots(f,c) for f,l in F.items() for c in l}; print({k:len(v) for k,v in C.items()})
def rot(q,p): u=np.array(q[:3]); p=np.array(p); return p+2*np.cross(u,np.cross(u,p)+q[3]*p)
known=np.array(C['safe']+C['safeb']); sm=collections.Counter(); sa=collections.Counter()
W={}
for k,v in loot.items():
    for n,(pos,q,g) in enumerate(inst.get(k,[])):
        L=[(h,np.array(pos)+rot(q,p)) for h,p in v]; W[(k,n)]=L
        for h,p in L:
            if A[h][0]=='am_ld_robbery':
                sa[h]+=1; sm[h]+=np.min(np.linalg.norm(known[:,:2]-p[:2],axis=1))<1.5
print('robbery models: placed / confirmed as safes'); 
for h,n in sa.most_common(): print('  ',A[h][4],n,sm[h])
for h,n in sa.items():
    if sm[h]>=.4*n: K[h]='safe'
homes=[]
for (k,n),L in W.items():
    c=collections.Counter(K[h] for h,_ in L if h in K); q=[p for h,p in L if K.get(h) in('cash','drugs','bag','safe')]
    if not q: continue
    q=np.array(q); m=q[np.argmin(np.linalg.norm(q[:,None]-q[None],axis=2).sum(1))]
    homes.append((tuple(m),dict(c),k in box))
print('interiors with real loot',len(homes),'not on the pause map',sum(not h[2] for h in homes)); print(collections.Counter(tuple(sorted(h[1])) for h in homes).most_common(14))
st=[(p,K[k[0]]) for k,p in loose.items() if K.get(k[0]) in('cash','drugs','bag','chute')]
print('street loot',len(st),collections.Counter(x[1] for x in st))
pickle.dump((homes,st,C),open('/v/db.pkl','wb'))
