# sr.py çıktı klasör(ad) tür : üst önce, alt sonra; 12 kare
import sys; from PIL import Image
out,ad,tur=sys.argv[1:4]; ks=[int(x) for x in sys.argv[4].split(',')] if len(sys.argv)>4 else range(12)
ekl=sys.argv[5].split(',') if len(sys.argv)>5 else ['_k0','_k1']
W=[Image.open('s%s/%s/%s_%02d.jpg'%(e,ad,tur,i)).convert('RGB') for e in ekl for i in ks]
s=min(1.0,2400/ (W[0].size[0]*6)) if tur=='ayak' else 1.0
n=6 if len(ks)>6 else len(ks); w,h=[int(q*s) for q in W[0].size]
if tur!='ayak': W=[im.crop((im.size[0]//2-230,0,im.size[0]//2+230,480)) for im in W]; w,h=460,480
sat=-(-len(ks)//n); r=Image.new('RGB',(w*n,h*sat*len(ekl)))
for i,im in enumerate(W):
    e,k=divmod(i,len(ks)); r.paste(im.resize((w,h)),((k%n)*w,(e*sat+k//n)*h))
r.save(out)
