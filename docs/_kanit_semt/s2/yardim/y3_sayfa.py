import sys
from PIL import Image, ImageDraw
out=sys.argv[1]; kol=int(sys.argv[2]); w=int(sys.argv[3]); L=sys.argv[4:]
im=[Image.open(p).convert('RGB') for p in L]; h=int(w*9/16)
R=(len(L)+kol-1)//kol
m=Image.new('RGB',(kol*w,R*h))
for i,x in enumerate(im):
    y=x.resize((w,h)); d=ImageDraw.Draw(y); d.text((6,4),L[i].split('/')[-1][:-4],fill=(255,255,0)); m.paste(y,((i%kol)*w,(i//kol)*h))
m.save(out,quality=88)
