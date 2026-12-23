import numpy as np, sys
K={"sol":((-0.6,1.62,1.6),(-3.4,1.15,-0.8)),"sag":((0.8,1.62,0.6),(3.4,1.35,-1.2)),"panel":((0.75,1.6,0.35),(1.6,1.0,-1.1)),"kapi":((-1.2,1.62,-0.6),(0.4,0.9,3.6)),"oyuncu":((0,1.62,2.3),(0,1.3,-1.6)),"hikmet":((0.45,1.62,1.75),(-0.6,1.25,0.2))}
def baz(k):
    p,h=map(np.array,K[k]); f=h-p; f=f/np.linalg.norm(f); r=np.cross(f,(0,1,0)); r/=np.linalg.norm(r); u=np.cross(r,f); return p,f,r,u,450/np.tan(np.radians(36))
def pix(k,q): p,f,r,u,s=baz(k); d=np.array(q)-p; z=d@f; return round(800+s*(d@r)/z,1),round(450-s*(d@u)/z,1),round(z,2)
def isin(k,x,y,ek,de):      # pikselden düzleme (ek ekseni = de)
    p,f,r,u,s=baz(k); d=f*s+r*(x-800)+u*(450-y); t=(de-p[ek])/d[ek]; return np.round(p+d*t,3)
if __name__=="__main__":
    for a in ((285,230),(285,330),(285,450),(145,300),(425,300)): print('sol duvar',a,isin("sol",*a,0,-4.))
    print('noktalar', isin("sol",250,547,1,0.90), isin("sol",800,480,1,0.9), isin("sol",336,555,1,0.9))
    for a in ((650,591),(730,585),(903,635),(1000,630),(1091,640)): print('kapi yer',a,isin("kapi",*a,1,0.))
    print('kepenk ek', isin("kapi",999,440,2,2.965), isin("kapi",1230,615,2,2.9))
    print('platform leke', isin("oyuncu",800,748,1,0.0)); print('selfie', isin("sag",1057,405,1,1.487), 'şişe',isin("sag",1160,580,1,0.887))
