import re,glob,collections,json,pickle
def j(s):
    h=0
    for c in s.lower().encode('latin1','ignore'):
        h=(h+c)&0xffffffff; h=(h+(h<<10))&0xffffffff; h^=h>>6
    h=(h+(h<<3))&0xffffffff; h^=h>>11; return (h+(h<<15))&0xffffffff
assert j('player_jason')
N={}
for l in open('/or/share/openrage/gta6_script_names/names-text.tsv',encoding='utf8',errors='ignore'):
    p=l.rstrip('\n').split('\t')
    try: N[int(p[0],16)]=p[1]
    except: pass
for l in open('/or/share/openrage/gta6_names/vocabulary.txt',encoding='utf8',errors='ignore'):
    s=l.strip()
    if s and len(s)<60: N.setdefault(j(s),s); N.setdefault(j(s.split('/')[-1]),s.split('/')[-1])
print('names',len(N))
pickle.dump(N,open('/v/names.pkl','wb'))
out={}
for f in glob.glob('/w/out/x/**/*.xml',recursive=True):
    a=f.split('level_design/')[1].split('/')[0].replace('_metadata','')
    t=open(f,encoding='utf8').read()
    for m in re.split(r'\n    <Item type="C(?:Base|Time)ArchetypeDef">',t)[1:]:
        k=int(re.search(r'<name64 value="(\d+)"',m)[1]); nm=re.search(r'\n      <name>([^<]*)',m)[1]
        it=[x for x in re.findall(r'<hash_4CD627AC>([^<]*)<',m)]
        tags=re.findall(r'<hash_C53812FF>(.*?)</hash_C53812FF>',m,re.S); tags=re.findall(r'>([^<\s]+)<',' '.join(tags))
        bb=[float(x) for x in re.findall(r'<bbM(?:in|ax) x="([^"]+)" y="([^"]+)" z="([^"]+)"',m)[0]+re.findall(r'<bbM(?:in|ax) x="([^"]+)" y="([^"]+)" z="([^"]+)"',m)[1]]
        out[k]=(a,nm,it,tags,[round(bb[i+3]-bb[i],2) for i in range(3)])
pickle.dump(out,open('/v/arch.pkl','wb'))
r=lambda s:N.get(int(s[5:],16),s) if s.startswith('hash_') else s
for a in ['am_ld_drugs','am_ld_pickups','am_ld_commodities','am_ld_robbery','am_ld_containers','am_ld_collectables']:
    v=[x for x in out.values() if x[0]==a]
    print('==',a,len(v),'with item',sum(bool(x[2]) for x in v),'named',sum(not r(x[1]).startswith('hash_') for x in v))
    print(collections.Counter(r(i) for x in v for i in x[2]).most_common(40))
    print('tags',collections.Counter(r(i) for x in v for i in x[3]).most_common(20))
