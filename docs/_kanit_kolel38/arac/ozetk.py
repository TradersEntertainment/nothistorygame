# ozetk.py <cikti> <dizin> <dizi:aci:kk> ... : kareleri 3 sütunlu yan yana
import sys,os
from PIL import Image,ImageDraw
out,d=sys.argv[1:3]; L=sys.argv[3:]; n=len(L); W=640;H=480; sut=int(os.environ.get('SUT','3'))
c=Image.new('RGB',(W*sut,H*((n+sut-1)//sut)))
for i,x in enumerate(L):
    a,b,k=x.split(':'); f=f'{d}/kare/{a}/{b}_{k}.jpg'
    if os.path.exists(f): c.paste(Image.open(f).resize((W,H)),(i%sut*W,i//sut*H))
    ImageDraw.Draw(c).text((i%sut*W+5,i//sut*H+5),x,fill=(255,255,0))
if c.width>1920: c=c.resize((1920,c.height*1920//c.width))
c.save(out,quality=88)
