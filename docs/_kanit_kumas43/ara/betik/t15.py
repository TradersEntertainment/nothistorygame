# t15.py <ad> <çözüm> <çıktı> <hareket:kare:yön,...>: önce | sonra kareleri (oyunun derinlik payıyla)
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import cift_kare,yan_yana,yaz,KOK
from cekirdek import doku_oku
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[1]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); d=np.load(S+'/%s/%s.npz'%(sys.argv[2],x)); dk=doku_oku(KOK,x); st=[[],[]]
for h,i,yn in [a.split(':') for a in sys.argv[4].split(',')]:
    k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]
    for j,(J,W,kw) in enumerate(((m.J,m.W,{}),(d['J'],d['W'],dict(atik=d['atik'],V=d['V'],geri=g)))):
        im,r,_=cift_kare(m,dk,k,float(yn),300.,J,W,**kw); st[j].append(yaz(im,'%s %s%s y%s'%(x,h,i,yn)))
st=[yan_yana(q) for q in st]; w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[3])
