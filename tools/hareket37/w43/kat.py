import sys
from PIL import Image
S='/tmp/claude-0/s/973511468097/scratchpad/'; et=sys.argv[1]; out=sys.argv[2]; en=int(sys.argv[3])
ims=[Image.open('/root/is/w43/ser/%s/serit_%s.jpg'%(et,a)) for a in sys.argv[4:]]; ims=[i.resize((en,int(i.height*en/i.width))) for i in ims]
o=Image.new('RGB',(en,sum(i.height for i in ims))); y=0
for i in ims: o.paste(i,(0,y)); y+=i.height
o.save(S+out+'.jpg')
