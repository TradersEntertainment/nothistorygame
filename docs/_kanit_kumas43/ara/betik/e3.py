# e3: yalnız işaretler (ağ değişmeden) durma karesi: işaretsiz, işaretli, fark, sınıf
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for q in sys.argv[1].split(','):
    x,h=q.split(':')[:2]
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); dk=doku_oku(KOK,x); r=K.isaret(m,A)
    ks=[i for i,z in enumerate(m.kare) if z[0]==h]
    o=olc.olc(m,ks,m.J,m.W,V=m.V,geri=g); o0=olc.olc(m,ks); T=o['T']/o['S']*100-o0['T']/o0['S']*100; i,y=np.unravel_index(T.argmax(),T.shape)
    print(x,h,i,y*45,'fark',T.max().round(2))
    from goster import cift_kare
    im0,r0,_=cift_kare(m,dk,ks[i],y*45.,330.); im,r1,_=cift_kare(m,dk,ks[i],y*45.,330.,m.J,m.W,V=m.V,geri=g)
    F=A.F; b=np.full((len(F),3),190.); pal=[(70,110,240),(230,50,40),(200,60,220),(90,200,90),(255,140,0),(0,200,200),(0,120,120)]
    for c,p in enumerate(pal): b[(r==c)[F].sum(1)>=2]=p
    b[(A.astar)[F].sum(1)>=2]=(230,220,60)
    P=deri(m.V,m.J,m.W,m.MW[ks[i]]); c_=ciz(m,P,y*45.,egim=8.,doku=dk,s=330.,boya=b)[0]
    st.append(yan_yana([yaz(k_[int(k_.shape[0]*.35):],t) for k_,t in ((im0,x),(im,'isaretli'),(r1,'fark'),(c_,'sinif'))]))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[2])
