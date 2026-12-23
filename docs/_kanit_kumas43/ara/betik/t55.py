# t55 <çözüm> <ad:hareket,...> <png>: json'daki en kötü kare, alt gövde yakın: önce, sonra, işaretli, sınıf
import sys,json; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK,cift_kare
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for q in sys.argv[2].split(','):
    x,h=q.split(':')[:2]; m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); g=K.pay_oku(m,A,d)
    e=json.load(open(S+'/%s/%s.json'%(sys.argv[1],x)))[h]; k=int(e['kare']); y=float(e['yon'])
    if len(q.split(':'))>2: k=[i for i,z in enumerate(m.kare) if z[0]==h][int(q.split(':')[2])]; y=float(q.split(':')[3])
    F=A.F; b=np.full((len(F),3),190.); f=lambda q:q[F].sum(1)>=2
    b[f(A.kumas)]=(90,200,90); b[f(A.astar)]=(230,220,60); b[f(A.bacak)]=(70,110,240); b[f(A.gizli_bacak)]=(200,60,220); b[f(A.ayak)]=(230,50,40); b[A.kapak]=(255,140,0)
    s=300.; c=lambda im:im[int(im.shape[0]*.45):]
    i0,r0,_=cift_kare(m,dk,k,y,s); i1,r1,_=cift_kare(m,dk,k,y,s,d['J'],d['W'],V=d['V'],atik=d['atik'],geri=g)
    P=deri(d['V'],d['J'],d['W'],m.MW[k]); tr=~d['atik']; gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'],k),olc.bakis(y,10.))
    i2=ciz(m,P,y,egim=10.,doku=dk,s=s,boya=b[tr],tri=np.nonzero(tr)[0],geri=gz,zemin=olc.zemin(m.kare[k][0]))[0]
    st.append(yan_yana([yaz(c(i0),'%s %d y%d'%(q,k,y)),yaz(c(i1),'sonra %.2f'%e['yama']),c(r1),c(i2)]))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[3])
