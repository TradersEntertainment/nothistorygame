# olc.py <kare dizini> [ad,ad] : doğrusal parlaklık yüzdelikleri + bölge ortalamaları (oyuncu)
import sys, os; from PIL import Image; import numpy as np
D = sys.argv[1]; A = (sys.argv[2] if len(sys.argv) > 2 else "oyuncu,giris,pencere,masa,dolap,geri").split(",")
def lin(p):
    a = np.asarray(Image.open(p).convert("RGB")).astype(float)/255; a = np.where(a <= .04045,a/12.92,((a+.055)/1.055)**2.4); return (a*[.2126,.7152,.0722]).sum(-1)
for k in A:
    p = f"{D}/{k}.png"
    if not os.path.exists(p): continue
    L = lin(p); print(f"{k:8s}", " ".join(f"{v:.3f}" for v in np.percentile(L,(1,5,25,50,75,95,99))))
    if k == "oyuncu":
        B = {"masa üstü":(600,500,1040,548),"sümen":(790,505,905,528),"duvar orta":(640,370,760,430),"duvar köşe":(1130,200,1200,240),"sağ duvar üst":(1240,170,1330,230),"takım":(390,440,520,600),"halı":(560,720,1060,890),"tavan köşe":(320,60,420,95)}
        print("   ", "  ".join(f"{n} {L[b[1]:b[3],b[0]:b[2]].mean():.3f}" for n,b in B.items()))
