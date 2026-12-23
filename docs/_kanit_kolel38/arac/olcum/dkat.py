# dirsek katı denemesi: ağ dökümünde yeni ağırlık, bükme, z-tamponlu çizim (satranç deseni dinlenme yerinden)
import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import numpy as np
from omuz_oyun import D
from PIL import Image
S='/tmp/claude-0/s/752809200498/scratchpad/'
def axq(ax,t):
    K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
class K:
    def __init__(o,m,y):
        o.m=m; f=m.pos[y+'Forearm'];u=m.pos[y+'Upperarm'];h=m.pos[y+'Hand'];o.f=f;o.b=b=np.linalg.norm(h-f); ek=(f-u)/np.linalg.norm(f-u)+(h-f)/b; ek/=np.linalg.norm(ek); o.ek=ek
        o.d=m.P-f; o.s=o.d@ek/b; G=lambda nm: sum((m.W[:,m.k[y+x]] for x in nm if y+x in m.k)); o.U=G(['Upperarm','UpperarmTwist01','UpperarmTwist02']); o.A=G(['ForearmDirsek']); o.F=G(['Forearm','ForearmTwist01','ForearmTwist02'])
        o.H=G([n[2:] for n in m.k if n.startswith(y) and any(q in n for q in ('Hand','Thumb','Index','Middle','Ring','Pinky'))])
        on=m.on-(m.on@ek)*ek; o.on=on/np.linalg.norm(on); o.ax=np.cross(ek,o.on); o.r=o.d-np.outer(o.d@ek,ek); o.rl=np.linalg.norm(o.r,axis=1); o.c=(o.r@o.on)/np.maximum(o.rl,1e-9)
        o.kol=o.U+o.A+o.F+o.H
    def poz(o,U,A,F,bend,uc=.8,R=.24):
        t=np.radians(bend); b=o.b; RF=axq(o.ax,t); RA=axq(o.ax,t/2); kay=(1/np.cos(t/2)-1)*R*uc*b*(-(o.on*np.cos(t/2)-o.ek*np.sin(t/2)))
        w=U+A+F+o.H; k=(1-w)
        return (U+k)[:,None]*o.d+A[:,None]*(o.d@RA.T+kay)+(F+o.H)[:,None]*(o.d@RF.T)
def ger(o,Q,F):
    E=np.unique(np.sort(np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0); l0=np.linalg.norm(o.d[E[:,0]]-o.d[E[:,1]],axis=1); E=E[l0>.02*o.b]; l0=l0[l0>.02*o.b]
    return np.linalg.norm(Q[E[:,0]]-Q[E[:,1]],axis=1)/l0,l0,E
def ciz(o,Q,F,yon,up,n=360,ol=1.5):
    z=yon/np.linalg.norm(yon); x=np.cross(up,z); x/=np.linalg.norm(x); y=np.cross(z,x); mr=o.ek*0+0
    X=Q@x;Y=Q@y;Z=Q@z; cx=0; sc=n/(ol*2*o.b*.62)
    px=X*sc+n/2; py=n/2-Y*sc; zb=np.full((n,n),-1e9); im=np.full((n,n,3),200,np.uint8); isik=(z*.7+y*.6+x*.35); isik/=np.linalg.norm(isik)
    ang=np.arctan2(o.r@np.cross(o.ek,o.on),o.r@o.on); sa=o.s/.06; ta=ang/(2*np.pi)*20
    for t in F:
        a,b,c=t; x0=int(max(min(px[a],px[b],px[c]),0)); x1=int(min(max(px[a],px[b],px[c])+1,n-1)); y0=int(max(min(py[a],py[b],py[c]),0)); y1=int(min(max(py[a],py[b],py[c])+1,n-1))
        if x1<x0 or y1<y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); de=(py[b]-py[c])*(px[a]-px[c])+(px[c]-px[b])*(py[a]-py[c])
        if abs(de)<1e-9: continue
        l1=((py[b]-py[c])*(gx-px[c])+(px[c]-px[b])*(gy-py[c]))/de; l2=((py[c]-py[a])*(gx-px[c])+(px[a]-px[c])*(gy-py[c]))/de; l3=1-l1-l2; ic=(l1>=-1e-6)&(l2>=-1e-6)&(l3>=-1e-6)
        if not ic.any(): continue
        zz=l1*Z[a]+l2*Z[b]+l3*Z[c]; g=zb[y0:y1+1,x0:x1+1]; ic&=zz>g
        if not ic.any(): continue
        g[ic]=zz[ic]; N=np.cross(Q[b]-Q[a],Q[c]-Q[a]); N/=np.linalg.norm(N)+1e-12
        arka=(N@z)>0
        V=o.N if hasattr(o,'N') else None
        sh=.35+.65*max(abs(N@isik),0)
        tt=np.array([ta[a],ta[b],ta[c]]); 
        if tt.max()-tt.min()>10: tt=np.where(tt<0,tt+20,tt)
        ss=l1*sa[a]+l2*sa[b]+l3*sa[c]; aa=l1*tt[0]+l2*tt[1]+l3*tt[2]
        ch=((np.floor(ss)+np.floor(aa))%2)
        base=np.where(ch[...,None]>0,np.array([225,190,120]),np.array([150,60,50])) if not arka else np.where(ch[...,None]>0,np.array([60,60,90]),np.array([40,40,60]))
        im[y0:y1+1,x0:x1+1][ic]=(base*sh).astype(np.uint8)[ic]
    return im
def pencere(o,F,Q):
    q=(o.kol>.5)&(o.s>-1.1)&(o.s<1.1)&(o.rl<1.1*o.b); return F[q[F].all(1)]
def goruntu(o,Ws,bend):
    sat=[]
    for (U,A,Fo) in Ws:
        Q=o.poz(U,A,Fo,bend); F=pencere(o,o.m.F,Q); t=np.radians(bend)
        ic=o.on*np.cos(t/2)-o.ek*np.sin(t/2)      # iç yan (açıortay)
        orta=(o.ek*np.cos(t/2)+o.on*np.sin(t/2)); yan=o.ax
        sat.append(np.hstack([ciz(o,Q,F,v,u) for v,u in ((yan,ic),(ic+yan*.6,yan),(ic*-1+yan*.4,yan),(-yan+ic*.4,ic))]))
    return Image.fromarray(np.vstack(sat))
