# eski sınıfla çözülmüş açık modelleri yeni ayak kuralına uydurur: ayak üçgeni atılmaz, bacak düğümü kendi ağırlığında kalır
import sys,os,shutil; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'; c=S+'/c8/'
yeni=os.path.getmtime(S+'/arac/tests/_kumas43/olc.py')
for x in [q.strip() for q in open(S+'/sira_acik.txt')]:
    f=c+x+'.npz'
    if not os.path.exists(f) or os.path.getmtime(f)>yeni: continue
    m=olc.yukle(S+'/poz2',x)
    olc.hazirla(m)
    if K.kapali(m): print(x,'kapali'); continue
    A=K.Ag(m); d=dict(np.load(f)); at=d['atik']&~A.ayak[A.F].any(1); b=A.bacak[A.g]
    Y=np.zeros((len(m.V),m.nb))
    for k in range(4): np.add.at(Y,(np.arange(len(m.V)),d['J'][:,k]),d['W'][:,k])
    f_=(np.abs(Y-m.yogun()).sum(1)>.01)&b
    na=int(d['atik'].sum()-at.sum())
    if na or f_.any():
        shutil.copy(f,S+'/c8_eski/'+x+'.npz')
        d['J']=np.where(f_[:,None],m.J,d['J']); d['W']=np.where(f_[:,None],m.W,d['W']).astype(np.float32); d['atik']=at; np.savez_compressed(f,**d); print(x,'geri gelen ucgen',na,'kose',int(f_.sum()),flush=True)
