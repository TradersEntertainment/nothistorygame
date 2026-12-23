import sys,time; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43, kumas43_dokum as D
from cekirdek import *; from goster import yan_yana,yaz,KOK,cift_kare
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'
ad=sys.argv[1]; m=olc.yukle(S+'/poz0',ad); A=kumas43.Ag(m); BA=A.bacak_alani()
ku,O,SW,MW,tut=D.dok(A,BA)
fw=np.array([D.KARE_AG.get(k[0],0.4)/sum(1 for q in m.kare if q[0]==k[0])*8 for k in m.kare])
t=time.time(); u=D.uydurucu(A,ku,O,MW,tut); print('uydurucu',time.time()-t,len(ku),len(u['ad']))
o0=olc.olc(m,range(0,163,2),s=170.); r0=olc.ozet(m,o0)
YS=[]
for mu in map(float,sys.argv[3].split(',')):
    t=time.time(); Y,w=D.agirlik_uydur(A,u,fw,mu); 
    P=np.einsum('nb,nfbi->nfi',w,u['D']); h=np.linalg.norm(P,axis=2)
    YY=A.Y0.copy(); YY[ku]=Y; YY=A.astar_isle(YY); J,W=A.dort(YY); YS.append((J,W))
    r=olc.ozet(m,olc.olc(m,range(0,163,2),J,W,s=170.))
    print('mu',mu,'%.1fsn'%(time.time()-t),'hata ort %.3f'%h.mean(), ' '.join('%s=%.2f/%.2f ic %.1f/%.1f'%(k,r0[k]['oran'],r[k]['oran'],r0[k]['ic'],r[k]['ic']) for k in r))
dk=doku_oku(KOK,ad); st=[]
for x in sys.argv[4:]:
    h,k,ys=x.split(':'); k=[j for j,z in enumerate(m.kare) if z[0]==h][int(k)]
    sr=[]
    for y in ys.split(','):
        for J,W in [(m.J,m.W)]+YS[:1]:
            im=cift_kare(m,dk,k,float(y),230.,J,W)[0]; sr.append(yaz(im[int(im.shape[0]*.25):],'%s%s y%s'%(h,m.kare[k][1],y)))
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st)
Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[2])
