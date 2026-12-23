# önce/sonra: iki döküm klasörü, aynı kare
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
from cekirdek import *; from goster import *
S='/tmp/claude-0/s/986356826775/scratchpad'; import json
st=[]
def yuk(d,ad):
    m=Model(S+'/'+d,ad); return m
for x in sys.argv[2:]:
    ad,h,k,ys=x.split(':'); dk=doku_oku(KOK,ad); a=yuk('poz0',ad); b=yuk('poz1',ad); i=[j for j,z in enumerate(a.kare) if z[0]==h][int(k)]
    sr=[]
    for y in ys.split(','):
        for m in (a,b):
            im=ciz(m,deri(m.V,m.J,m.W,m.MW[i]),float(y),egim=5,doku=dk,s=300.)[0]; sr.append(yaz(im[int(im.shape[0]*.35):],'%s %s%s y%s'%(ad,h,k,y)))
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st)
Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[1])
