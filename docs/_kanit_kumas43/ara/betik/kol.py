import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43']
import olc,numpy as np
from cekirdek import *
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in open(S+'/f1.txt').read().split():
    m=olc.yukle(S+'/poz2',ad); V0=m.V*m.olcek; F=m.F; o=V0[F].mean(1); al=np.linalg.norm(np.cross(V0[F[:,1]]-V0[F[:,0]],V0[F[:,2]]-V0[F[:,0]]),axis=1)/2
    Y=m.yogun(); kw=Y[:,m.kol].sum(1)[F].mean(1); bel=m.bel_y*m.olcek; el=m.kem_yer['L_Hand']*m.olcek
    q=(kw>.35)&(o[:,1]<bel+.12); a=al[q].sum(); 
    # el/kol eksenine uzaklik
    if a>0.004:
        en=np.full(len(F),9.)
        for y in('L_','R_'):
            for s,t in(('Upperarm','Forearm'),('Forearm','Hand')):
                p,r=m.kem_yer[y+s]*m.olcek,m.kem_yer[y+t]*m.olcek; d=r-p; u=np.clip(((o-p)@d)/(d@d),0,1); en=np.minimum(en,np.linalg.norm(o-p-u[:,None]*d,axis=1))
        print(ad,'alan %.3f'%a,'bel %.2f el y %.2f'%(bel,el[1]),'y %.2f-%.2f'%(o[q,1].min(),o[q,1].max()),'kol uzakligi ort %.2f en az %.2f'%(en[q].mean(),en[q].min()))
