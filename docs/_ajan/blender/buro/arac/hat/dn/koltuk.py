import sys; sys.path.insert(0,'/root/is/dn'); from yerles import *
import numpy as np
L=(-.14,4.68); H=(.14,4.68); S=[]
def alan(ps):      # kadraj dışını da say: kesik görünme oranı
    im=Image.new('L',(1600,1000)); d=ImageDraw.Draw(im); [d.polygon([(x/2+400,y/2+275) for x,y in p],fill=255) for p,_ in ps]; a=np.asarray(im)>0; return a.sum(), a[275:725,400:1200].sum()
for kx in (.62,.7,.8,.9,1.0,1.1):
    for kz in (5.15,5.25,5.35):
        for ka in (-35,-20,0,20,35):
            K=(kx,kz,ka); T=0; Y={}
            for c in ('oyuncu','giris','pencere','masa','dolap','geri'):
                R=parca(c,L,K,H); k=maske(R['koltuk'],3); la=maske(R['lamba']); da=maske(R['daktilo'])
                a,b=alan(R['koltuk']) if all(d>0.2 for _,d in R['koltuk']) else (1,0); kes=min(b/a,1-b/a)*2 if a>0 else 0      # tam içeride ya da tam dışarıda iyi
                o=(la&k).sum()/la.sum(); q=(k&da).sum()/(k.sum()+1e-6) if b>50 else 0
                T+=o+q*.45+kes*(.8 if b/a>.03 else 0); Y[c]=(round(float(o),2),round(float(q),2),round(float(b/a),2))
            S.append((T,K,Y))
S.sort(key=lambda s:s[0])
for s in S[:7]: print(round(s[0],2),s[1],s[2])
print([ (round(s[0],2),s[2]) for s in S if s[1]==(.62,5.15,-35)])
