import os,sys,glob,pickle
from concurrent.futures import ThreadPoolExecutor as T
fs=[f for f in glob.glob('/w/raw/interiors/**/*',recursive=True) if os.path.isfile(f)]
with T(16) as t: d=dict(zip([f[17:] for f in fs],t.map(lambda f:open(f,'rb').read(),fs)))
pickle.dump(d,open('/v/int.pkl','wb')); print(len(d),sum(map(len,d.values()))/1e6)
