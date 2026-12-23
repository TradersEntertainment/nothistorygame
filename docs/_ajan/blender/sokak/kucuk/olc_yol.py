# olc_yol.py <klasör> : yolun karanlık yerlerinde doğrusal ortanca + karenin yüzdelikleri
import sys,os; from PIL import Image; import numpy as np
def lin(a): a=a/255.; return np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4)
B={"ac_a":{"sağ alt":(1100,760,1600,900),"orta sağ":(1000,640,1150,740),"sol":(0,620,220,760),"alt orta":(850,800,1250,900)},"karsi":{"orta":(700,720,1250,800),"sağ alt":(1100,800,1350,900),"sol":(0,740,330,860)},"cadde":{"sağ alt":(1100,700,1600,900),"sol alt":(150,760,600,900)},"sokak":{"karo":(300,640,1200,760)}}
for k in ("sokak","ac_a","ac_b","cadde","karsi"):
    y=[sys.argv[1]+"/"+k+u for u in (".png",".jpg") if os.path.exists(sys.argv[1]+"/"+k+u)]
    if not y: continue
    im=Image.open(y[0]).convert("RGB"); g=np.asarray(im.convert("L")); a=lin(np.asarray(im).astype(float))@[.2126,.7152,.0722]
    print(k,"p5 %d ortanca %d p95 %d |"%tuple(np.percentile(g,(5,50,95)))," ".join("%s %.4f"%(ad,np.median(a[q[1]:q[3],q[0]:q[2]])) for ad,q in B.get(k,{}).items()))
