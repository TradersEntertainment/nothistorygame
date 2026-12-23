# sahne.py klasör : topun orta üçte biri / kenar üçte biri ortalama (doğrusal), %5, %95, yer yer
import sys, numpy as np
from PIL import Image
for D in sys.argv[1:]:
    for f,(x0,x1,y0,y1) in {'boydan':(370,810,455,660),'kapak':(225,815,410,690),'kuyruk':(215,880,310,745)}.items():
        try: a=np.asarray(Image.open(f'{D}/{f}.jpg').convert('RGB')).astype(float)/255
        except Exception: continue
        l=np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4)@[.2126,.7152,.0722]; H,W=l.shape
        yer=l[int(H*.40):]; ken=np.concatenate([yer[:,:W//6].ravel(),yer[:,-W//6:].ravel(),yer[-H//8:].ravel()])
        print(D.split('/')[-1],f,'top %.3f kenar(yer) %.3f oran %.2f  %%5 %.3f %%95 %.3f'%(l[y0:y1,x0:x1].mean(),ken.mean(),l[y0:y1,x0:x1].mean()/ken.mean(),np.percentile(l,5),np.percentile(l,95)))
