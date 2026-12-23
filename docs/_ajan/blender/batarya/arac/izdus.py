import numpy as np, math, sys
K={"kuyruk":((3.2,1.65,7.5),(0,1.6,-4.0)),"agiz":((-3.0,1.65,-4.9),(0,1.6,-4.62)),"siper":((4.5,1.65,-2.0),(3.2,1.9,-6.4)),"depo":((-1.2,1.65,6.0),(-3.5,0.5,0.4)),"boydan":((15.0,6.5,3.0),(0,3.0,-5.5)),"kapak":((9.0,3.0,7.0),(-1.0,1.8,-8.0))}
def px(k,p):
    c,t=map(np.array,K[k]); f=t-c; f=f/np.linalg.norm(f); r=np.cross(f,(0,1,0)); r/=np.linalg.norm(r); u=np.cross(r,f); d=np.array(p)-c; z=d@f
    if z<0.1: return None
    s=450/math.tan(math.radians(36)); return (800+s*(d@r)/z, 450-s*(d@u)/z, z)
if __name__=="__main__":
    P=eval(sys.argv[1])
    for ad,q in P.items():
        o=ad+": "
        for k in K:
            a=px(k,(q[0],0,q[1])); b=px(k,(q[0],1.85,q[1]))
            if a and b and -100<a[0]<1700 and b[1]<900: o+=f"{k}({a[0]:.0f},{b[1]:.0f}-{a[1]:.0f}) "
        print(o)
