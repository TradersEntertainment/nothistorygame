import sys,collections; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43
from once_sonra import uygula
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in sys.argv[2:]:
    m=olc.yukle(S+'/poz0',ad); J,W,at,V=uygula(m,S+'/'+sys.argv[1]); A=kumas43.Ag(m)
    o=olc.olc(m,range(0,163,4),J,W,V=V,atik=at,cift=True,s=170.); c=o['cift']; F=A.F
    d=np.load(S+'/'+sys.argv[1]+'/%s.npz'%ad); al=d['al']
    def t(x):
        f=F[x]; 
        return np.where(A.gizli_bacak[f].any(1),'gizbacak',np.where(A.ayak[f].any(1),'ayak',np.where(A.bacak[f].any(1),'bacak',np.where(A.astar[f].any(1),'astar',np.where(A.kumas[f].any(1),'kumas','?')))))
    sn=np.where(m._haz[3][c[:,2]]&2,'K','A')
    print(ad, collections.Counter(zip(t(c[:,1]),t(c[:,2]),sn)).most_common(7), 'alfa_b %.2f'%al[m.F[c[:,2]]].mean())
    # en çok delen B üçgenleri yeri
