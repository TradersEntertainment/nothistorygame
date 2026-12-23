# goz.py <tur> <surum> <ad>… : seçilen şeritleri alt alta x.png'ye koyar
import json,sys
from PIL import Image
SP='/tmp/claude-0/s/980901168020/scratchpad'; t=SP+'/t/'+sys.argv[1]; an=json.load(open(t+'/anahtar.json')); I=[]
for ad in sys.argv[3:]:
    for k,v in an.items():
        if v['surum']==sys.argv[2] and v['ad']+':'+v['kip']==ad: I.append(Image.open('%s/%s.png'%(t,k)).convert('RGB')); print(k,ad,v['h'])
w=max(i.width for i in I); W=Image.new('RGB',(w,sum(i.height for i in I))); y=0
for i in I: W.paste(i,(0,y)); y+=i.height
if W.width>2400: W=W.resize((2400,W.height*2400//W.width),Image.LANCZOS)
W.save(SP+'/x.png'); print(W.size)
