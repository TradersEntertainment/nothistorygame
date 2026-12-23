# t30: yalnız bacak/ayak yüzleri (kumaşsız), dinlenmede: ham | atılanlar çıkınca | kırmızı: atılan
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import yan_yana,yaz,KOK
from cekirdek import doku_oku,ciz
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; c=sys.argv[1]; st=[]
for x in sys.argv[2].split(','):
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(c,x)); dk=doku_oku(KOK,x); F0=m.F.copy(); sr=[]
    b=A.bacak[A.F].any(1)&(m.orta0[:,1]<.30)
    for q in (b,b&~d['atik'],b&~d['atik']&~K.ayak_ici(m,A)):
        sr=[]
        m.F=F0[q]
        for y,e in ((0,10),(60,10),(120,10),(180,10),(150,-30)):
            im,_=ciz(m,m._haz[0],float(y),egim=float(e),doku=dk,s=500.); sr.append(yaz(im[-int(.34*500):],'%s %d'%(x,y)))
        st.append(yan_yana(sr))
    m.F=F0
    
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/t30.png')
