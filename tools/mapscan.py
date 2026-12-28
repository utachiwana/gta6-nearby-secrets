import sys,os,subprocess,shutil,pickle,glob,numpy as np,time
i=sys.argv[1]; M=pickle.load(open('/v/mlo.pkl','rb')); A=pickle.load(open('/v/arch.pkl','rb'))
k=np.array(sorted(set(M)|set(A)),np.uint64); out=[]; done=[]; t0=time.time()
for p in open(f'/w/mp_{i}').read().split():
    if os.path.exists(f'/v/mh/{os.path.basename(p)}.pkl'): continue
    if time.time()-t0>80: print(i,'left from',p); break
    d=f'/tmp/x'; shutil.rmtree(d,ignore_errors=True); os.makedirs(d)
    subprocess.run(['openrage-cli','rpf9','extract','/g/levels.rpf',d,p,'--names','/or/share/openrage/gta6_names','--keys','/w/keys.snap','--exe','/g/game_scarlett_master.exe'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    out=[]
    for r,_,fs in os.walk(d):
        for fn in fs:
            b=open(os.path.join(r,fn),'rb').read(); n=len(b)//8*8
            if n<256: continue
            a=np.frombuffer(b[:n],np.uint64); j=np.searchsorted(k,a); j[j==len(k)]=0; u=np.frombuffer(b[:n],np.float32)
            for x in np.nonzero(k[j]==a)[0]:
                x=int(x)
                if x<8 or x*8+0x40>n: continue
                out.append((fn,int(a[x]),[float(v) for v in u[x*2-8:x*2+16]]))
    os.makedirs('/v/mh',exist_ok=True); pickle.dump(out,open(f'/v/mh/{os.path.basename(p)}.pkl','wb')); done.append(len(out))
print(i,'archives',len(done),'hits',sum(done),round(time.time()-t0))
