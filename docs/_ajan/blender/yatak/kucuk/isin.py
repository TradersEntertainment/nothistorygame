# isin.py : 5. karedeki pikselin duvardaki yeri → alçak lambaya giden ışın, pencere düzlemlerinde nereden geçiyor
import numpy as np
P=np.array((-.35,1.62,-.3)); H=np.array((1.25,1.2,1.6)); L=np.array((-1.10,1.05,-4.60))
f=H-P; f/=np.linalg.norm(f); r=np.cross(f,(0,1,0)); r/=np.linalg.norm(r); u=np.cross(r,f); t=np.tan(np.radians(37.5))
for px,py in ((380,60),(385,175),(420,200),(445,260),(490,330),(840,150),(620,150),(665,230)):
    d=f+r*((px-800)/450*t)+u*((450-py)/450*t); d/=np.linalg.norm(d); s=min(((2.0-P[0])/d[0]) if d[0]>0 else 9e9, ((1.8-P[2])/d[2]) if d[2]>0 else 9e9, ((2.6-P[1])/d[1]) if d[1]>0 else 9e9); W=P+d*s
    v=W-L; print((px,py), W.round(2), [ (z,(L+v*((z-L[2])/v[2])).round(3)[:2].tolist()) for z in (-1.92,-1.80,-1.66)])
