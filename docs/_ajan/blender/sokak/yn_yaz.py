# yn_yaz.py <garaj.png> <ucp.png> <ucn.png> <hedef klasör> : deneme sahnesinden çekilen üç görüntüyü yansıma dokusuna çevirir
#   yn_garaj.webp: tamirhanenin önü (x ±2,6 m, y 0-3,3 m; kepenk, çerçeve, tabela, içerisi) · yn_uc.webp: sokağın iki ucu yan yana (sol +x, sağ -x), 36°, 16° yukarı
#   sRGB → doğrusal, süzgeç açılımı (yaklaşık), isik_guc'e bölünür, (v/4)^(1/3)
import sys, os, numpy as np; from PIL import Image, ImageFilter
G, P, N, H = sys.argv[1:5]
def ac(im): a = np.asarray(im.convert("RGB")).astype(np.float32)/255; a = np.where(a <= 0.04045,a/12.92,((a+0.055)/1.055)**2.4); return a*(0.80+1.1*a.max(-1,keepdims=True)**2)
def yaz(a,ad): Image.fromarray((np.clip(a/4,0,1)**(1/3)*255+0.5).astype(np.uint8)).save(H.rstrip("/")+"/"+ad,quality=90,method=4); print(ad,a.shape,a.max((0,1)).round(2),a.mean((0,1)).round(3))
g = ac(Image.open(G).crop((150,75,1450,900))); h, w = g.shape[:2]; X = (np.arange(w)+.5)/w*5.2-2.6; Y = 3.3*(1-(np.arange(h)+.5)/h); ic = ((np.abs(X)[None] < 2.13)&(Y[:,None] < 1.62)).astype(np.float32)[...,None]
yaz(g*(0.95-0.15*ic),"yn_garaj.webp")
if len(sys.argv) > 5:      # içerinin dik izdüşümü (ic_kare.gd): x ±3,02, y -0,05..3,35; tavanın üstü ve döşemenin altı en yakın satırla dolar
    i_ = ac(Image.open(sys.argv[5])); i_[:44] = i_[44:46].mean(0)*0.7; i_[884:] = i_[880:883].mean(0); l_ = i_@np.float32([.3,.59,.11]); i_ = i_*0.72+l_[...,None]*0.28; yaz(i_*0.92*np.float32([0.70,1.0,0.95]),"yn_ic.webp")
yaz(np.concatenate([ac(Image.open(q).crop((350,0,1250,900)).resize((640,640),Image.LANCZOS)) for q in (P,N)],1)/2.6*1.15,"yn_uc.webp")

for ad,ku in (("yolcu",0.85),("oto",0.80)):      # saydam zeminli kareler (yolcu_kare.gd, oto_kare.gd): renk kenardan dışarı taşırılır, mip'te kararmaz
    p = "/".join(G.split("/")[:-1])+"/"+ad+".png"
    if os.path.exists(p):
        q = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32)/255; al = q[...,3:4]; c = ac(Image.fromarray((np.clip(np.where(al > 0.02,q[...,:3],0),0,1)*255+0.5).astype(np.uint8)))
        from scipy import ndimage as nd
        w = (al > 0.5).astype(np.float32); ix = nd.distance_transform_edt(w[...,0] < 0.5,return_distances=False,return_indices=True); c = np.where(w > 0,c,c[ix[0],ix[1]])
        Image.fromarray(np.dstack([(np.clip(c*ku/4,0,1)**(1/3)*255+0.5).astype(np.uint8),(al*255+0.5).astype(np.uint8)]),"RGBA").save(H.rstrip("/")+"/yn_"+ad+".webp",quality=90,method=4); print("yn_"+ad,q.shape,"dolu %.2f"%float(al.mean()))
