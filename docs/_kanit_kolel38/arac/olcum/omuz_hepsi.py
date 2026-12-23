import sys,glob,os,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from omuz_olc import M,dihed
from omuz_duz import duzelt
from omuz_ciz import ciz
from PIL import Image,ImageDraw
import omuz_ciz; omuz_ciz.CZ[:]=[5,240]
D='/tmp/claude-0/s/752809200498/scratchpad/st/omuz'; os.makedirs(D,exist_ok=True)
ads=[os.path.basename(f)[:-4] for f in sorted(glob.glob('/home/user/nothistorygame/assets/models/g/kadro/*.glb'))]
b,k=int(sys.argv[1]),int(sys.argv[2])
def siv(m,P,w):
    a=m.pos['L_Upperarm']; yk=np.linalg.norm(m.P-a,axis=1)<.125*m.boy; F=m.F[yk[m.F].all(1)&(w[m.F].max(1)>.02)]; r=[]
    for n in ('sarkik','on45'):
        Q,_=m.poz(m.yonler()[n],P=P,w=w); d=dihed(Q,F); r.append((np.clip(np.abs(d[:,2])-30,0,None)/45*d[:,3]).sum()/m.boy*100)
    return r
for q in range(b,len(ads),k*8):
    pass
gr=[ads[i:i+8] for i in range(0,len(ads),8)]
for gi,g8 in enumerate(gr):
    if gi%k!=b: continue
    y=D+'/g%02d.jpg'%gi
    if os.path.exists(y): continue
    o=Image.new('RGB',(8*240,4*240))
    for x,ad in enumerate(g8):
        try:
            m=M(ad); a=m.pos['L_Upperarm']; P,w,g=duzelt(m); s0=siv(m,m.P,m.kol()); s1=siv(m,P,w)
            print(ad,'eski',*np.round(s0,1),'yeni',*np.round(s1,1),'kose',int((g>0).sum()),flush=True)
            for yy,(n,yeni) in enumerate((('sarkik',0),('sarkik',1),('on45',0),('on45',1))):
                Q,_=m.poz(m.yonler()[n],P=P if yeni else None,w=w if yeni else None); f=D+'/_%d.jpg'%b; ciz(Q,m.F,a-.05*m.boy*m.up,m.on,m.sol,m.up,m.boy,f,(.6,-1,.3) if yy<2 else (1,-.5,.25))
                im=Image.open(f).resize((240,240)); ImageDraw.Draw(im).text((4,4),ad if yy==0 else ('yeni' if yeni else 'eski'),fill=(255,255,0)); o.paste(im,(x*240,yy*240))
        except Exception as e: print(ad,'HATA',repr(e)[:90],flush=True)
    o.save(y,quality=88)
print('bitti',b)
