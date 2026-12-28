# The places: only what the game's own data confirms. Runs after houses.py; needs /v/sell.pkl (prices.py),
# the CompletionistVI lists and the decompiled story000 script (randy.py).
import re,pickle,collections,math,hashlib,sys,numpy as np
OUT=sys.argv[1]; COMP=sys.argv[2]
A=pickle.load(open('/v/arch.pkl','rb')); inst,loot,loose=pickle.load(open('/v/houses.pkl','rb'))
C=pickle.load(open('/v/cat.pkl','rb')); S=pickle.load(open('/v/sell.pkl','rb')); items=pickle.load(open('/v/items.pkl','rb'))
tips,want=pickle.load(open('/w/randy.pkl','rb'))
# A model is worth a hint if the catalogue has it as a thing to pick up (its group is the one of goods) with a price to sell at.
GOODS='hash_FE403402'
price={a:max(max(S[i[0]]) for i in v if i[0] in S and items[i[0]][1]==GOODS) for a,v in C.items() if any(i[0] in S and items[i[0]][1]==GOODS for i in v)}
models=[]
def model(a):
    if a not in models: models.append(a)
    return models.index(a)
def rot(q,p): u=np.array(q[:3]); p=np.array(p); return p+2*np.cross(u,np.cross(u,p)+q[3]*p)
P=[] # kind, position, things [(model,x,y,z)] or key, note for the report
# The things of an interior are in sets, and every copy of the interior has its own ones switched on.
import glob
SETS={k:o for k,_,o,_ in pickle.load(open('/v/sets.pkl','rb'))} # interior: (own, set, model, position)
off=collections.Counter()
for g in glob.glob('/v/inst/*.pkl'):
    for one in (i for v in pickle.load(open(g,'rb')).values() for i in v):
        k=int(re.search(r'<hash_C8A7B90A value="(\d+)"',one)[1])
        if k not in SETS: continue
        n=lambda t,c:[float(x) for x in re.search(rf'<{t} '+' '.join(f'{x}="([^"]+)"' for x in c)+'/>',one).groups()]
        pos,q=n('position','xyz'),n('rotation','xyzw'); d=re.search(r'<defaultEntitySets>(.*?)</defaultEntitySets>',one,re.S); on=set(re.findall(r'<Item>(\w+)',d[1])) if d else set()
        L=[]
        for own,st,a,p in SETS[k]:
            if own!=k or a not in price: continue
            if st and st not in on: off[k]+=1; continue
            L.append((a,)+tuple(round(float(x),1) for x in np.array(pos)+rot(q,p))+(int(st[5:],16) if st else 0,))
        L=sorted(set(L),key=lambda t:(-price[t[0]],t))
        if L: P.append(('t',L[0][1:4],L,sum(price[t[0]] for t in L),'t'))
print('rooms with something to sell',len(P),'things in sets that are off',sum(off.values()))
L=[(a,)+tuple(round(float(x),1) for x in p)+(0,) for (a,*_),p in loose.items() if a in price]
while L: # lying next to each other: one place
    o=L.pop(0); g=[o]+[t for t in L if math.dist(o[1:4],t[1:4])<12]; L=[t for t in L if t not in g]; P.append(('o',o[1:4],g,sum(price[t[0]] for t in g),'o'))
def spots(f,c):
    t=open(f'{COMP}/completionist_{f}.luau',encoding='utf8').read(); s=t[t.index('id = "%s", name'%c):]
    e=min(x for x in (s.find('\n    } },'),s.find('\n} },'),len(s)) if x>0)
    return [((float(m[2]),float(m[3]),float(m[4])),int(m[5],16) if m[5] else None,m[0]) for m in re.finditer(r'\{ "([^"]+)", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)(?:[^{}]*?key = (0x[0-9a-f]+))?[^{}]*',s[:e])]
# file, list, kind, the letter its ids are made with (collectibles were all of one kind, k, once: saved ids must stay)
def collect(lists):
    for f,c,k,old in lists:
        n=0
        for p,key,raw in spots(f,c):
            if k in 'kmuas' and key is None: continue # nothing to tell a found one by
            kind='l' if k=='g' and re.search(r'\b(Lab|Meth|Weed|Trap House|Stash House)\b',raw) else k
            code=re.search(r'code = "(\d+)"',raw)
            burnt=re.search(r'burnt = "0x([0-9A-F]+)"',raw) # the building the game puts there when the lab is destroyed
            P.append((kind,p,(key,code and code[1],burnt and burnt[1]),c,old)); n+=1
        print(c,n)
