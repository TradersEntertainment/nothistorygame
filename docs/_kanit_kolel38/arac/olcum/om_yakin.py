import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import omuz_ciz; omuz_ciz.CZ[:]=[10,380]
from omuz_olc import M; from omuz_duz import duzelt; from omuz_ciz import ciz; from PIL import Image,ImageDraw
T=[]
for ad in sys.argv[2].split(','):
    m=M(ad); a=m.pos['L_Upperarm']; P,w,g=duzelt(m,bicim=ad not in sys.argv[3].split(',')) if len(sys.argv)>3 else duzelt(m)
    for n,gz in (('sarkik',(.6,-1,.3)),('on45',(1,-.5,.25))):
        for y in (0,1):
            Q,_=m.poz(m.yonler()[n],P=P if y else None,w=w if y else None); f=S0+'/st/_y.jpg' if 0 else '/tmp/claude-0/s/752809200498/scratchpad/st/_y%s.jpg'%sys.argv[1]; ciz(Q,m.F,a-.05*m.boy*m.up,m.on,m.sol,m.up,m.boy,f,gz); im=Image.open(f).copy(); ImageDraw.Draw(im).text((5,5),ad+(' yeni' if y else ' eski'),fill=(255,255,0)); T.append(im)
o=Image.new('RGB',(4*380,len(T)//4*380))
for i,t in enumerate(T): o.paste(t,((i%4)*380,(i//4)*380))
o.save('/tmp/claude-0/s/752809200498/scratchpad/st/%s.jpg'%sys.argv[1],quality=88)
