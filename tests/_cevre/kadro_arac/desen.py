"""desen.py : 15. yy Osmanli kumas desenleri, isaretli uzaklikla (SDF) cizilir; keskinlik piksele gore ayarlanir.
Her islev (u,v) birim karoda (veya bant boyunca) altin payi 0..1 ve kabartma (egim) dondurur."""
import numpy as np
SM=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def daire(x,y,r): return np.hypot(x,y)-r
def elips(x,y,a,b,t=0):
    c,s=np.cos(t),np.sin(t); X,Y=x*c+y*s,-x*s+y*c; k=np.hypot(X/a,Y/b); return (k-1)*np.hypot(X,Y)/np.maximum(k,1e-6)*1.0
def damla(x,y,b,g,t=0):
    """sivri damla (rumi yaprak): kokten (0,0) t yonune b boy, g yari en"""
    c,s=np.cos(t),np.sin(t); X,Y=x*c+y*s,-x*s+y*c; q=np.clip(X/b,0,1); w=g*np.sin(np.pi*q**.62)**.9; return np.where((X<0)|(X>b),np.hypot(np.minimum(X,b-X),Y),np.abs(Y)-w)
def bir(*a): return np.minimum.reduce(a)
def cintemani(u,v):
    """uc benek + iki kaplan postu cizgisi; karo -.5..5. Donus: (altin sdf, krem sdf)"""
    A=9.;B=9.;s=[]
    for cx,cy in ((-.200,.035),(.200,.035),(0,.330)):
        x,y=u-cx,v-cy; d=daire(x,y,.158); ic=daire(x,y+.034,.098); g=np.maximum(d,-ic); A=np.minimum(A,g); B=np.minimum(B,daire(x,y+.048,.052))
    for cy,w in ((-.215,.40),(-.375,.40)):
        q=u/w; o=.050*np.sin(q*np.pi*1.35); th=.050*np.clip(1-np.abs(q)**2.6,0,1)**.8; A=np.minimum(A,np.where(np.abs(q)<1,(np.abs(v-cy-o)-th)*.92,np.hypot((np.abs(q)-1)*w,v-cy-o)))
    return A,B
def rumi_bant(u,v):
    """bant: u boy (periyot 1), v en -1..1 : kalin kivrim dal, her kavisin icinde iri rumi yaprak ve gonca"""
    p=2*np.pi*u; A=np.abs(v-.62*np.sin(p))/np.sqrt(1+(.62*2*np.pi*np.cos(p)*.36)**2)-.085; f=u-np.floor(u)
    for c,s in ((.25,1),(.75,-1)):
        x=((f-c+.5)%1-.5)*2.7; y=v*s      # kavisin icine bakan yaprak
        A=bir(A,damla(x,y-.42,1.18,.27,-np.pi/2),damla(x-.05,y-.18,.72,.15,-np.pi/2+1.05),damla(x+.05,y-.18,.72,.15,-np.pi/2-1.05))
        A=np.maximum(A,-(damla(x,y-.10,.62,.095,-np.pi/2)))
    return A
def rozet(x,y,r,n=8):
    a=np.arctan2(y,x); q=np.hypot(x,y); k=r*(.78+.22*np.cos(n*a)); return np.maximum(q-k,-(np.abs(q-r*.36)-r*.055))
def palmet(x,y,h):
    """tepelik: kemer icinde lale bicimli gonca, taban (0,0), boy h; yanlarda kivrik iki yaprak"""
    x,y=np.abs(x/h),y/h; A=damla(x,y-.20,.74,.17,np.pi/2); A=np.maximum(A,-damla(x,y-.30,.44,.07,np.pi/2))
    c=np.maximum(np.abs(daire(x-.27,y-.40,.17))-.050,-(x-.17)); A=bir(A,c,daire(x-.17,y-.50,.075)); return bir(A,elips(x,y-.13,.15,.065),np.maximum(np.abs(y-.02)-.022,x-.36))*h
def ogive(u,v,k=.055):
    """sivri kemerli ag (karo 1x1, yarim kaydirma): cizgiye uzaklik"""
    a=np.abs(np.abs((u%1)-.5)-(.25+.25*np.cos(2*np.pi*v))); b=np.abs(np.abs((u%1)-.5)-(.25-.25*np.cos(2*np.pi*v)))*1e0; return a/np.sqrt(1+(np.pi*.5*np.sin(2*np.pi*v))**2)-k
