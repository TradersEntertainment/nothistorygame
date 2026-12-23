import sys;sys.path.insert(0,'/root/is/w23/semt/hk_ara')
from say import *
# bilinen bugunku yer (enlem, boylam) - bellekten TAHMIN; en yakin sur hatti noktasina oturt
K=[('Balat (Kynegion/Basilike) kapısı',41.0335,28.9478),('Phanarion (Fener) kapısı',41.0306,28.9516),('Petrion kapısı',41.0290,28.9527),('Yeni Ayakapı',41.0283,28.9548),('Ayakapı (Ag. Theodosia)',41.0273,28.9562),('Eis Pegas (Cibali)',41.0247,28.9591),('Platea (Unkapanı)',41.0231,28.9613),('Ayazma',41.0211,28.9626),('Drungaris (Odun)',41.0193,28.9643),('Ag. Ioannes (Zindan)',41.0184,28.9681),('Perama (Balıkpazarı)',41.0180,28.9703),('Hikanatissa',41.0171,28.9720),('Neorion/Horaia (Bahçekapı)',41.0164,28.9742),('Bonus/Eugenios (Yalıköşkü)',41.0157,28.9778)]
L=P['R_HALIC']
def snap(p):
    b=(1e18,None);s=0
    for i in range(len(L)-1):
        ax,ay=L[i];bx,by=L[i+1];dx,dy=bx-ax,by-ay;l=dx*dx+dy*dy
        t=max(0,min(1,((p[0]-ax)*dx+(p[1]-ay)*dy)/l));q=(ax+t*dx,ay+t*dy);d=math.dist(p,q)
        if d<b[0]: b=(d,q,s+t*math.sqrt(l))
        s+=math.sqrt(l)
    return b
for a,la,lo in K:
    e=(lo-28.9802)*84006.1;n=(la-41.0086)*111132
    d,q,s=snap((e,n));print(f"{a}: ham ({e:.0f},{n:.0f}) hatta ({q[0]:.0f},{q[1]:.0f}) sapma {d:.0f} m, dunya ({q[0]*.35:.0f},{-q[1]*.35:.0f}), dogudan boy {s:.0f}")
print('--- koddaki kapilar')
for a,p in {'Balat':(-2592.3,2580.8),'Fener':(-2348,2287.6),'Petrion':(-2324.3,2255.6),'YAyakapi':(-2121.9,2173.1),'Ayakapi':(-1748.3,1793),'Cibali':(-1765,1819.6),'Unkapani':(-1761.2,1813.5),'Odun':(-1497.8,1348.6),'Zindan':(-1220.9,1092.3),'Hikan':(-1009,1071.7),'Neorion':(-768.7,949.1),'Eugenios':(-436.2,847.4)}.items():
    d,q,s=snap(p);print(a,p,'boy %d'%s,'dunya (%d,%d)'%(p[0]*.35,-p[1]*.35))
