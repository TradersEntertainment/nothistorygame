# sayfa.py <kare klasörü> <ek> <çıktı klasörü> <kareler: yuru4,yuru9,..> <yönler> <sütun adı 0/1> adlar... : model başına sayfa (satır yön, sütun kare)
import sys,os; from PIL import Image,ImageDraw
d,ek,ck,ks,ys=sys.argv[1:6]; os.makedirs(ck,exist_ok=True)
for a in sys.argv[6:]:
    R=[[Image.open('%s/%s_%s_y%s%s.png'%(d,a,k,y,ek)).convert('RGB') for k in ks.split(',')] for y in ys.split(',')]
    w,h=R[0][0].size; b=(20,int(h*.10),w-20,int(h*.97)); w2,h2=b[2]-b[0],b[3]-b[1]
    o=Image.new('RGB',(w2*len(R[0]),h2*len(R)))
    for j,r in enumerate(R):
        for i,im in enumerate(r): o.paste(im.crop(b),(i*w2,j*h2))
    o.save('%s/%s.jpg'%(ck,a),quality=90)
