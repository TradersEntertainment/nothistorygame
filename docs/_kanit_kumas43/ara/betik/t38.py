# t38: <çözüm> <ad:hareket,...> <çıktı>: her birinin en kötü karesi; üst önce, orta sonra, alt işaret
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import cift_kare,yan_yana,yaz,KOK
from cekirdek import doku_oku
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; c=sys.argv[1]; a0=[];a1=[];a2=[]
for q in sys.argv[2].split(','):
    x,h=q.split(':')[:2]
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+"/%s/%s.npz"%(c,x)); g=K.pay_oku(m,A,d); dk=doku_oku(KOK,x)
    kw=dict(V=d['V'],atik=d['atik'],geri=g); ks=[i for i,z in enumerate(m.kare) if z[0]==h]; o=olc.olc(m,ks,d['J'],d['W'],**kw); T=o['T']/o['S']*100
    i,y=np.unravel_index(T.argmax(),T.shape); im0,_,_=cift_kare(m,dk,ks[i],y*45.,300.); im,r,_=cift_kare(m,dk,ks[i],y*45.,300.,d['J'],d['W'],**kw); t='%s %s%d y%d %.2f'%(x,h,i,y*45,T.max()); print(t,'ort %.3f'%T.mean(),flush=True)
    a0.append(yaz(im0,t)); a1.append(yaz(im,t)); a2.append(yaz(r,t))
st=[yan_yana(a) for a in (a0,a1,a2)]; w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/'+sys.argv[3])
