import sys; from PIL import Image, ImageDraw
import numpy as np
# yanyana.py çıktı sütun dosya...
c=int(sys.argv[2]); f=sys.argv[3:]; ims=[Image.open(x).convert('RGB') for x in f]; w,h=ims[0].size
r=Image.new('RGB',(w*c,h*((len(f)+c-1)//c)))
for i,(im,x) in enumerate(zip(ims,f)):
    ImageDraw.Draw(im).text((4,4),x.split('/')[-1][:-4],fill=(255,0,0)); r.paste(im,((i%c)*w,(i//c)*h))
r.save(sys.argv[1])
