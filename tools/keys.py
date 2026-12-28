import re,json,glob,os,numpy as np
base='/w/out/data/data.rpf/data/ui/loose/map/data/'
A=[int(x) for x in re.findall(r'<Key value="(\d+)"/>',open(base+'map_interiors.xml').read())]
B=[int(x) for x in re.findall(r'<Key value="(\d+)"/>',open(base+'map_interiors_attr.xml').read())]
print(len(A),len(set(A)),len(B),len(set(A)&set(B)))
k=np.array(sorted(set(A)|set(B)),np.uint64); inA=set(A); inB=set(B)
hits={}
files=[f for f in glob.glob('/w/raw/interiors/**/*',recursive=True) if os.path.isfile(f)]
for f in files:
    d=np.fromfile(f,np.uint8); a=d[:len(d)//8*8].view(np.uint64); j=np.searchsorted(k,a); j[j==len(k)]=0
    for x in np.nonzero(k[j]==a)[0]: hits.setdefault(int(a[x]),[]).append((f[17:],int(x)*8,len(d)))
print('files',len(files),'keys seen',len(hits),'A',sum(h in inA for h in hits),'B',sum(h in inB for h in hits))
for h in list(hits)[:12]: print(hex(h),h in inA,h in inB,hits[h][:4])
json.dump({str(h):v for h,v in hits.items()},open('/w/mlo_hits.json','w'))
