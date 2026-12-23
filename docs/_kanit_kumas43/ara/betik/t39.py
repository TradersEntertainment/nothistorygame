# t39 <ad> <hareket:n:yön,...> <çözüm,çözüm..> <png>: aynı kareler, satır = eski + çözümler
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK,cift_kare
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'
x=sys.argv[1]; m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); dk=doku_oku(KOK,x); st=[]
kk=[]
for q in sys.argv[2].split(','):
    h,n,y=q.split(':'); ks=[i for i,z in enumerate(m.kare) if z[0]==h]; kk.append((ks[int(n)%len(ks)],float(y),q))
s_=float(sys.argv[5]) if len(sys.argv)>5 else 260.
st.append(yan_yana([yaz(cift_kare(m,dk,k,y,s_)[0],q) for k,y,q in kk]))
for c in sys.argv[3].split(','):
    d=np.load(S+'/%s/%s.npz'%(c,x)); r=[]
    for k,y,q in kk:
        o=olc.olc(m,[k],d['J'],d['W'],V=d['V'],atik=d['atik'],geri=g)
        r.append(yaz(cift_kare(m,dk,k,y,s_,d['J'],d['W'],V=d['V'],atik=d['atik'],geri=g)[0],'%s %s %.2f'%(c,q,(o['T']/o['S']).max()*100)))
    st.append(yan_yana(r))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[4])
