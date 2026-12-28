import pickle,json,glob,re,collections,numpy as np,os
L={}
for l in ('russian','american'):
    d={}
    for f in glob.glob(f'/v/lang/data.rpf/data/lang/{l}_final/*.json'):
        try: j=json.load(open(f,encoding='utf8'))
        except Exception: continue
        for k,v in j.items():
            if k.startswith('0x') and isinstance(v,str): d[int(k,16)]=(v,os.path.basename(f)[:-5])
            else: d.setdefault(('n',k),v)
    L[l]=d
pickle.dump(L,open('/v/lang.pkl','wb')); print({k:len(v) for k,v in L.items()})
arch=pickle.load(open('/v/arch.pkl','rb')); D=pickle.load(open('/v/int.pkl','rb'))
base='/w/out/data/data.rpf/data/ui/loose/map/data/map_interiors_attr.xml'; t=open(base).read()
box={int(m[1]):[float(x) for x in m.groups()[1:]] for m in re.finditer(r'<Key value="(\d+)"/>\s*<Value>\s*<hash_47B7A1A2>\s*<min x="([^"]+)" y="([^"]+)" z="([^"]+)" w="([^"]+)"/>\s*<max x="([^"]+)" y="([^"]+)" z="([^"]+)" w="([^"]+)"/>',t)}
print('boxes',len(box))
bk=np.array(sorted(box),np.uint64); ak=np.array(sorted(arch),np.uint64)
R=[];nokey=[]
for f,b in D.items():
    n=len(b)//8*8; a=np.frombuffer(b[:n],np.uint64); u=np.frombuffer(b[:n],np.float32)
    def hit(k):
        j=np.searchsorted(k,a); j[j==len(k)]=0; return np.nonzero(k[j]==a)[0]
    key=[int(a[i]) for i in hit(bk)]
    ents=[]
    for i in hit(ak):
        i=int(i)
        if i*8+0x40>n: continue
        p=u[i*2+6:i*2+9]; s=u[i*2+13:i*2+15]
        if np.all(np.isfinite(p)) and np.all(abs(p)<200) and .05<s[0]<20 and .05<s[1]<20: ents.append((int(a[i]),*map(float,p)))
    (R if key else nokey).append((f,key,ents))
pickle.dump((R,nokey,box),open('/v/res.pkl','wb'))
print('with key',len(R),'no key',len(nokey),'no key with ld ents',sum(bool(x[2]) for x in nokey), sorted((len(x[2]),x[0]) for x in nokey)[-12:])
name=lambda h:(L['russian'].get(h) or ('?',))[0]
c=collections.Counter(); ci=collections.defaultdict(set); src={}
for f,k,e in R:
    for h,*_ in e:
        A=arch[h]
        for it in A[2]:
            it=int(it[5:],16) if it.startswith('hash_') else 0
            c[(A[0][6:],name(it))]+=1; ci[(A[0][6:],name(it))].add(k[0]); src[name(it)]=(L['russian'].get(it) or ('',''))[1]
for (a,n),v in sorted(c.items(),key=lambda x:(x[0][0],-x[1])):
    if a in('drugs','pickups','commodities','robbery','containers','collectables'): print(a,'|',n,'|',v,len(ci[(a,n)]),src.get(n))
