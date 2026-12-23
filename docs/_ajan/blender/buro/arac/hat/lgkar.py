# lgkar.py çıkış.png kamera ad=agirlik.json ... : grup geçişlerini karıştır, oyunun ton eğrisiyle (Filmic + kontrast + ton) göster
import sys, json, numpy as np, OpenEXR as X; from PIL import Image; from scipy.ndimage import gaussian_filter, median_filter
k=sys.argv[2]; f=X.File(f"/root/is/lg/{k}.exr"); G={}
for p in f.parts:
    n=list(p.channels.keys())[0]
    if "Combined_" in n: G[n.split("Combined_")[1]]=np.nan_to_num(p.channels[n].pixels[...,:3].astype(np.float32))
def ton(L):
    L=L*1.0; F=lambda x:(x*(x*0.88+0.06)+0.002)/(x*(x*0.88+0.6)+0.06)-0.0333333
    y=np.clip(F(L)/0.578355,0,1); s=np.where(y<=.0031308,y*12.92,1.055*np.maximum(y,1e-9)**(1/2.4)-.055)
    s=(s-0.5)*1.05+0.5; g=(s*[.3333]*3).sum(-1,keepdims=True); s=g+(s-g)*0.96; return np.clip(s,0,1)
I=[]
for q in sys.argv[3:]:
    a,w=q.split("="); W=json.load(open(w)); L=sum(v*np.array(W.get(g,1.0),np.float32)*(2.0 if g=="sarkit" else 1.0) for g,v in G.items()); L=np.minimum(L,8.)
    L=median_filter(L,(3,3,1)); s=ton(L); Y=(np.where(s<=.04045,s/12.92,((s+.055)/1.055)**2.4)*[.2126,.7152,.0722]).sum(-1); print(a," ".join(f"{v:.3f}" for v in np.percentile(Y,(1,5,25,50,75,95,99)))); I.append((s*255).astype(np.uint8))
Image.fromarray(np.concatenate(I,1) if len(I)<=2 else np.concatenate([np.concatenate(I[:2],1),np.concatenate((I[2:]+[I[-1]*0])[:2],1)],0)).save(sys.argv[1])
if "-g" in sys.argv: pass
