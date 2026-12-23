# coklu.py <cikti> <en> <etiket/ad/tam|ayak>...: şeritleri alt alta küçültür
import sys
from PIL import Image
out,en=sys.argv[1],int(sys.argv[2]); ims=[]
for a in sys.argv[3:]:
    e,d,t=a.split('/'); i=Image.open('/root/is/w43/dizi/%s/serit_%s_%syan.jpg'%(e,d,t)); ims.append(i.resize((en,int(i.height*en/i.width))))
o=Image.new('RGB',(en,sum(i.height for i in ims))); y=0
for i in ims: o.paste(i,(0,y)); y+=i.height
o.save('/tmp/claude-0/s/973511468097/scratchpad/'+out+'.jpg')
