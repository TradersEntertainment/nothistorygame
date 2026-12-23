# kes.py <kare> x y w h kat [<kare> x y w h kat ...] : yan yana kırpıntı → on/kes.png
import sys; from PIL import Image
A=sys.argv[1:]; L=[]
for i in range(0,len(A),6):
    x,y,w,h=map(int,A[i+1:i+5]); k=float(A[i+5]); im=Image.open('/root/is/'+A[i]).convert('RGB').crop((x,y,x+w,y+h)); L.append(im.resize((int(w*k),int(h*k)),0))
W=sum(i.width+6 for i in L); H=max(i.height for i in L); o=Image.new('RGB',(W,H),(255,0,255)); x=0
for i in L: o.paste(i,(x,0)); x+=i.width+6
o.save('/root/is/on/kes.png')
