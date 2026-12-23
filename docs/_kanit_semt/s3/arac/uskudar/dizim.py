import json,math,sys,numpy as np
from yerlesim import J,F,KIYI,CUR,N,i0,esle,h,hc,ayak
rng=np.random.default_rng(1453)
# parça: x0,x1,z0 (arka),z1 (ön saçak), zd (ön duvar)
P={'ev_13_sira':(-2.57,2.5,-5.03,5.73),'ev_22_dukkan':(-4,4,-5.53,6.41),'ev_31_dukkan':(-3,3,-5.04,5.91),'ev_32_dukkan':(-3,3,-5.03,5.91),'ev_44_sira':(-2.5,2.5,-5.53,6.22),'ev_50_sira':(-3,3,-4.04,4.73),'ev_55_sira':(-2.5,2.5,-4.04,4.82),'ev_56_sira':(-2.5,2.5,-4.04,4.73),'ev_9_sira':(-2,2,-4.54,5.22),'ev_49_firin':(-3,3,-4.04,4.04)}
def dun(x,z,yaw,px,pz):   # yerel → dünya (Godot Y dönüşü)
    a=math.radians(yaw); c,s=math.cos(a),math.sin(a); return np.array([x+px*c+pz*s, z-px*s+pz*c])
def dort(x,z,yaw,k): x0,x1,z0,z1=k; return np.array([dun(x,z,yaw,a,b) for a,b in ((x0,z0),(x1,z0),(x1,z1),(x0,z1))])
def ayri(A,B,pay=0.):
    for Q in (A,B):
        for i in range(4):
            e=Q[(i+1)%4]-Q[i]; n=np.array([-e[1],e[0]])/np.hypot(*e); a=A@n; b=B@n
            if a.max()+pay<=b.min() or b.max()+pay<=a.min(): return True
    return False
def yol_uzak(Q,Y):   # çokgen köşe+kenar örneklerinin yola uzaklığı
    q=np.concatenate([Q+(np.roll(Q,-1,0)-Q)*t for t in (0,.25,.5,.75)]); d=1e9
    for L in Y:
        a,b=L[:-1],L[1:]; ab=b-a; t=np.clip(((q[:,None]-a)*ab).sum(-1)/(ab**2).sum(-1),0,1); d=min(d,np.hypot(*(q[:,None]-(a+ab*t[...,None])).transpose(2,0,1)).min())
    return d
def cizgi(L,ad=3.):
    L=np.array(L,float); o=[]
    for a,b in zip(L[:-1],L[1:]): n=max(1,int(np.hypot(*(b-a))/ad)); o+=[a+(b-a)*t/n for t in range(n)]
    o.append(L[-1]); return np.array([esle(*q)[0] for q in o])
# ---- yollar (köy yereli). Omurga konma noktasının 6 m'lik çevresini doğudan dolanır; patika iskeleden konma düzüne çıkar
YOL_Y=[([(-128,-30),(-80,-22),(-36,-20),(-14,-15.5),(0,-14),(18,-16),(44,-21),(92,-23),(134,-31)],3.2),
 ([(0,-6),(-1,-14),(-6.2,-21),(-7.4,-28),(-4.5,-35),(0,-42),(1,-62),(8,-96),(0,-132),(-10,-168)],2.6),
 ([(-66,-22),(-60,-58),(-74,-98),(-68,-134)],2.2),([(58,-21),(56,-60),(70,-100),(62,-140)],2.2),([(-62,-86),(-30,-84),(4,-88),(34,-80),(62,-86)],2.2),
 ([(4,-122),(36,-124),(66,-126)],1.8),([(-70,-112),(-36,-118),(2,-126)],1.8)]
YOL=[(cizgi(l),e) for l,e in YOL_Y]; YL=[l for l,_ in YOL]
KF=dort(F[0],F[1],0,(-6,6,-6,6))
def daire_uzak(Q,c,r): return yol_uzak(Q,[np.array([c,c+1e-3])])>=r and not icinde(c,Q)
def icinde(p,Q):
    X=lambda a,b:a[0]*b[1]-a[1]*b[0]; s=[X(Q[(i+1)%4]-Q[i],p-Q[i]) for i in range(4)]; return all(v>=0 for v in s) or all(v<=0 for v in s)
