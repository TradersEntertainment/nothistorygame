# diz.py <resim.jpg> <sutun> : pano seridini sutunlu tabloya dizer (tek satir -> cok satir)
import sys; from PIL import Image
a=Image.open(sys.argv[1]); n=int(sys.argv[2]); k=int(sys.argv[3]); w=a.width//k; h=a.height; T=Image.new('RGB',(w*n,h*((k+n-1)//n)))
for i in range(k): T.paste(a.crop((w*i,0,w*i+w,h)),(w*(i%n),h*(i//n)))
T.save(sys.argv[1],quality=90); print(T.size)
