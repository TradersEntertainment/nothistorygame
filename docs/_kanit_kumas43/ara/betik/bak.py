# bak.py <çözüm> <adlar> <png>: model başına yürüyüş (en kötü), hızlı/koşu (en kötü), oturma/çömelme (en kötü): önce|sonra çiftleri
import sys,json,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for x in sys.argv[2].split(','):
    y_=S+'/%s/%s.npz'%(sys.argv[1],x)
    if not os.path.exists(y_): print(x,'ham'); continue
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x); d=np.load(y_); g=K.pay_oku(m,A,d); E=json.load(open(S+'/%s/%s.json'%(sys.argv[1],x))); tr=np.nonzero(~d['atik'])[0]; r=[]
    for hs in (('dur','konus'),('yuru',),('yuru_hizli','kos'),('comel','otur','yer','otur_konus')):
        h=max((q for q in hs if q in E),key=lambda q:(E[q]['yama'],E[q]['oran']),default=None)
        if h is None: continue
        k=int(E[h]['kare']); y=float(E[h]['yon'])
        for so in (0,1):
            V,J,W=(d['V'],d['J'],d['W']) if so else (m.V,m.J,m.W); P=deri(V,J,W,m.MW[k])
            gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,10.)) if so else None
            im=ciz(m,P,y,egim=10.,doku=dk,s=190.,tri=tr if so else None,geri=gz,zemin=olc.zemin(m.kare[k][0]))[0]
            im=im[int(im.shape[0]*.3):]; r.append(yaz(im,('%s %s'%(x,h)) if not so else '> %.2f/%.2f'%(E[h]['yama'],E[h]['oran'])))
    st.append(yan_yana(r))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,5),(0,w-i.shape[1]),(0,0)),constant_values=110) for i in st],0)).save(sys.argv[3])