def olcum(x,z,yaw,k,pay=0.):
    """ayak izinin arazisi: en alçak, en yüksek (kenarlar 9×9 örnek)"""
    x0,x1,z0,z1=k; g=np.array([dun(x,z,yaw,a,b) for a in np.linspace(x0-pay,x1+pay,7) for b in np.linspace(z0-pay,z1+pay,7)]); v=hc(g[:,0],g[:,1]); return v.min(),v.max()
# ---- çekirdek elle: [parça, x, z, dönüş]
CEK=[['ev_31_dukkan',15.6,-25.4,276],['ev_13_sira',12.6,-36.2,272],['ev_44_sira',12.4,-45.6,272],
 ['ev_32_dukkan',-15.6,-24.4,92],['ev_50_sira',-15.2,-32.2,92],['ev_9_sira',-15.8,-38.6,90],
 ['ev_55_sira',25.6,-25.4,2],['ev_49_firin',32.6,-26.0,4],['ev_56_sira',-27.0,-26.4,358],['ev_50_sira',-34.4,-27.4,357],['ev_55_sira',25.0,-36.0,2]]
ev=[]   # ad, x, z, yaw, cekirdek, köy yereli
def koy(ad,X,Z,d,cek=0,Q=None):
    p,a=esle(X,Z); yaw=(a+d)%360; return [ad,p[0],p[1],yaw,cek,X,Z,d]
def govde(ad): x0,x1,z0,z1=P[ad]; return (x0,x1,z0,z1-.55)
def uygun(e,ES,yp=1.9,pay=.12):
    Q=dort(*e[1:4],P[e[0]]); G=dort(*e[1:4],govde(e[0]))
    if not daire_uzak(Q,F,6.0): return False,'form'
    lo,hi=olcum(*e[1:4],govde(e[0]))
    if lo<1.1: return False,'su'
    if hi-lo>2.75: return False,'dik'
    if yol_uzak(G,YL)<yp: return False,'yol'
    if not ayri(Q,MES,1.0): return False,'mescit'
    for o in ES:
        if abs(o[1]-e[1])+abs(o[2]-e[2])<22 and not ayri(Q,dort(*o[1:4],P[o[0]]),pay): return False,'ev'
    return True,''
mp,ma=esle(-22.5,-64); MES=dort(mp[0],mp[1],ma,(-9.8,10.8,-8.8,11.2)); MESCIT=(mp[0],mp[1],ma)
if __name__=='__main__':
    for c in CEK:
        e=koy(*c,1); ok=uygun(e,ev); print(c,ok,[round(float(q),2) for q in olcum(*e[1:4],govde(e[0]))]); ev.append(e)
    say={}; SIRA=[-1]*len(ev)
    for qi,q in enumerate(J['ev']):
        ad,X,Z,d=q; best=None
        if qi in (24,25): continue
        for r in np.arange(0,9.1,.75):
            for t in (np.arange(0,360,30) if r else [0]):
                for dd in (0,-6,6):
                    e=koy(ad,X+r*math.cos(math.radians(t)),Z+r*math.sin(math.radians(t)),d+dd)
                    if uygun(e,ev)[0]: best=e; break
                if best: break
            if best: break
        if best: ev.append(best); SIRA.append(qi)
        else: say[ad]=say.get(ad,0)+1
    print('konan',len(ev),'dusen',say)
    dik=[(olcum(*e[1:4],govde(e[0]))) for e in ev]; f=np.array([b-a for a,b in dik]); print('arazi farki', np.percentile(f,[0,25,50,75,100]).round(2), '>2,2 m:',(f>2.2).sum())
    json.dump([[e[0],*[round(float(v),3) for v in e[1:4]],e[4],*[round(float(v),2) for v in e[5:]]] for e in ev],open('ev.json','w')); json.dump(SIRA,open('sira.json','w'))
