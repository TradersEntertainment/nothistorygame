# tasma.py : dükkân vitrinlerinden kaldırıma ve yola taşan ışık, zemin ışık haritasına eklenir (dikdörtgen alan ışığının yatay yüzdeki ışınımı). modül olarak: ekle(A) A: 480×3072×3 (z 2,9..17,9; x -48..48)
import numpy as np
# x0, x1, y0, y1, yaka (+1: z 17,42'den -z'ye bakar; -1: z 3,28'den +z'ye), renk, güç
DUK = ((-5.05,-2.55,0.55,2.55,1,(1.0,0.60,0.29),7.0),(12.8,17.4,0.5,2.6,1,(0.74,0.92,1.0),3.6),(11.75,12.15,3.05,3.65,1,(0.10,1.0,0.36),3.0),(4.8,8.2,0.5,2.5,-1,(1.0,0.62,0.29),3.4),(-13.2,-10.6,0.6,2.5,1,(1.0,0.58,0.24),0.9),(8.35,8.95,2.45,2.62,1,(1.0,0.66,0.32),9.))
# ışığın önünü kesen araba (kırmızı: burnu -x'e bakar): x0, x1, z0, z1, üst kot. Kaput alçak, kabin yüksek
ENGEL = ((2.85,4.15,5.22,6.74,0.80),(4.15,6.55,5.30,6.66,1.24),(6.55,7.10,5.22,6.74,0.86))
# küçük tekerleklerin altındaki temas gölgesi (haritanın çözünürlüğünde kayboluyor): x, z, yarı boylar, koyuluk
TEMAS = ((-5.55,3.62,0.24,0.10,0.62),(-4.48,3.56,0.24,0.10,0.62),(-5.02,3.59,0.75,0.20,0.34))
def acik(X,Z,yer,sx,sy,sz):
    """parçadan zemine giden doğru arabanın kutularına girmiyorsa 1"""
    t = np.ones_like(X); dx, dz, dy = X-sx, Z-sz, yer-sy
    for x0,x1,z0,z1,h in ENGEL:
        a = np.full_like(X,0.); b = np.full_like(X,1.)
        for d,s,p,q in ((dx,sx,x0,x1),(dz,sz,z0,z1),(dy,sy,-9.,h-0.15)):
            d = np.where(np.abs(d) < 1e-6,1e-6,d); u, v = (p-s)/d, (q-s)/d; a = np.maximum(a,np.minimum(u,v)); b = np.minimum(b,np.maximum(u,v))
        t *= (a >= b)
    return t
import json as _j
LAMBA = _j.load(open("/home/user/nothistorygame/assets/models/g/mekan_b1/sokak/sokak2.json"))["lamba"]
def ekle(A, k=1.0):
    H, W = A.shape[:2]; x = -48+96*(np.arange(W)+.5)/W; z = 2.9+15*(np.arange(H)+.5)/H; Z, X = np.meshgrid(z,x,indexing='ij'); T = np.zeros_like(A)
    for x0,x1,y0,y1,yk,r,g in DUK:
        z0 = 17.42 if yk > 0 else 3.28; D = np.maximum((z0-Z) if yk > 0 else (Z-z0),0.02); yer = np.where((Z > 4.9)&(Z < 15.),-0.15,0.); e = np.zeros_like(X); n = 7 if yk > 0 else 14
        for i in range(n):
            for j in range(4):      # küçük parçaların toplamı: E = L cosθs cosθe dA / d²
                sx = x0+(x1-x0)*(i+.5)/n; sy = y0+(y1-y0)*(j+.5)/4-yer; dx = X-sx; d2 = dx*dx+D*D+sy*sy; o = acik(X,Z,yer,sx,sy+yer,z0) if yk < 0 else 1.; e += o*sy*D/(d2*d2)*((x1-x0)*(y1-y0)/(n*4))
        T += (e*g/np.pi*(D > 0.021))[...,None]*np.array(r,np.float32)
    from scipy import ndimage as nd
    T = nd.gaussian_filter(T,(3.,4.,0))      # araba gölgesinin kenarı bıçak gibi olmasın
    A = A+T*k
    for x,_,z in LAMBA:      # lambanın yere düşen ışık halkası: içi parlak, kenarı yumuşak ama okunur, dışı bir parça kısık
        d = np.hypot(X-x,(Z-z)*1.08); A = A*(1+0.75*np.exp(-(d/2.5)**4)-0.14*np.exp(-((d-4.4)/1.3)**2))[...,None]
    for x,z,rx,rz,g in TEMAS: A = A*(1-g*np.exp(-(((X-x)/rx)**2+((Z-z)/rz)**2)**1.4))[...,None]
    return A
if __name__ == "__main__":
    from PIL import Image
    a = (np.asarray(Image.open("/home/user/nothistorygame/assets/models/g/mekan_b1/sokak/is_zemin.webp").convert("RGB")).astype(np.float32)/255)**3; b = ekle(a); Image.fromarray((np.clip(b,0,1)**(1/3)*255+.5).astype(np.uint8)).save(__import__("sys").argv[1]); i = int((14.2-2.9)/15*480); j = int((-3.8+48)/96*3072); print(a.shape,"bakkal önü yol",a[i,j],b[i,j])
