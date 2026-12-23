import sys
from PIL import Image
o=sys.argv[1]; W=int(sys.argv[2]); im=[]
for p in sys.argv[3:]:
    a=Image.open(p).convert("RGB"); im.append(a.resize((W,int(a.height*W/a.width)),Image.LANCZOS))
R=Image.new("RGB",(W,sum(a.height for a in im))); y=0
for a in im: R.paste(a,(0,y)); y+=a.height
R.save(o,quality=88)
