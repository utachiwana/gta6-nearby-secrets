import pickle,re,numpy as np
A=pickle.load(open('/v/arch.pkl','rb')); inst,loot,loose=pickle.load(open('/v/houses.pkl','rb')); T=pickle.load(open('/v/top.pkl','rb'))
t=open('/w/comp/completionist_more.luau',encoding='utf8').read()
pts=[]
for c in ('safe','safeb'):
    s=t[t.index('id = "%s"'%c):]; s=s[:s.index('\n} },') if '\n} },' in s else None]
    pts+=[tuple(map(float,m.groups())) for m in re.finditer(r'\{ "\w+", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)',s)]
pts=np.array(pts); print('known safes',len(pts))
rob=[a for a,_ in T['am_ld_robbery']]
safes=set(rob[i] for i in (2,3,4,7,8,9,10,11,12,14,15,16))
def rot(q,p,inv):
    x,y,z,w=q; 
    if inv: x,y,z=-x,-y,-z
    u=np.array([x,y,z]); p=np.array(p); return p+2*np.cross(u,np.cross(u,p)+w*p)
for inv in (False,True):
    W=[]
    for k,v in loot.items():
        for h,p in v:
            if h in safes:
                for pos,q,g in inst.get(k,[]): W.append(np.array(pos)+rot(q,p,inv))
    W=np.array(W); d=np.array([np.min(np.linalg.norm(W[:,:2]-x[:2],axis=1)) for x in pts]); e=np.array([np.min(np.linalg.norm(pts[:,:2]-x[:2],axis=1)) for x in W])
    print('inverse' if inv else 'straight','mine',len(W),'known safes matched <1.5m:',int((d<1.5).sum()),'median %.2f'%np.median(d),'| mine near a known one <1.5m:',int((e<1.5).sum()))
