# yan.py <çıktı> <y0> <png…>: duran karelerin ağız kırpımı alt alta
import sys
from PIL import Image
S='/tmp/claude-0/s/980901168020/scratchpad/g/d/'; y0=int(sys.argv[2]); L=sys.argv[3:]
W=Image.new('RGB',(2400,400*len(L)))
for r,f in enumerate(L):
    im=Image.open(S+f).convert('RGB'); n=0
    for sat in (0,1):
        for k in range(3):
            W.paste(im.crop((k*400+80,sat*400+y0,k*400+320,sat*400+y0+240)).resize((400,400),Image.LANCZOS),(n*400,r*400)); n+=1
W.save(sys.argv[1])
