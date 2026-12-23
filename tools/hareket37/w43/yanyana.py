# yanyana.py <out> <etiket/ad/tam|ayak>...: her şeritten 0,4,8,11. kareler tek satır
import sys
from PIL import Image
S='/tmp/claude-0/s/973511468097/scratchpad/'
rows=[]
for a in sys.argv[2:]:
    e,d,t=a.split('/'); i=Image.open('/root/is/w43/dizi/%s/serit_%s_%syan.jpg'%(e,d,t)).convert('RGB')
    kol=4 if t=='tam' else 2; sat=12//kol
    bas=int(i.height*0.027) if t=='tam' else int(i.height*0.017)
    w=i.width//kol; h=(i.height-bas)//sat
    r=[i.crop(((k%kol)*w,bas+(k//kol)*h,(k%kol+1)*w,bas+(k//kol+1)*h)) for k in (0,3,6,9,11)]
    W=400; r=[x.resize((W,int(x.height*W/x.width))) for x in r]
    o=Image.new('RGB',(W*5,r[0].height)); [o.paste(x,(W*k,0)) for k,x in enumerate(r)]
    rows.append(o)
o=Image.new('RGB',(rows[0].width,sum(r.height for r in rows))); y=0
for r in rows: o.paste(r,(0,y)); y+=r.height
o.save(S+sys.argv[1]+'.jpg')
