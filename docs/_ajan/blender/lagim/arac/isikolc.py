# doğrusal parlaklık yüzdelikleri
import sys, numpy as np
from PIL import Image
for f in sys.argv[1:]:
    a=np.asarray(Image.open(f).convert('RGB'),np.float32)/255; l=(np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4)@[.2126,.7152,.0722]).ravel()
    p=np.percentile(l,[1,5,25,50,75,95,99]); print(f.split('/')[-1].ljust(16),' '.join(f'{x:.4f}' for x in p))
