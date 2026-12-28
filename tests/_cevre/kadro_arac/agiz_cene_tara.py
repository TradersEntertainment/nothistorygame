# yamali modellerde agiz cevresinde cene payi basamagi: acik agizda komsu iki kosenin birbirine gore kaymasi / kenar boyu (0,6 ustu katlanir)
import sys,glob,os,json; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac'); from kisi_atlas import *
ay=json.load(open('C:/oyun/ot/tools/agiz35/ayar.json',encoding='utf8'))
for f in sorted(glob.glob('C:/oyun/f2r/assets/models/g/kadro/*.glb')):
    ad0=os.path.basename(f)[:-4]
    try: j,b=oku(f)
    except Exception: continue
    ex=j.get('extras',{}).get('agiz35'); A=ay.get(ad0)
    if not ex or not A or 'cene' not in A: continue
    pr=j['meshes'][0]['primitives'][0]; a=pr['attributes']; W=acc(j,b,a['WEIGHTS_0']).astype('f8'); W/=np.maximum(W.sum(1,keepdims=True),1e-9); J=acc(j,b,a['JOINTS_0']).astype(int); P=acc(j,b,a['POSITION']).astype('f8'); I=acc(j,b,pr['indices']).reshape(-1,3).astype(int)
    ad=[j['nodes'][k].get('name') for k in j['skins'][0]['joints']]; w=(W*np.isin(J,[ad.index('Jaw'),ad.index('DudakAlt')])).sum(1)
    E=np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]); s=P[:,2]-A['z0']; t=P[:,1]-A['y0']; k=A['hw']; m=(abs(s)<3*k)&(t<.3*k)&(t>-3*k)&(P[:,0]>A['x_on']-3.2*k)
    E=E[m[E].all(1)]; L=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1); kay=abs(w[E[:,0]]-w[E[:,1]])*A['cene']*(P[E].mean(1)[:,0]-A['mente'][0] if 'mente' in A else .06); q=L>1e-4; r=kay[q]/L[q]
    # cene ucu iniyor mu: agzin 1,5 hw altinda ortada on yuzde pay
    c=(abs(s)<.4*k)&(t<-1.3*k)&(t>-1.9*k)&(P[:,0]>A['x_on']-k); print('%-13s egim en cok %.2f  %%99 %.2f  cene ortasi payi %.2f'%(ad0,r.max() if len(r) else 0,np.percentile(r,99) if len(r) else 0,w[c].mean() if c.any() else -1))
