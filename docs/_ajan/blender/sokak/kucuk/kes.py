# kes.py <çıkış.png> <kare.jpg:x0,y0,x1,y1> x4 : dört kırpı yan yana (800x600)
import sys
from PIL import Image
T=Image.new("RGB",(1600,1200))
for i,q in enumerate(sys.argv[2:6]):
    f,k=q.rsplit(":",1); T.paste(Image.open(f).convert("RGB").crop(tuple(map(int,k.split(",")))).resize((800,600),3),((i%2)*800,(i//2)*600))
T.save(sys.argv[1])
