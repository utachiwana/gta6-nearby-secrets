import pickle,collections
A=pickle.load(open('/v/arch.pkl','rb')); inst,loot,loose=pickle.load(open('/v/houses.pkl','rb'))
c=collections.Counter()
for k,v in loot.items():
    if inst.get(k):
        for a in {x for x,_ in v}: c[a]+=1
for k in loose: c[k[0]]+=1
g=collections.defaultdict(list)
for a,n in c.most_common():
    s=A[a][0]
    if s in('am_ld_drugs','am_ld_commodities','am_ld_robbery','am_ld_containers','am_ld_pickups') and len(g[s])<{'am_ld_drugs':26,'am_ld_commodities':24,'am_ld_robbery':17,'am_ld_containers':20,'am_ld_pickups':11}[s]: g[s].append((a,n))
pickle.dump(dict(g),open('/v/top.pkl','wb'))
for s,v in g.items(): open('/v/top_'+s,'w').write('\n'.join('%016x'%a for a,_ in v))
