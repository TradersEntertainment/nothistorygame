# yer_bul.py : kare pikseli → yol/kaldırım noktası (ve tersi)
import numpy as np, sys, math
K={"sokak":((.2,1.3,1.6),(0,.8,6)),"ac_a":((-1.2,1.6,10),(0,.6,3)),"cadde":((-9,1.6,9.5),(12,1.4,10.5)),"karsi":((0,1.6,7.5),(5,2.6,17))}
T=math.tan(math.radians(36))
def tab(k):
    g,h=map(np.array,K[k]); f=(h-g)/np.linalg.norm(h-g); s=np.cross(f,(0,1,0)); s/=np.linalg.norm(s); return g,f,s,np.cross(s,f)
def yer(k,x,y,h=-.14):
    g,f,s,u=tab(k); d=f+s*(x-800)/450*T+u*(450-y)/450*T; t=(h-g[1])/d[1]; p=g+d*t; return tuple(np.round(p,2)) if t>0 else None
def px(k,p):
    g,f,s,u=tab(k); d=np.array(p)-g; z=d@f; return (round(800+450*(d@s)/z/T),round(450-450*(d@u)/z/T))
if __name__=="__main__":
    for k,L in {"karsi":[(1290,720),(1290,900),(1590,760),(1590,900),(1000,800),(1280,860),(700,760),(400,670),(560,690),(120,650),(800,700),(900,880)],"ac_a":[(1250,780),(1100,700),(1500,700),(1500,880),(1000,880),(200,800)],"cadde":[(1060,780),(700,850),(300,850)],"sokak":[(1050,600),(500,600),(850,560)]}.items():
        for q in L: print(k,q,yer(k,*q))
    for x in (7.49,8.05,8.6,9.158): print(x,[ (k,px(k,(x,1.9,15.42)),px(k,(x,0,15.42))) for k in ("karsi","cadde","sokak")])
