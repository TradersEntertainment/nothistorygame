import sys,glob,os
from PIL import Image,ImageDraw
d,out,W,w=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4])
L=sorted(glob.glob(d+'/*.jpg')); 
if len(sys.argv)>5: L=[a for a in L if any(s in os.path.basename(a) for s in sys.argv[5].split(','))]
h=w*9//16; b=Image.new('RGB',(w*W,h*((len(L)+W-1)//W)))
for i,a in enumerate(L):
    im=Image.open(a).convert('RGB').resize((w,h),Image.LANCZOS); ImageDraw.Draw(im).text((5,3),os.path.basename(a)[:-4],fill=(255,0,0)); b.paste(im,(w*(i%W),h*(i//W)))
b.save(out,quality=86); print(b.size,len(L))
