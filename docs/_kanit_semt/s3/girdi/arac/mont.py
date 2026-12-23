import sys
from PIL import Image, ImageDraw, ImageFont
K='/root/is/w23/semt/kare/'
sems=sys.argv[2:]
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',20) if __import__('os').path.exists('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf') else ImageFont.load_default(20)
W,H=640,360
im=Image.new('RGB',(W*2,H*len(sems)),(40,40,40))
d=ImageDraw.Draw(im)
import os
for i,s in enumerate(sems):
    for j,k in enumerate(('goz','tepe')):
        p=K+f'{s}_{k}.jpg'
        if os.path.exists(p): im.paste(Image.open(p).resize((W,H),Image.LANCZOS),(j*W,i*H))
        t=f'{s} · {k}'
        b=d.textbbox((j*W+8,i*H+6),t,font=F); d.rectangle((b[0]-4,b[1]-3,b[2]+4,b[3]+3),fill=(0,0,0)); d.text((j*W+8,i*H+6),t,font=F,fill=(255,255,255))
im.save(sys.argv[1],quality=86)
