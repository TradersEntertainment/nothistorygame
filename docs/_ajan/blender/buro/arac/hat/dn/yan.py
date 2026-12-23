# yan.py <çıkış.jpg> <dizin,dizin..> kare:x0,y0,x1,y1 ... : aynı kırpıntı, sütun sütun
import sys; from PIL import Image
o, V, *B = sys.argv[1:]; V = V.split(","); W = 1600//len(V); y = 0; S = Image.new("RGB",(1600,4000))
for b in B:
    k, c = b.split(":"); c = tuple(map(int,c.split(","))); h = int(W*(c[3]-c[1])/(c[2]-c[0]))
    for i, v in enumerate(V): S.paste(Image.open(f"/root/is/dn/{v}/{k}.png").convert("RGB").crop(c).resize((W,h),Image.LANCZOS),(i*W,y))
    y += h+6
S.crop((0,0,1600,y)).save(o,quality=92)
