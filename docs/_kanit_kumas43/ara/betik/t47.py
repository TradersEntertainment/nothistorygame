# eski araç (arac) ile yeni araç arasında sınıfı değişen düğüm sayısı
import sys,importlib,json
import numpy as np
S='/tmp/claude-0/s/986356826775/scratchpad'
yol=[S+'/arac',  '/home/user/nothistorygame'][int(sys.argv[1])]
sys.path[:0]=[yol+'/tests/_kumas43',yol+'/tools/model']
import olc,kumas43 as K
k,n=map(int,sys.argv[2].split('/'))
for x in [q.strip() for q in open(S+'/sira8.txt')][k::n]:
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m)
    np.savez_compressed(S+'/snf%s/%s.npz'%(sys.argv[1],x),k=A.kumas,b=A.bacak,a=A.astar,y=A.ayak,snf=m._haz[3],X=A.X)
