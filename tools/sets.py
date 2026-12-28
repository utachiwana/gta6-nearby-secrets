import pickle,re,collections
from multiprocessing import Pool
idx=pickle.load(open('/v/mx/idx.pkl','rb')); models=re.findall(r'"0x([0-9A-F]{16})"',open('/w/places.luau').read()[:1600])[:10]; ids={int(m,16) for m in models}
def one(i):
    k,f=idx[i]; t=open(f'/v/mx/{i}.xml').read(); out=[]
    # each MLO of the file
    arch=[m.start() for m in re.finditer(r'\n    <Item type="CMloArchetypeDef">',t)]+[len(t)]
    for a,b in zip(arch,arch[1:]):
        s=t[a:b]; own=re.search(r'<name64 value="(\d+)"',s); own=int(own[1]) if own else 0
        es=s.find('\n      <entitySets>'); parts=[('',s[:es] if es>=0 else s)]
        if es>=0:
            e=s[es:s.find('\n      </entitySets>',es)]
            for q in re.split(r'\n        <Item>\n(?=          <name>)',e)[1:]: parts.append((re.match(r'\s*<name>([^<]*)',q)[1],q))
        for name,q in parts:
            for m in re.finditer(r'<Item type="CEntityDef">(.*?)</Item>',q,re.S):
                w=re.search(r'<hash_1B60404D value="(\d+)"',m[1]) ; v=re.search(r'<hash_C8A7B90A value="(\d+)"',m[1]); p=re.search(r'<position x="([^"]+)" y="([^"]+)" z="([^"]+)"',m[1])
                for x in (w,v):
                    if x and int(x[1]) in ids: out.append((own,name,int(x[1]),tuple(round(float(c),3) for c in p.groups())))
    return k,f,out,[int(re.search(r'<name64 value="(\d+)"',t[a:b])[1]) for a,b in zip(arch,arch[1:])]
if __name__=='__main__':
    with Pool(6) as p: R=p.map(one,range(len(idx)))
    pickle.dump(R,open('/v/sets.pkl','wb')); c=collections.Counter()
    for k,f,o,own in R:
        n=collections.Counter(x[1] for x in o); c['base']+=n['']; c['set']+=sum(v for a,v in n.items() if a)
        print(f[-46:],len(own),k in own,dict(n.most_common(6)))
    print(c)
