import re,glob,pickle,collections
p=open(glob.glob('/v/exo/**/catalog_price_sp/*.xml',recursive=True)[0]).read()
a=p.index('\n  <itemsellprices>'); b=p.index('\n  </itemsellprices>',a); s=p[a:b]; print(s[:1500])
S={}
for m in re.finditer(r'\n    <Key>(\w+)</Key>\n    <Value>(.*?)\n    </Value>',s,re.S):
    am=re.findall(r'<hash_D3B360C4>hash_7C407083</hash_D3B360C4>\s*<hash_9EA8B8F4 value="([\d.]+)"',m[2]); S[m[1]]=[float(x) for x in am]
print(len(S),'with cash',sum(bool(v) and max(v)>0 for v in S.values()))
D=pickle.load(open('/v/pr.pkl','rb')); 
sec=collections.Counter()
for k in S: sec[k in D]+=1
print(sec)
pickle.dump(S,open('/v/sell.pkl','wb'))
