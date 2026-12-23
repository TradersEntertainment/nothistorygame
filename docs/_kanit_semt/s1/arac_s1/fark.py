import glob,os,sys
from PIL import Image
import numpy as np
S='/tmp/claude-0/s/977169568003/scratchpad/kare/'
A=sys.argv[1]
for d in sys.argv[2:]:
    for f in sorted(glob.glob(S+A+'/*.png')):
        g=S+d+'/'+os.path.basename(f)
        if not os.path.exists(g): continue
        a=np.asarray(Image.open(f).convert('RGB')).astype(int); b=np.asarray(Image.open(g).convert('RGB')).astype(int)
        x=abs(a-b).max(axis=2); n=int((x>0).sum()); print(A,d,os.path.basename(f),'fark',n,'%%%.3f'%(100*n/x.size),'enbuyuk',int(x.max()),'>8:',int((x>8).sum()))
        if n:
            y,xx=np.where(x>8)
            if len(y): print('   kutu',xx.min(),y.min(),xx.max(),y.max())
            Image.fromarray((np.clip(x*4,0,255)).astype('uint8')).save(S+'fark_%s_%s_%s'%(A,d,os.path.basename(f)))
