# t34: <çözüm> <ad> <hareket:kare:yön,...> : bacak payı 0.06/0.10/0.14 yan yana
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import cift_kare,yan_yana,yaz,KOK
from cekirdek import doku_oku
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; c,x=sys.argv[1:3]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(c,x)); dk=doku_oku(KOK,x); r=K.isaret(m,A)[A.g]; st=[]
for gb in (.06,.10,.14):
    g=np.zeros((len(r),2)); g[r==0,0]=gb; g[r==1,0]=.025; g[r==2,0]=max(gb,.12); g[r==4,0]=.02; g[r==3,1]=max(.06,gb); a1=[]
    for q in sys.argv[3].split(','):
        h,i,yn=q.split(':'); k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]
        im,rr,n=cift_kare(m,dk,k,float(yn),300.,d['J'],d['W'],V=d['V'],atik=d['atik'],geri=g); a1.append(yaz(im[-int(.55*im.shape[0]):],'%s %.2f'%(q,gb)))
    st.append(yan_yana(a1))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/t34.png')
