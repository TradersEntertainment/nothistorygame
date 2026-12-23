import sys,glob,os
from PIL import Image,ImageDraw
# levha.py klasör çıktı sütun [desen,desen]
k,o,n=sys.argv[1],sys.argv[2],int(sys.argv[3]); W,H=(960,540) if n<=2 else (640,360)
L=sorted(glob.glob(k+"/*.jpg"))
if len(sys.argv)>4: L=[f for d in sys.argv[4].split(",") for f in L if d in os.path.basename(f)]
im=Image.new("RGB",(W*n,H*((len(L)+n-1)//n)))
for i,f in enumerate(L):
    q=Image.open(f).convert("RGB").resize((W,H),Image.LANCZOS); ImageDraw.Draw(q).text((6,4),os.path.basename(f)[:-4],fill=(255,0,0)); im.paste(q,((i%n)*W,(i//n)*H))
im.save(o,quality=88); print(len(L))
