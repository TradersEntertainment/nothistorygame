# dil.py x,y,z ... : lambanın pencere izini kare 1,2,4,7 üstüne çizer (yatak üstü sarı, yer kırmızı)
import sys, numpy as np; sys.path.insert(0,'/root/is'); import izd
from PIL import Image, ImageDraw
izd.KM[2]=(izd.PIL,(-.45,.55,-1.4),62); izd.KM[3]=(izd.PIL,(.3,1.5,-1.8),62)
AD={1:'1_yatis',2:'2_telefon',4:'4_ayakta',7:'7_yatak'}
cams=[(-.105,.275,1.12,1.89),(.32,.72,1.06,1.94)]      # sol sabit cam, sağ açıklık (x0,x1,y0,y1), z=-1.90
for n,arg in enumerate(sys.argv[1:]):
    L=np.array([float(q) for q in arg.split(',')]); c=Image.new('RGB',(1800,1014))
    for i,k in enumerate((1,2,4,7)):
        im=Image.open(f'/root/is/k11/{AD[k]}.jpg').convert('RGB'); d=ImageDraw.Draw(im,'RGBA')
        for x0,x1,y0,y1 in cams:
            for a in np.linspace(0,1,40):
                for b in np.linspace(0,1,40):
                    w=np.array((x0+(x1-x0)*a,y0+(y1-y0)*b,-1.90)); r=w-L; r/=np.linalg.norm(r)
                    if r[1]>=0: continue
                    t=(.56-w[1])/r[1]; p=w+r*t; q=w+r*((-1.66-w[2])/r[2])
                    if q[0]<-.39 or q[0]>.785: continue
                    if -1.87<p[0]<-.765 and -1.72<p[2]<.32: s=(255,210,60,90)
                    else:
                        p=w+r*(-w[1]/r[1]); s=(255,60,60,70)
                        if -1.9<p[0]<-.77 and -1.7<p[2]<.32: continue
                        if p[0]<-2: 
                            t=(-2-w[0])/r[0]; p=w+r*t; s=(255,60,255,70)
                        if p[2]>1.8: continue
                    z=izd.izd(k,p)
                    if z: d.ellipse((z[0]-5,z[1]-5,z[0]+5,z[1]+5),fill=s)
        c.paste(im.resize((900,507)),((i%2)*900,(i//2)*507))
    c.save(f'/root/is/on/dil{n}.png')
