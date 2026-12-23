# t52: <çözüm> <ad:h:i:yön,...> <çıktı> [k,M;k,M]: kalkan bacak payı görsel
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import cift_kare,yan_yana,yaz,KOK
from cekirdek import doku_oku
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; c=sys.argv[1]; V=[tuple(map(float,q.split(','))) for q in (sys.argv[4] if len(sys.argv)>4 else '0,0;1.5,.2;2.5,.35').split(';')]; st=[[] for _ in V]
for q in sys.argv[2].split(','):
    x,h,i,yn=q.split(':'); m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(c,x)); dk=doku_oku(KOK,x); r=K.isaret(m,A)[A.g]; g=K.bacak_payi(m,A)[:,:2]
    g=np.c_[g,np.where((r==0)|(r==1),A.X[A.g][:,1],9.)]; k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]
    for j,(a,b) in enumerate(V):
        olc.KALK_EGIM,olc.KALK_EN=a,b; im,rr,n=cift_kare(m,dk,k,float(yn),300.,d['J'],d['W'],V=d['V'],atik=d['atik'],geri=g); st[j].append(yaz(im[-int(.6*im.shape[0]):],'%s %s %s'%(q,a,b)))
st=[yan_yana(a) for a in st]; w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/'+sys.argv[3])
