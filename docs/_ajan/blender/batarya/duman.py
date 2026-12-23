# duman.py : uzak ocak ve top dumanı için dört yumuşak öbek (2×2, 256'lık); gürültüden kurulur. Beyaz + alfa, ışık üstten
import numpy as np, sys
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
rs = np.random.RandomState(1453); n = 256
def fbm(ok=5, ilk=4):
    a = np.zeros((n,n)); g = 1.; t = 0
    for i in range(ok): k = ilk*2**i; q = rs.rand(k+3,k+3); z = zoom(q,n/k+0.01,order=3)[:n,:n]; a += z*g; t += g; g *= 0.55
    a /= t; return (a-a.min())/(a.max()-a.min())
T = np.zeros((2*n,2*n,4)); y,x = np.mgrid[0:n,0:n]/n*2-1
for i in range(4):
    w1,w2,w3 = fbm(5,3),fbm(5,3),fbm(6,5); r = np.hypot(x*1.05+(w1-0.5)*0.75,y*1.05+(w2-0.5)*0.75); d = np.clip(1-r/0.80,0,1)**0.85*(0.55+0.9*w3); d *= np.clip((1-np.hypot(x,y))/0.22,0,1); d = np.clip((d-0.10)/0.75,0,1)
    g = np.gradient(gaussian_filter(d,5))[0]; isik = np.clip(0.86+g*9+0.16*(w3-0.5),0.55,1.); a = np.clip(d*1.15,0,1)**1.1
    T[(i//2)*n:(i//2+1)*n,(i%2)*n:(i%2+1)*n] = np.dstack([isik,isik,isik,a])
Image.fromarray((T*255).astype(np.uint8),"RGBA").save(sys.argv[1],lossless=True,quality=80); print("DUMAN")
