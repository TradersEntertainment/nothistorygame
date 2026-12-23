import sys
from PIL import Image
o=sys.argv[1]; L=sys.argv[2:]
im=[Image.open(a).convert("RGB") for a in L]; w,h=im[0].size
s=2 if len(im)>1 else 1; k=960/w
W=Image.new("RGB",(960*s,int(h*k)*((len(im)+s-1)//s)))
for i,q in enumerate(im): W.paste(q.resize((960,int(h*k))),((i%s)*960,(i//s)*int(h*k)))
W.save(o,quality=88)