collect((('activities','watch','w','w'),('data','card','k','k'),('data','ocio','u','k'),('extra','style','m','k'),('extra','underwater','u','k'),('data','doubloon','b','b')))
WANT={a[2]:a[1] for a in want}
NAMES={a[8]:a[7] for a in tips}
for a in tips: P.append(('v',a[6],(a[7],[a[1]]+([WANT[a[7]]] if a[7] in WANT else [])),'car','v'))
# Later kinds come last, so that the areas made before them keep their ids and circles.
collect((('extra','art','a','a'),('extra','tag','a','a'),('extra','mural','a','a'),('extra','waink','s','s'),('data','gang','g','g'),('extra','kitty','l','l')))

fixed={a[7] for a in tips}; free=[(a[2],a[1]) for a in want if a[2] not in fixed]
AB='0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_'; ids={}; out=[]
for k,p,x,note,old in P:
    q=[round(float(v)*10)/10 for v in p]; h=2166136261
    for ch in f'{old}{round(q[0])},{round(q[1])},{round(q[2])}'.encode(): h=((h^ch)*16777619)&0xffffffff
    while True:
        i=''.join(AB[h>>s&63] for s in (18,12,6,0))
        if i not in ids: break
        h=(h*31+7)&0xffffffff
    ids[i]=1; out.append((k,i,*q,x,note))
JOIN,RADIUS=50,90; areas=[]
for o in out:
    for a in areas:
        q=a[0]
        if math.hypot(q[2]-o[2],q[3]-o[3])<JOIN and abs(q[4]-o[4])<25: a.append(o); break
    else: areas.append([o])
f=lambda v:('%.1f'%v).rstrip('0').rstrip('.') if v else '0'
rows=[]
for a in areas:
    k,i,x,y,z=a[0][:5]; h=int(hashlib.md5(i.encode()).hexdigest(),16); an=(h%3600)/3600*2*math.pi; off=10+(h//3600%250)/10
    cx,cy=round(x+math.cos(an)*off,1),round(y+math.sin(an)*off,1); assert all(math.hypot(cx-o[2],cy-o[3])<RADIUS for o in a)
    rows.append(f'@{i}{f(cx)} {f(cy)} {f(z)}')
    for o in a:
        r=f'{o[0]}{o[1]}{f(o[2])} {f(o[3])} {f(o[4])}'
        if o[0] in 'to': r+=''.join(f' {model(t[0])},{f(t[1])},{f(t[2])},{f(t[3])},{t[4]:X}' for t in o[5])
        elif o[0] in 'kmuas': r+=' %08X'%o[5][0]+(','+o[5][1] if o[5][1] else '')
        elif o[0]=='l' and o[5][2]: r+=' '+o[5][2]
        elif o[0]=='v': r+=' %016X'%o[5][0]+''.join(',%08X'%n for n in o[5][1])
        rows.append(r)
print(len(out),'places',collections.Counter(o[0] for o in out),'areas',len(areas),'things to sell',sum(len(o[5]) for o in out if o[0] in 'to'),'models',len(models))
B=[];cur=''
for r in rows:
    if cur and len(cur)+len(r)>116: B.append(cur);cur=''
    cur+=r+';'
B.append(cur)
T='--!strict\n-- Made by tools/pick.py, do not edit by hand. @ starts an area: its own four characters and the middle of its circle.\n-- After it come its places: a letter for the kind, four characters of an own id, x y z, and how to tell that it was taken:\n-- the things to sell (number of the model, x, y, z, the set of the interior it is in), the game\'s key of a collectible (and the code of the safe it is in), or a car and the story nodes it is wanted by.\n-- What can be sold, for how much and where it lies is read from the game\'s own files. The collectibles, watches and doubloons\n-- are from CompletionistVI by bigFloofster (MIT License) and the sources it credits; see CREDITS.md.\nreturn {\n\tradius = %d,\n'%RADIUS
T+='\tmodels = { '+', '.join('"0x%016X"'%a for a in models)+' },\n\tcars = { -- of Randy\'s list, without a known place: the model and the node of the story\n'+''.join('\t\t{ "0x%016X", 0x%08X },\n'%c for c in free)+'\t},\n\tdata = table.concat({\n'+''.join(f'"{l}",\n' for l in B)+'}),\n}\n'
open(OUT,'w',newline='\n').write(T)
R={k:v for k,v in pickle.load(open('/v/lang.pkl','rb'))['russian'].items() if isinstance(k,int)}
def nm(a):
    for i in C[a]:
        for s in (i[0],i[3]):
            if s and int(s[5:],16) in R if s.startswith('hash_') else False: return R[int(s[5:],16)][0]
print(collections.Counter((nm(t[0]),price[t[0]]) for o in out if o[0] in 'to' for t in o[5]).most_common())
print('bytes',len(T)); pickle.dump(out,open('/v/places2.pkl','wb'))
