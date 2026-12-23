import sys, numpy as np, OpenEXR as X
K='/root/is/kucuk_A/assets/models/g/mekan_b1/buro/'
for a in ('oda','duvar','mob','zemin','esya'):
    T=[]
    for y in range(3):
        c=X.File(f'{K}{a}_is{y}.exr').channels(); T.append((c['RGB'].pixels if 'RGB' in c else np.stack([c[k].pixels for k in 'RGB'],-1)).astype(np.float32))
    T=np.mean(T,0).reshape(-1,3); L=T@np.array([.2126,.7152,.0722],np.float32); m=L>1e-4; T=T[m]; L=L[m]; s=a.ljust(6)
    for lo,hi in ((0,10),(10,30),(30,60),(60,85),(85,99)):
        q=(L>=np.percentile(L,lo))&(L<np.percentile(L,hi)); c=T[q].mean(0); s+=' | L%.3f %.2f/1/%.2f'%(L[q].mean(),c[0]/c[1],c[2]/c[1])
    print(s)
