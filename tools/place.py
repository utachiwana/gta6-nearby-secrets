import pickle,glob,collections,numpy as np
M=pickle.load(open('/v/mlo.pkl','rb')); A=pickle.load(open('/v/arch.pkl','rb')); R,nokey,box=pickle.load(open('/v/res.pkl','rb'))
P=collections.defaultdict(list); L=[]
for g in glob.glob('/v/mh/*.pkl'):
    for fn,k,v in pickle.load(open(g,'rb')):
        # v[8:10] is the hash; the position follows it at +0x18
        p=v[14:17] if len(v)>16 else None
        p=v[14:17]; s=v[21:23]
        if not all(np.isfinite(p)): continue
        if k in M: P[k].append((g[6:-4],fn,p,v[0:8]))
        elif max(map(abs,p))>1: L.append((k,p,g[6:-4]))
print('mlo placed',len(P),'of',len(M),'mapped placed',sum(k in box for k in P),'unmapped placed',sum(k not in box for k in P))
d=[]
for k in P:
    if k in box:
        b=box[k]; c=((b[0]+b[4])/2,(b[1]+b[5])/2); d.append(min(((x[2][0]-c[0])**2+(x[2][1]-c[1])**2)**.5 for x in P[k]))
print('distance to the map box centre: median %.1f p90 %.1f max %.1f'%(np.median(d),np.percentile(d,90),max(d)) if d else 'none')
print(collections.Counter(len(v) for v in P.values()).most_common(6)); print('loose loot',len(L)); print(list(P.items())[:2])
pickle.dump((dict(P),L),open('/v/placed.pkl','wb'))
