import pickle,collections,re,glob
A=pickle.load(open('/v/arch.pkl','rb')); C=pickle.load(open('/v/cat.pkl','rb')); S=pickle.load(open('/v/sell.pkl','rb')); D=pickle.load(open('/v/pr.pkl','rb')); LL=pickle.load(open('/v/lang.pkl','rb')); N=pickle.load(open('/v/names.pkl','rb'))
R={k:v for k,v in LL['russian'].items() if isinstance(k,int)}; E={k:v for k,v in LL['american'].items() if isinstance(k,int)}
t=open(glob.glob('/v/cat/**/*.xml',recursive=True)[0]).read()
cat={}
for m in re.finditer(r'\n      <Key>(\w+)</Key>\n      <Value>\n        <pCategory value="\d+"/>(.*?)\n      </Value>',t,re.S):
    b=m[2]; cat[m[1]]=(re.search(r'<category>(\w*)',b)[1],re.search(r'<group>(\w*)',b)[1],(re.search(r'<hash_6C42F444>(\w+)',b) or [0,None])[1],int(re.search(r'<model64 value="(\d+)"',b)[1]))
pickle.dump(cat,open('/v/items.pkl','wb')); print('items',len(cat))
inst,loot,loose=pickle.load(open('/v/houses.pkl','rb'))
use=collections.Counter()
for k,v in loot.items():
    if inst.get(k):
        for a,_ in v: use[a]+=len(inst[k])
for k in loose: use[k[0]]+=1
hx=lambda s:int(s[5:],16) if s and s.startswith('hash_') else None
def name(i):
    for s in (i,cat.get(i,(0,0,None))[2]):
        h=hx(s)
        if h in R: return R[h][0][:40]
r=lambda s:N.get(hx(s),s[5:]) if s and s.startswith('hash_') else s
lt=''.join(open(f).read() for f in glob.glob('/v/exo/**/loot_tables/**/*.xml',recursive=True)); LK=set(re.findall(r'<Key>(\w+)</Key>',lt)); LN=set(re.findall(r'<Name>(\w+)</Name>',lt)); print('loot tables',len(LK),'names',len(LN))
st=collections.Counter(); rows=collections.defaultdict(list)
for a,n in use.items():
    x=A[a]; ext=x[2]; byext=[i for i in ext if i in cat]; bym=[i[0] for i in C.get(a,[])]
    its=byext or bym; sell=[max(S[i]) for i in its if i in S]
    key=(x[0],'ext' if ext else '-','extcat' if byext else '-','extloot' if any(i in LK for i in ext) else '-','model' if bym else '-','SELL' if sell else '-')
    st[key]+=n; rows[key].append((n,a,sell[:1],[name(i) for i in its][:2],[r(cat[i][1]) for i in its][:1],[r(cat[i][0]) for i in its][:1],x[4],[r(i) for i in ext][:2]))
for k,n in sorted(st.items()): print(k,n,len(rows[k]))
print()
for k in sorted(rows):
    if 'SELL' in k and k[0] not in('am_ld_ped',):
        print('==',k)
        for y in sorted(rows[k],key=lambda y:-y[0])[:22]: print('  ',y[0],'$',y[2],y[3],y[4],y[5],y[6],y[7])
print('\n#### the rest')
for k in sorted(rows):
    if 'SELL' not in k and k[0] in('am_ld_commodities','am_ld_containers','am_ld_discoverbles','am_ld_pickups','am_ld_robbery','am_ld_drugs','am_ld_vehicle_discoverables','am_ld_mission'):
        print('==',k)
        for y in sorted(rows[k],key=lambda y:-y[0])[:18]: print('  ',y[0],y[3],y[4],y[5],y[6],y[7],A[y[1]][3][:3])
