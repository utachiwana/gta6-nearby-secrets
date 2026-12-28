import re,pickle,json
t=open('/dc/story000.cs',encoding='utf8').read()
def j(s):
    h=0
    for c in s.lower().encode(): h=(h+c)&0xffffffff; h=(h+(h<<10))&0xffffffff; h^=h>>6
    h=(h+(h<<3))&0xffffffff; h^=h>>11; return (h+(h<<15))&0xffffffff
N=pickle.load(open('/v/names.pkl','rb')); LL=pickle.load(open('/v/lang.pkl','rb')); E=LL['american']; R=LL['russian']
V={}
for m in re.finditer(r'native\.func_02B015\(ref (\w+), (?:\(int\))?(0x[0-9A-Fa-f]+|Hash\("([^"]+)"\))\)',t): V[m[1]]=int(m[2],16) if m[2].startswith('0x') else j(m[3])
for m in re.finditer(r'native\.func_008BEB\(out Cell (\w+), (0x[0-9A-F]+)\)',t): V[m[1]]=int(m[2],16)
def args(i):
    d=0; o=[]; cur=''
    for c in t[i:]:
        if c=='(':
            d+=1
            if d==1: continue
        if c==')':
            d-=1
            if d==0: o.append(cur.strip()); return o
        if c==',' and d==1: o.append(cur.strip()); cur=''; continue
        cur+=c
f=lambda a:V.get(a, int(a,16) if a.startswith('0x') else j(a[6:-2]) if a.startswith('Hash(') else int(a[7:-1],16) if a.startswith('(int)0x') else a)
tips=[];want=[]
for m in re.finditer(r'\n    func_04324D(\()',t): a=args(m.start(1)); tips.append([f(x) if not x.startswith('new') else tuple(map(float,re.findall(r'(-?[\d.]+)f',x))) for x in a])
for m in re.finditer(r'\n    func_03CAC9(\()',t): a=args(m.start(1)); want.append([f(x) for x in a])
h=lambda x:('%08X'%x if x<2**32 else '%016X'%x) if isinstance(x,int) else str(x)
print('TIPS',len(tips))
for a in tips: print([h(x)+(':'+N[x] if x in N else '') for x in a[1:]],'|',(R.get(a[9]) or ('',))[0])
print('WANT',len(want))
for a in want: print([h(x)+(':'+N[x] if x in N else '') for x in a[1:]])
pickle.dump((tips,want),open('/w/randy.pkl','wb'))
