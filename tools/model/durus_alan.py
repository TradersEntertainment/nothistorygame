# Dik duruş biçim alanı (Python eşi; oyundaki: scripts/npc/g_deri_durus.gd). Koordinat: x öne (Spine02'den), y yukarı, z yana (cm)
import numpy as np
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def lerp(a,b,t): return a+(b-a)*t
NK=15; U0,U1=-.5,1.25      # düğüm yükseklikleri (0 kalça, 1 boyun kökü)
KH=np.linspace(U0,U1,NK)
def gv(p,y): yp=p['kalca_y']+.35*(p['boyun_y']-p['kalca_y']); return np.clip((y-yp)/(p['bas_y']-yp),0,1)**1.35      # kafanın geri payı
def dugumler(p):
    """arka, orta, ön x ve bunların öne ötelemesi"""
    xb,xf,db=(np.array(p[k],float) for k in('xb','xf','db')); Y=p['kalca_y']+KH*(p['boyun_y']-p['kalca_y'])
    dc=-p['S']*gv(p,Y); df=lerp(p['C']*ss(.35,.72,KH),dc,ss(.72,1.05,KH))
    xc=lerp((xb+xf)/2,p['boyun_x'],ss(.6,1.,KH)); w=xf-xb; xc=np.clip(xc,xb+.3*w,xb+.75*w); return np.stack([xb,xc,xf,db,dc,df])
class Alan:
    def __init__(s,p): s.p=p; s.K=dugumler(p)
    def govde(s,x,y,z):
        p=s.p; un=(y-p['kalca_y'])/(p['boyun_y']-p['kalca_y']); xb,xc,xf,db,dc,df=[np.interp(un,KH,k) for k in s.K]
        t=np.clip((xc-x)/(xc-xb),0,1); tt=lerp(t,ss(0,1,t),.5); q=np.clip((x-xc)/(xf-xc),0,1); q=lerp(q,ss(0,1,q),.5)
        d=np.where(x<xc,lerp(dc,db,tt),lerp(dc,df,q)); dy=p['U']*ss(.25,1.05,un)
        zs=p['omuz_z']; L=ss(.5*zs,1.*zs,np.abs(z))*ss(p['eklem_y']-14,p['eklem_y']-4,y)*(1-ss(.35,.9,t))
        return d*(1-L),dy*(1-L)
    def __call__(s,P,wb,wk):
        x,y,z=P.T; p=s.p; d,dy=s.govde(x,y,z)
        r=np.hypot(np.maximum(p['eklem_y']-y,0),np.maximum(p['eklem_x']-6-x,0)); k=wk*(1-ss(14,24,r)*(np.abs(z)<p['omuz_z']+22))
        if p['yuk']: k=1-(1-k)*(1-ss(-1.5,2.5,p['yx']-x)*(1-ss(.2,.5,wb)))
        d=d*(1-k); dy=dy*(1-k); c=p['cene_y']; a=np.maximum(wb*ss(c-9,c,y),ss(.3,.6,wb)*ss(c-3,c+6,y))
        un=(y-p['kalca_y'])/(p['boyun_y']-p['kalca_y']); xb,xc=[np.interp(un,KH,k) for k in s.K[:2]]; a=np.maximum(a,p['dv']*ss(0,.2,wb)*ss(c-14,c-4,y)*ss(.45,.8,np.clip((xc-x)/(xc-xb),0,1)))
        return np.stack([lerp(d,-p['S'],a),lerp(dy,p['U'],a),0*d],1)
