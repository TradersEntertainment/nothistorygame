# t40: <çözüm> <ad> <h:i:yön> : çözüm; atılanlar yeşil çizilmiş; payı olmadan; pay sınıfı
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import yan_yana,yaz,KOK
from cekirdek import doku_oku,ciz,deri,bakis
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; c,x=sys.argv[1:3]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(c,x)); dk=doku_oku(KOK,x); g=K.bacak_payi(m,A); r=K.isaret(m,A)[A.g]; st=[]; F0=m.F; s=~d['atik']
ren=np.array([(60,90,230),(40,200,230),(150,60,230),(230,60,60),(240,220,40),(240,140,40),(120,240,120),(-1,-1,-1)],float)
for q in sys.argv[3].split(','):
    h,i,yn=q.split(':'); k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]; yn=float(yn); eg=float(sys.argv[4]) if len(sys.argv)>4 else 10.; P=deri(d['V'],d['J'],d['W'],m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); gg=olc.geri_kare(g,P[:,1],N,bakis(yn,eg)); a1=[]
    b=np.full((len(F0),3),-1.); b[~s]=(0,255,0)
    rf=r[F0]; cb=np.where((rf>=0).any(1)[:,None],ren[rf.max(1)],-1.)
    for ad,F,bo,G in (('cozum',F0[s],None,gg),('atilanlar yesil',F0,b,gg),('paysiz',F0[s],None,None),('sinif',F0[s],cb[s],gg)):
        m.F=F; im,_=ciz(m,P,yn,egim=eg,s=520.,doku=dk,boya=bo,geri=G); m.F=F0; a1.append(yaz(im[-460:],q+' '+ad))
    st.append(yan_yana(a1))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/t40.png')
