import sys; sys.path.insert(0,"/root/is/arac")
from yer_bul import yer,px
import numpy as np
C={"sokak":(0.2,1.3,1.6),"ac_a":(-1.2,1.6,10),"cadde":(-9,1.6,9.5),"karsi":(0,1.6,7.5)}
def y(k,x,yy,z=None):
    p=np.array(yer(k,x,yy),float); c=np.array(C[k]); d=p-c; r=d*np.array([1,-1,1]); z=z or (17.5 if d[2]>0 else 3.2); t=(z-p[2])/r[2]; return np.round(p,2),np.round(p+r*t,2)
if __name__=="__main__":
    a=sys.argv; print(*y(a[1],float(a[2]),float(a[3]),float(a[4]) if len(a)>4 else None))
