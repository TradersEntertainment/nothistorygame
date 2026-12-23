# yan.py çıkış.png genişlik kare1 kare2 ... : yan yana / alt alta (2 sütun)
import sys; from PIL import Image
o,w=sys.argv[1],int(sys.argv[2]); I=[Image.open(p.split("@")[0]).convert("RGB") for p in sys.argv[3:]]
K=[tuple(map(int,p.split("@")[1].split(","))) if "@" in p else None for p in sys.argv[3:]]
I=[i.crop(k) if k else i for i,k in zip(I,K)]; I=[i.resize((w,int(i.size[1]*w/i.size[0])),Image.LANCZOS) for i in I]; n=2 if len(I)>1 else 1
if len(I)==3: n=3
h=max(i.size[1] for i in I); T=Image.new("RGB",(w*n,h*((len(I)+n-1)//n)))
for j,i in enumerate(I): T.paste(i,((j%n)*w,(j//n)*h))
T.save(o)
