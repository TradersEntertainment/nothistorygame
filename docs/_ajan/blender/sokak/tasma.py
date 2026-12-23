# tasma.py : dükkân vitrinlerinden kaldırıma ve yola taşan ışık, zemin ışık haritasına eklenir (dikdörtgen alan ışığının yatay yüzdeki ışınımı). modül olarak: ekle(A) A: 480×3072×3 (z 2,9..17,9; x -48..48)
import numpy as np
# x0, x1, y0, y1, yaka (+1: z 17,42'den -z'ye bakar; -1: z 3,28'den +z'ye), renk, güç
DUK = ((-5.05,-2.55,0.55,2.55,1,(1.0,0.74,0.44),2.6),(12.8,17.4,0.5,2.6,1,(0.80,0.92,1.0),1.9),(4.8,8.2,0.5,2.5,-1,(1.0,0.60,0.26),0.95),(-13.2,-10.6,0.6,2.5,1,(1.0,0.58,0.24),0.9),(8.35,8.95,2.45,2.62,1,(1.0,0.66,0.32),9.))
def ekle(A, k=1.0):
    H, W = A.shape[:2]; x = -48+96*(np.arange(W)+.5)/W; z = 2.9+15*(np.arange(H)+.5)/H; Z, X = np.meshgrid(z,x,indexing='ij'); T = np.zeros_like(A)
    for x0,x1,y0,y1,yk,r,g in DUK:
        z0 = 17.42 if yk > 0 else 3.28; D = np.maximum((z0-Z) if yk > 0 else (Z-z0),0.02); yer = np.where((Z > 4.9)&(Z < 15.),-0.15,0.); e = np.zeros_like(X); n = 7
        for i in range(n):
            for j in range(4):      # küçük parçaların toplamı: E = L cosθs cosθe dA / d²
                sx = x0+(x1-x0)*(i+.5)/n; sy = y0+(y1-y0)*(j+.5)/4-yer; dx = X-sx; d2 = dx*dx+D*D+sy*sy; e += sy*D/(d2*d2)*((x1-x0)*(y1-y0)/(n*4))
        T += (e*g/np.pi*(D > 0.021))[...,None]*np.array(r,np.float32)
    return A+T*k
if __name__ == "__main__":
    from PIL import Image
    a = (np.asarray(Image.open("/home/user/nothistorygame/assets/models/g/mekan_b1/sokak/is_zemin.webp").convert("RGB")).astype(np.float32)/255)**3; b = ekle(a); Image.fromarray((np.clip(b,0,1)**(1/3)*255+.5).astype(np.uint8)).save(__import__("sys").argv[1]); i = int((14.2-2.9)/15*480); j = int((-3.8+48)/96*3072); print(a.shape,"bakkal önü yol",a[i,j],b[i,j])
