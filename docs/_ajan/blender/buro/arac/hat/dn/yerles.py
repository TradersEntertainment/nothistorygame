# masa üstünün siluet denemesi: hangi lamba/koltuk yeri dört açıda da ayrı okunuyor
import numpy as np, math, itertools, sys
from PIL import Image, ImageDraw
CAM={'oyuncu':((0,1.62,1.2),(0.1,1.15,4.6),75),'giris':((-.35,1.62,.25),(.5,1.05,4.8),75),'pencere':((-1.6,1.62,1.7),(3,1.35,3.1),75),'masa':((-.35,1.62,3.0),(.15,.8,4.35),62),'dolap':((1.3,1.62,1.6),(-2.9,1.1,3.4),75),'geri':((-1.9,1.62,5.4),(.9,1.0,0),75)}
def pr(c,P):
    o,t,f=CAM[c]; o=np.array(o); z=np.array(t)-o; z=z/np.linalg.norm(z); r=np.cross(z,(0,1,0)); r/=np.linalg.norm(r); u=np.cross(r,z); q=np.asarray(P,float)-o; d=q@z; k=450/math.tan(math.radians(f/2)); return np.stack([800+q@r/d*k,450-q@u/d*k],1),d
def hull(p):
    p=sorted(map(tuple,p)); 
    def yari(p):
        h=[]
        for q in p:
            while len(h)>1 and (h[-1][0]-h[-2][0])*(q[1]-h[-2][1])-(h[-1][1]-h[-2][1])*(q[0]-h[-2][0])<=0: h.pop()
            h.append(q)
        return h
    return yari(p)[:-1]+yari(p[::-1])[:-1]
def kutu(c,b,yer,a=0):
    (x0,x1),(y0,y1),(z0,z1)=b; a=math.radians(a); P=[]
    for x in (x0,x1):
        for y in (y0,y1):
            for z in (z0,z1): P.append((yer[0]+x*math.cos(a)+z*math.sin(a),yer[1]+y,yer[2]-x*math.sin(a)+z*math.cos(a)))
    q,d=pr(c,P); return hull(q),d.mean()
M=0.82
def parca(c,L,K,H):
    lx,lz=L; kx,kz,ka=K; R={}
    R['daktilo']=[kutu(c,b,(.45,M,4.27)) for b in (((-.178,.178),(0,.136),(-.17,.17)),((-.225,.24),(.150,.195),(-.15,-.106)),((-.104,.104),(.18,.41),(-.19,-.15)))]
    R['makine']=[kutu(c,b,(-.62,M,4.66)) for b in (((-.146,.146),(0,.034),(-.106,.106)),((-.118,.118),(.034,.374),(-.086,.086)),((-.05,.05),(.374,.52),(-.05,.05)),((-.21,.03),(.50,.60),(-.03,.03)),((-.215,-.165),(0,.55),(-.03,.03)),((-.24,-.14),(.26,.36),(-.05,-.03)))]
    R['lamba']=[kutu(c,b,(lx,M,lz)) for b in (((-.136,.136),(.262,.332),(-.071,.071)),((-.012,.012),(0,.262),(-.012,.012)),((-.079,.079),(0,.019),(-.079,.079)))]
    R['koltuk']=[kutu(c,b,(kx,0,kz),ka) for b in (((-.25,.25),(1.0,1.08),(.28,.33)),((-.25,-.21),(.47,1.03),(.2,.31)),((.21,.25),(.47,1.03),(.2,.31)),((-.15,.15),(.47,1.03),(.24,.29)),((-.28,-.24),(.70,.74),(-.2,.25)),((.24,.28),(.70,.74),(-.2,.25)))]
    R['hokka']=[kutu(c,((-.095,.095),(0,.08),(-.046,.046)),(H[0],M,H[1]))]
    R['sepet']=[kutu(c,((-.132,.132),(0,.16),(-.176,.176)),(-.885,M,3.985))]
    R['fincan']=[kutu(c,((-.068,.068),(0,.065),(-.068,.068)),(.10,M,3.92))]
    return R
def maske(ps,sis=0):
    im=Image.new('L',(800,450)); d=ImageDraw.Draw(im); [d.polygon([(x/2,y/2) for x,y in p],fill=255) for p,_ in ps]
    if sis: from PIL import ImageFilter; im=im.filter(ImageFilter.MaxFilter(sis*2+1))
    return np.asarray(im)>0
import functools
@functools.lru_cache(None)
def mk(c,ad,deg,sis):
    L,K,H=(0.,4.6),(0,5.18,0),(-.27,4.665)
    if ad=='lamba': L=deg
    if ad=='koltuk': K=deg
    if ad=='hokka': H=deg
    return maske(parca(c,L,K,H)[ad],sis)
def puan(L,K,H,yaz=False):
    T=0; Y={}
    for c in ('oyuncu','giris','pencere','masa','dolap','geri'):
        G={'lamba':L,'koltuk':K,'hokka':H}; la=mk(c,'lamba',L,0); s=la.sum()+1e-6
        for k in ('daktilo','makine','koltuk','hokka','sepet'):
            m=mk(c,k,G.get(k),3); o=(la&m).sum()/s; w={'koltuk':.8,'makine':1.2,'daktilo':1.0}.get(k,.3); T+=o*w; 
            if yaz and o>.01: Y[c+':'+k]=round(float(o),2)
        h=mk(c,'hokka',H,0); T+=sum((h&mk(c,k,G.get(k),3)).sum()/(h.sum()+1e-6)*.15 for k in ('koltuk','makine'))
    return T,Y
if __name__=='__main__':
    S=[]
    for lx in np.arange(-.34,.13,.04):
        for lz in (4.42,4.52,4.60,4.68):
            for K in ((0,5.18,0),(.42,5.15,0),(.42,5.15,-30),(.62,5.15,-30),(.3,5.2,-35),(-.35,5.2,25)):
                for H in ((-.27,4.665),(.14,4.68)):
                    if abs(lx-H[0])<.19 and abs(lz-H[1])<.14: continue
                    S.append((puan((round(float(lx),2),lz),K,H)[0],(round(float(lx),2),lz),K,H))
    S.sort(key=lambda s:s[0]); 
    for s in S[:14]: print(round(s[0],2),s[1:],puan(*s[1:],yaz=True)[1])
    print('şimdi',puan((.08,4.6),(0,5.18,0),(-.27,4.665),True)); print('önceki',puan((-.27,4.6),(0,5.18,0),(.08,4.665),True))
