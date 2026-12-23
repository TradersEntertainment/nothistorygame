# desen4.py : duvar kâğıdı deseni (tek karo 0,42 x 0,70 m, gri örtü) — kendi çizimimiz: dalgalı kafes içinde palmet
import numpy as np
from PIL import Image, ImageFilter
W_,H_ = 0.42,0.70; S = 2400; w,h = int(S*W_),int(S*H_); X,Y = np.meshgrid((np.arange(w)+0.5)/S,(np.arange(h)+0.5)/S); M = np.zeros((h,w),np.float32)
def sar(d): return (d+W_/2)%W_-W_/2
def boya(m): np.maximum(M,m.astype(np.float32),out=M)
# kafes: iki aynalı dalga; göz merkezi (0,H/2) ve (W/2,0)
for s in (-1,1):
    xc = s*(W_/4+W_/4*np.cos(2*np.pi*(Y-H_/2)/H_)*0.92); eg = np.abs(W_/4*0.92*2*np.pi/H_*np.sin(2*np.pi*(Y-H_/2)/H_)); d = np.abs(sar(X-xc))/np.sqrt(1+eg**2); boya(d < 0.0070); boya(np.abs(d-0.0150) < 0.0022)
def yaprak(cx,cy,a,L,en):      # dibi ince, ucu yuvarlak palmet dilimi
    for ox in (-W_,0,W_):
        for oy in (-H_,0,H_):
            u = X-cx-ox; v = Y-cy-oy; t = u*np.sin(a)+v*np.cos(a); q = u*np.cos(a)-v*np.sin(a); r = en; tc = L-r; ko = np.where(t < tc,np.clip(t/tc,0,1)**0.85*r,np.sqrt(np.clip(r*r-(t-tc)**2,0,None))); boya((t > 0.016)&(t < L)&(np.abs(q) < ko)&(np.abs(q) > np.where((t < tc)&(t > 0.045),0.0020,0)))
def daire(cx,cy,r):
    for ox in (-W_,0,W_):
        for oy in (-H_,0,H_): boya(np.hypot(X-cx-ox,Y-cy-oy) < r)
for cx,cy in ((0,H_/2),(W_/2,0)):
    for n in range(-3,4): yaprak(cx,cy-0.060,n*0.455,0.150-0.011*abs(n),0.0205-0.0012*abs(n))
    daire(cx,cy-0.060,0.0125)
    for s in (-1,1):      # dipte iki kıvrım
        for ox in (-W_,0,W_):
            for oy in (-H_,0,H_): r = np.hypot(X-cx-ox-s*0.034,Y-cy-oy+0.092); aci = np.arctan2(Y-cy-oy+0.092,s*(X-cx-ox-s*0.034)); boya((np.abs(r-0.026) < 0.0048)&((aci < 1.2)|(aci > 2.6))); boya(np.hypot(X-cx-ox-s*0.034,Y-cy-oy+0.092) < 0.0085)
    daire(cx,cy-0.128,0.0085); daire(cx,cy-0.158,0.0055)
Image.fromarray((M[::-1]*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2)).resize((w//2,h//2),Image.LANCZOS).save("/root/is/blender/buro/duvark.png"); print("DESEN4",w//2,h//2,round(float(M.mean()),3))

from PIL import ImageDraw, ImageFont
FN = lambda b: ImageFont.truetype("/home/user/nothistorygame/assets/fonts/title.ttf", b)
im = Image.new("RGB",(960,420),(234,220,184)); d = ImageDraw.Draw(im); d.rectangle([16,16,943,403],outline=(36,84,72),width=9); d.rectangle([34,34,925,385],outline=(36,84,72),width=3); d.text((480,150),"ODA 12",font=FN(150),fill=(44,32,26),anchor="mm"); d.text((480,292),"KAYIP SAATLER",font=FN(86),fill=(150,34,34),anchor="mm"); im.save("/root/is/blender/buro/d/p_oda.png")
