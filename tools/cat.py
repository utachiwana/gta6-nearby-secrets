import re,glob,os,json,struct,collections
cat=collections.defaultdict(dict)
for f in glob.glob('/w/out/x/**/*.xml',recursive=True):
    a=f.split('level_design/')[1].split('/')[0].replace('_metadata','')
    t=open(f,encoding='utf8').read()
    for m in re.finditer(r'<name64 value="(\d+)"/>.*?<name>([^<]*)</name>',t,re.S):
        cat[a][int(m[1])]=m[2]
json.dump({a:{str(k):v for k,v in d.items()} for a,d in cat.items()},open('/w/cat.json','w'))
for a,d in cat.items(): print(a,len(d),[v for v in d.values() if not v.startswith('hash_')][:8])
b=open('/w/out/drg2/int_drg_1','rb').read()
print(len(b),b[:16].hex(),b.count(struct.pack('<Q',12254891083398874140)))
