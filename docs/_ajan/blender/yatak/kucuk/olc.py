import sys, glob, os, numpy as np
from PIL import Image
for d in sys.argv[1:]:
    for f in sorted(glob.glob(d+"/[1-7]_*.jpg")):
        a=np.asarray(Image.open(f).convert("RGB"))/255.; l=np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4)@np.array([.2126,.7152,.0722]); print(d.split("/")[-1],os.path.basename(f)[:-4],"%%5 %.4f %%50 %.3f %%95 %.3f %%99 %.3f"%tuple(np.percentile(l,(5,50,95,99))))
