import sys
from PIL import Image
out=sys.argv[1];n=int(sys.argv[2]);w=int(sys.argv[3]);fs=sys.argv[4:]
ims=[Image.open(f).convert('RGB') for f in fs]
h=int(w*ims[0].height/ims[0].width)
r=(len(ims)+n-1)//n
m=Image.new('RGB',(n*w,r*h))
for i,im in enumerate(ims): m.paste(im.resize((w,h),Image.LANCZOS),((i%n)*w,(i//n)*h))
m.save(out,quality=90)
