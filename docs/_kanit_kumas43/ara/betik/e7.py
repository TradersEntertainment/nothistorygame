# e7: pelerin ayrımı ve açıları
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for x in sys.argv[2].split(','):
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x)
    b_=np.full((len(A.F),3),190.); f=A.pel[A.F].mean(1); u=(A.kumas|A.astar)[A.F].any(1); b_[u]=np.c_[255*f,90+0*f,255*(1-f)][u]
    print(x,{k:np.round(v,2) if k!='nokta' else len(v) for k,v in m.pel_par.items()})
    h=np.array([z[0] for z in m.kare]); print('  açı', {q:(int(np.degrees(m.pel_aci[h==q].min())),int(np.degrees(m.pel_aci[h==q].max()))) for q in dict.fromkeys(h)})
    k=[i for i,z in enumerate(m.kare) if z[0]=='dur'][2]; r=[]
    for y in (90.,225.):
        P=deri(m.V,m.J,m.W,m.MW[k]); r+=[yaz(ciz(m,P,y,egim=8.,doku=dk,s=150.,boya=b_)[0],x)]
    J,W=A.dort(A.Y0)
    for kk in ('dur:2:90','dur:2:180','dur:2:0'):
        a,n,y=kk.split(':'); i=[i for i,z in enumerate(m.kare) if z[0]==a][int(n)]; r.append(yaz(ciz(m,deri(m.V,m.J,m.W,m.MW[i]),float(y),egim=8.,doku=dk,s=150.)[0],'ESKI'))
    for kk in ('dur:2:180','dur:2:0','dur:2:90','yuru:4:270','yuru:14:180','kos:8:180','kos:8:270','kos:2:270','otur:0:135'):
        a,n,y=kk.split(':'); i=[i for i,z in enumerate(m.kare) if z[0]==a][int(n)]; r.append(yaz(ciz(m,deri(m.V,J,W,m.MW[i]),float(y),egim=8.,doku=dk,s=150.)[0],kk))
    st.append(yan_yana(r))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[1])
