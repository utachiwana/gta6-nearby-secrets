import pickle,numpy as np,collections
homes,st,C=pickle.load(open('/v/db.pkl','rb')); P=[]
def near(p,kinds,r,dz=6):
    return any(k in kinds and abs(q[0]-p[0])<r and abs(q[1]-p[1])<r and ((q[0]-p[0])**2+(q[1]-p[1])**2)**.5<r and (abs(q[2]-p[2])<dz or q[2]==0 or p[2]==0) for k,q in P)
def add(k,p,r=0,kinds=()):
    p=tuple(float(x) for x in p[:3])
    if r and near(p,kinds,r): return 0
    P.append((k,p)); return 1
n=collections.Counter()
shops=[p for c in('stickup','smash','bank','payday') for p in C[c]]
for p in C['gang']: n['gang']+=add('g',p)
for c in('drug','kitty'): 
    for p in C[c]: n[c]+=add('l',p,20,'gl')
# rich places first, so that a twin of the same room gives way to them
rank=lambda c:-(3*('safe' in c)+2*('drugs' in c)+2*('cash' in c)+('bag' in c))
for p,c,onmap in sorted(homes,key=lambda h:(rank(h[1]),h[0])):
    s=min((((q[0]-p[0])**2+(q[1]-p[1])**2)**.5 for q in shops),default=99)
    if onmap and s<18: n['home in a shop']+=1; continue
    k='h' if 'drugs' in c else 'c' if 'cash' in c else 's' if 'safe' in c else 'b'
    ok=add(k,p,14,'hcsbgl'); n['home '+k]+=ok; n['home twin']+=1-ok
for c in('safe','safeb'):
    for p in C[c]:
        if min((((q[0]-p[0])**2+(q[1]-p[1])**2)**.5 for q in shops),default=99)<18 : n['safe in a shop']+=1; continue
        n[c]+=add('s',p,14,'hcsbgl')
for c in('egg','kirk'):
    for p in C[c]: n[c]+=add('x',p,15,'x')
for c,k in(('drugs','d'),('cash','m'),('bag','u'),('chute','p')):
    for p,t in st:
        if t==c: n['street '+c]+=add(k,p,22,'dmuphcsb')
for c in('race','trial','range','drone','pool','golf','arcade','gym','base','sit','bookswap','dive'):
    for p in C[c]: n[c]+=add('f',p,20,'f')
for c in('card','flamingo','hoop','doubloon','ocio','art','style','waink','tag','mural','underwater','playlist','book','watch','wyman'):
    for p in C[c]: n[c]+=add('k',p,8,'k')
for c in('jump','bridge','knife'):
    for p in C[c]: n[c]+=add('t',p,20,'t')
for p in shops: n['shop']+=add('r',p,12,'r')
# short ids that do not change when places are added: from the kind and the rounded place
AB='0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_'
ids={}; out=[]
for k,p in P:
    x,y,z=(round(v*10)/10 for v in p); h=2166136261
    for ch in f'{k}{round(x)},{round(y)},{round(z)}'.encode(): h=((h^ch)*16777619)&0xffffffff
    while True:
        i=''.join(AB[h>>s&63] for s in(18,12,6,0))
        if i not in ids: break
        h=(h*31+7)&0xffffffff
    ids[i]=1; out.append((k,i,x,y,z))

# Areas: places closer than JOIN to the first one share a mark. Its circle is off that place by a turn and a distance
# taken from the place's id, so it is random to the eye and the same every time; every place of the area is inside it.
JOIN,RADIUS=50,90
import math,hashlib
A=[]
for o in out:
    for a in A:
        q=a[0]
        if abs(q[2]-o[2])<JOIN and math.hypot(q[2]-o[2],q[3]-o[3])<JOIN and (abs(q[4]-o[4])<25 or not q[4] or not o[4]): a.append(o); break
    else: A.append([o])
f=lambda v:('%.1f'%v).rstrip('0').rstrip('.') if v else '0'
rows=[]
for a in A:
    k,i,x,y,z=a[0]; h=int(hashlib.md5(i.encode()).hexdigest(),16); an=(h%3600)/3600*2*math.pi; off=10+(h//3600%250)/10
    cx,cy=round(x+math.cos(an)*off,1),round(y+math.sin(an)*off,1)
    assert all(math.hypot(cx-o[2],cy-o[3])<RADIUS for o in a)
    rows.append('@'+i+f'{f(cx)} {f(cy)} {f(z)}'); rows+=[f'{o[0]}{o[1]}{f(o[2])} {f(o[3])} {f(o[4])}' for o in a]
c=collections.Counter(k for k,_ in P); print(len(P),dict(c)); print(dict(n))
on=[a for a in A if any(o[0] in 'hcbsglxdmupf' for o in a)]; print('areas',len(A),'with a kind that is on at first',len(on),'bytes',sum(len(r)+1 for r in rows))
L=[];cur=''
for r in rows:
    if len(cur)+len(r)>116: L.append(cur);cur=''
    cur+=r+';'
L.append(cur)
open('/w/nearby_secrets_places.luau','w',newline='\n').write('--!strict\n-- Made by tools/emit.py, do not edit by hand. @ starts an area: its own four characters and the middle of its circle.\n-- After it come its places: a letter for the kind, four characters of an own id, x y z.\n-- Interiors and street loot are read from the game\'s own map data. The rest is from CompletionistVI by bigFloofster\n-- (MIT License) and the sources it credits; see CREDITS.md.\nreturn { radius = %d, data = table.concat({\n'%RADIUS+''.join(f'"{l}",\n' for l in L)+'}) }\n')
