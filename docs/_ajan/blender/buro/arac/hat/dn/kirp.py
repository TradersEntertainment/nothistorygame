import sys; from PIL import Image
# kirp.py <dizin> kare:x0,y0,x1,y1 ... -> dn/s.png (4'lü)
z=sys.argv[1]; L=sys.argv[2:]; o=Image.new('RGB',(1600,520*((len(L)+1)//2)))
for i,a in enumerate(L):
    k,b=a.split(':'); im=Image.open(f'/root/is/dn/{z}/{k}.png').convert('RGB'); s=im.size[0]/1600; b=[int(int(v)*s) for v in b.split(',')]; c=im.crop(b); r=min(796/c.width,516/c.height); o.paste(c.resize((int(c.width*r),int(c.height*r)),Image.LANCZOS),((i%2)*800,(i//2)*520))
o.save('/root/is/dn/s.png')
