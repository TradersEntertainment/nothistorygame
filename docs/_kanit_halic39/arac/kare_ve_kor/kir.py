import sys
from PIL import Image,ImageDraw
# kir.py cikti  dosya:x0,y0,x1,y1 ...   hücre 800x450
S=''      # yollar verildiği gibi
a=sys.argv[2:]; n=len(a); r=(n+1)//2
W=Image.new('RGB',(1608,456*r))
for i,q in enumerate(a):
    f,b=q.rsplit(':',1); b=[int(v) for v in b.split(',')]
    im=Image.open(S+f).convert('RGB').crop(b); k=min(800/im.width,450/im.height)
    W.paste(im.resize((int(im.width*k),int(im.height*k)),3),((i%2)*808,(i//2)*456))
W.save(S+sys.argv[1])
