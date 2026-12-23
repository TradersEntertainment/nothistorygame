# bak.py çıktı yari dy dizin@k,k,k ... : her dizin bir satır, 3 kare
import sys,csv
from PIL import Image
c,h,dy=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); R=[a.split('@') for a in sys.argv[4:]]; n=max(len(r[1].split(',')) for r in R); S=2400//n; H=S*3//4
W=Image.new('RGB',(S*n,H*len(R)))
for j,(d,ks) in enumerate(R):
    kip='yakin' if '_yakin_' in d else 'oyun'; rows=list(csv.DictReader(open(d+'/olcu35_%s.csv'%kip)))
    for i,k in enumerate(map(float,ks.split(','))):
        r=min(rows,key=lambda r:abs(float(r['konum'])-k)); im=Image.open(d+'/kare_%s_%06d.png'%(kip,int(r['kare']))).convert('RGB'); o=im.width/1280; x,y=o*float(r['ax']),o*float(r['ay'])-dy
        W.paste(im.crop((int(x-h),int(y-h*.75),int(x+h),int(y+h*.75))).resize((S,H),Image.LANCZOS if h>50 else Image.NEAREST),(S*i,H*j))
W.save(c)
