import sys; from sec import *
import os
os.makedirs(S+'/kk',exist_ok=True)
for ad in sys.argv[1].split(','):
    f=S+'/son/%s.npz'%ad
    if not os.path.exists(f): print(ad,'yok'); continue
    d=dict(np.load(f)); m=olc.yukle(S+'/poz2',ad); A=K.Ag(m)
    if 'isr' not in d or ad in K.KALKAN_MODEL: print(ad,'atla'); continue
    t=deger(m,A,dict(J=m.J,W=m.W,V=m.V,atik=np.zeros(len(m.F),bool),isr=None)); a=deger(m,A,d,t); r2=K.kalkan(m,A,d['isr'].copy()); e=dict(d,isr=r2)
    b=deger(m,A,e,t); ks=range(1,len(m.kare),12); s0=float(K.ic_sira(m,A,d,d['isr'],ks).mean()); s1=float(K.ic_sira(m,A,e,r2,ks).mean())
    print('%-18s %.3f > %.3f sira %.3f > %.3f fark %.3f | %s'%(ad,a['top'],b['top'],s0,s1,a['top']+s0-b['top']-s1,' '.join('%s %.2f/%.2f>%.2f/%.2f'%(q[:6],*v,*b['har2'][q]) for q,v in a['har2'].items() if max(*v,*b['har2'][q])>.15)),flush=True); np.savez_compressed(S+'/kk/%s.npz'%ad,**e)
