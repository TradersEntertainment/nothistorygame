import sys,glob,os
from PIL import Image,ImageDraw
d=sys.argv[1]; out=sys.argv[2]; ek=sys.argv[4] if len(sys.argv)>4 else 'gunduz'; w=int(sys.argv[3]) if len(sys.argv)>3 else 640
sec=['mese_carsisi','konstantin','tauri','philadelphion','mese_orta','amastrianon','hipodrom','buyuk_saray']
if len(sys.argv)>5: sec=sys.argv[5].split(',')
h=w*9//16
im=Image.new('RGB',(w*3,h*len(sec))); dr=ImageDraw.Draw(im)
for j,s in enumerate(sec):
    for i,k in enumerate(['g1','g2','t60']):
        p=f'{d}/{s}_{k}_{ek}.jpg'
        if os.path.exists(p): im.paste(Image.open(p).resize((w,h),Image.LANCZOS),(i*w,j*h)); dr.text((i*w+4,j*h+4),s+' '+k,fill=(255,0,0))
im.save(out,quality=88)
