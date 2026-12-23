"""katmanları yandan vuran sıcak ışıkla göster: python3 doku_bak.py <dizin> <çıktı.jpg> [katman…] (hızlı göz kontrolü)"""
import sys, numpy as np
from PIL import Image
from doku import KATMAN
d, c = sys.argv[1:3]; ks = sys.argv[3:] or KATMAN[:9]; L = np.array([-0.72, 0.42, 0.55]); L /= np.linalg.norm(L); S = 640; ims = []
for k in ks:
    a = (np.asarray(Image.open(f"{d}/{k}_renk.png"), np.float32)/255)**2.2; q = np.asarray(Image.open(f"{d}/{k}_nrk.png"), np.float32)/255; n = q[..., :2]*2-1; z = np.sqrt(np.clip(1-(n**2).sum(-1), 0, 1))
    l = np.clip(n[..., 0]*L[0]+n[..., 1]*L[1]+z*L[2], 0, 1); H = L+np.array([0, 0, 1]); H /= np.linalg.norm(H); nh = np.clip(n[..., 0]*H[0]+n[..., 1]*H[1]+z*H[2], 0, 1); r = q[..., 2]; sp = nh**(2/np.maximum(r**4, 1e-3))*0.03/np.maximum(r**2, .05)
    im = (a*(l[..., None]*2.4+0.35*q[..., 3:4])+sp[..., None])*np.array([1., .93, .82]); im = np.clip(im, 0, 1)**(1/2.2)*255; ims.append(Image.fromarray(im.astype(np.uint8)).resize((S, S), Image.LANCZOS))
n = min(3, len(ims)); W = Image.new("RGB", (S*n, S*((len(ims)+n-1)//n)))
for i, im in enumerate(ims): W.paste(im, (S*(i % n), S*(i//n)))
W.save(c, quality=88)
