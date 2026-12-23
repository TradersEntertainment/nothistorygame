# renk.py <dizin>.. : gölge/orta/parlak bölgenin ortalama rengi (sRGB) ve ton dağılımı
import sys, numpy as np, colorsys; from PIL import Image
for z in sys.argv[1:]:
    for k in ('oyuncu','giris','pencere','masa','dolap','geri'):
        a=np.asarray(Image.open(f'/root/is/dn/{z}/{k}.png').convert('RGB').resize((400,225),Image.BOX)).astype(float)/255; L=(a**2.2)@[.2126,.7152,.0722]; r=[]
        for lo,hi in ((0,25),(25,75),(75,97)):
            m=(L>=np.percentile(L,lo))&(L<np.percentile(L,hi)); c=a[m].mean(0); r.append('#%02x%02x%02x'%tuple(int(v*255) for v in c)+' R/B %.2f'%(c[0]/c[2]))
        mx=a.max(2); mn=a.min(2); s=(mx-mn)/(mx+1e-6); so=((a[...,2]>a[...,0])).mean()
        print(z,k.ljust(8),' | '.join(r),'doy %.2f'%s.mean(),'mavi baskın %%%.0f'%(so*100))
