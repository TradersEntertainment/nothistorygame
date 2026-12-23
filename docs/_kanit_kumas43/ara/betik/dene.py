import sys,os; from kim import *
import kumas43_renk as RK
for ad in sys.argv[1:]:
    M.clear(); m,A,d,dk,bo,c=yuk(ad); d=dict(d)
    b0=PK.astar_renk(m,d['atik'],None); b1=PK.astar_renk(m,d['atik'],d)
    f=np.load('on/%s.npz'%ad) if os.path.exists('on/%s.npz'%ad) else np.load('on5/%s.npz'%ad)
    h=f['h']; print(ad,'isr' in d, ad in RK.MODEL,'eski',len(b0[0]),'yeni',len(b1[0]),'palet',len(b0[2]),len(b1[2]),'deneme',int(np.isfinite(h[:,0]).sum()),'ortak',int(np.isfinite(h[b1[0],0]).sum()),flush=True)
