import pickle,re,sys,os,subprocess,shutil,time,glob
part,n=int(sys.argv[1]),int(sys.argv[2]); F=pickle.load(open('/v/instfiles.pkl','rb')); path={os.path.basename(l.split()[4]):l.split()[4] for l in open('/w/list_levels.txt')}
os.makedirs('/v/inst',exist_ok=True); t0=time.time()
L=[g for g in sorted(F) if not (os.path.exists(f"/v/inst/{g}.pkl") and pickle.load(open(f"/v/inst/{g}.pkl","rb")))] if len(sys.argv)<4 else sys.argv[3].split(",")
for g in L[part::n]:
    if os.path.exists(f'/v/inst/{g}.pkl') and pickle.load(open(f'/v/inst/{g}.pkl','rb')): continue
    if time.time()-t0>40: print('left',g); break
    d=f'/tmp/{g}'; shutil.rmtree(d,ignore_errors=True); os.makedirs(d); out={}
    try: subprocess.run(['openrage-cli','rpf9','export','/g/levels.rpf','--out',d,'--under','levels.rpf/'+path[g],'--as','open','--jobs','2','--names','/or/share/openrage/gta6_names','--keys','/w/keys.snap','--exe','/g/game_scarlett_master.exe'],capture_output=True,timeout=55-(time.time()-t0))
    except subprocess.TimeoutExpired: print('slow',g); break
    for r,_,fs in os.walk(d):
        for fn in fs:
            b=fn.split('.')[0]
            if b in F[g] and fn.endswith('.xml'): out[b]=re.findall(r'<Item type="CMloInstanceDef">.*?\n    </Item>',open(os.path.join(r,fn)).read(),re.S)
    pickle.dump(out,open(f'/v/inst/{g}.pkl','wb')); shutil.rmtree(d); print(g,len(F[g]),len(out),sum(map(len,out.values())),round(time.time()-t0))
