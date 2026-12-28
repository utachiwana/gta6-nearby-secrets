import re,pickle,collections,glob
A=pickle.load(open('/v/arch.pkl','rb')); LL=pickle.load(open('/v/lang.pkl','rb')); L=LL['russian']; E=LL['american']; N=pickle.load(open('/v/names.pkl','rb'))
inst,loot,loose=pickle.load(open('/v/houses.pkl','rb')); box=pickle.load(open('/v/res.pkl','rb'))[2]
t=open(glob.glob('/v/cat/**/*.xml',recursive=True)[0]).read()
h=lambda s:int(s[5:],16) if s.startswith('hash_') else None
M=collections.defaultdict(list)
for m in re.finditer(r'<Key>(\w+)</Key>\s*<Value>\s*<pCategory[^>]*>\s*<hash_E9806307>(\w+)</hash_E9806307>\s*<category>(\w+)</category>\s*<group>(\w+)</group>.*?<model64 value="(\d+)"/>\s*<hash_6C42F444>(\w*)',t,re.S):
    k,_,c,g,mo,x=m.groups()
    if mo!='0': M[int(mo)].append((k,c,g,x))
nm=lambda s:next((T[h(s)][0] for T in (E,) if s and h(s) in T),None)
ru=lambda s:(L.get(h(s)) or (None,))[0] if s else None
print('models in catalogue',len(M),'named by key',sum(any(nm(i[0]) for i in v) for v in M.values()),'by x',sum(any(nm(i[3]) for i in v) for v in M.values()))
use=collections.Counter(); homes=collections.defaultdict(set); off=collections.defaultdict(set)
for k,v in loot.items():
    if inst.get(k):
        for a,_ in v: use[a]+=1; homes[a].add(k); 
        for a,_ in v:
            if k not in box: off[a].add(k)
ls=collections.Counter(k[0] for k in loose)
rows=collections.defaultdict(list)
for a in set(use)|set(ls):
    its=M.get(a,[]); q=next((i for i in its if nm(i[0]) or nm(i[3])),its[0] if its else None)
    lab=(ru(q[0]) or ru(q[3])) if q else None
    rows[A[a][0][6:]].append((len(homes[a]),len(off[a]),ls[a],lab,q[2][5:] if q else '-',q[1][5:] if q else '-',A[a][4]))
pickle.dump(dict(M),open('/v/cat.pkl','wb'))
for s in ('drugs','commodities','robbery','containers','pickups','collectables','discoverbles'):
    print('==',s,len(rows[s]))
    for r in sorted(rows[s],key=lambda r:-(r[0]+r[2]))[:26]: print('  homes',r[0],'off-map',r[1],'loose',r[2],'|',r[3],'|',r[4],r[5],r[6])
