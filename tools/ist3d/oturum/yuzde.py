import sys,numpy as np,os
from PIL import Image
for f in sys.argv[1:]:
    a=np.asarray(Image.open(f).convert("RGB"),float); l=a@[.2126,.7152,.0722]
    print(os.path.basename(f), "/".join("%d"%x for x in np.percentile(l,[1,5,50,95])))
