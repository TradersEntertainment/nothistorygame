# paket3.py <hedef klasör> [ad,ad] : out/ → oyunun içe aktaracağı dosyalar (+ .import). paket.py'nin garaj sürümü: is3 katmanı, İngilizce baskı,
#   yarım EXR'de gereksiz mantis bitleri kırpılır (göz görmez, ZIP yarıya iner), kapi → kanat (yedi dilim)
import sys, os, glob, re; sys.path[0:0] = ['/root/is/blender']
import numpy as np, bpy
from PIL import Image
from PIL import ImageFile; ImageFile.MAXBLOCK = 1 << 26      # optimize=True büyük dokuda tampona sığmayınca "broken data stream" veriyordu
sys.path.insert(0,'/root/is/blender/garaj'); import ince
AYRI = {'esya_sol','esya_sag','duvar_on','panel','makine','halka0','halka1','halka2'}; INCE = {'esya_sol','esya_sag','duvar_on','panel','makine','altcita'}      # ışıyanı ayrılan / ince yüzü yatıştırılan öbekler
src = open('/home/user/nothistorygame/docs/_ajan/blender/paket.py').read().rsplit("\nmain()",1)[0]; P = {}; exec(compile(src,"paket","exec"),P); DOKU, SAHNE, imp, glb = P["DOKU"], P["SAHNE"], P["imp"], P["glb"]
Image.MAX_IMAGE_PIXELS = None; K = "/root/is/blender/garaj/out/"; H = sys.argv[1].rstrip("/")+"/"; AD = sys.argv[2].split(",") if len(sys.argv) > 2 else None; os.makedirs(H,exist_ok=True)
def oku(k):
    im = bpy.data.images.load(k,check_existing=False); w,e = im.size; a = np.empty(w*e*4,np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return np.clip(np.nan_to_num(a.reshape(e,w,4)),0.,6e4)
def exr(a, h, bit=5, tab=0.0005):
    """yarım EXR, PIZ. 0,016'nın altı 0,0005'lik basamağa yuvarlanır (dolgu ışığının onda biri): simsiyah yerdeki gürültü dosyanın üçte biriydi"""
    e,w = a.shape[:2]; a = a.reshape(-1,4).copy(); kc = a[:,:3] < tab*32; a[:,:3] = np.where(kc,np.round(a[:,:3]/tab)*tab,a[:,:3]); hf = a[:,:3].astype(np.float16).view(np.uint16); s = 10-bit
    hf = (np.minimum(hf.astype(np.uint32)+(1 << (s-1)),0x7bff) & np.uint32(0xffff ^ ((1 << s)-1))).astype(np.uint16); a[:,:3] = hf.view(np.float16); a[:,3] = 1.
    sc = bpy.context.scene; st = sc.render.image_settings
    if hasattr(st,"media_type"): st.media_type = "IMAGE"
    st.file_format = "OPEN_EXR"; st.color_depth = "16"; st.color_mode = "RGB"; st.exr_codec = "PIZ"; sc.view_settings.view_transform = "Raw"
    o = bpy.data.images.new("t",w,e,float_buffer=True); o.pixels.foreach_set(a.ravel()); o.save_render(h,scene=sc); d = bpy.data.images.load(h,check_existing=False); c = np.empty(w*e*4,np.float32); d.pixels.foreach_get(c); f = float(np.abs(c.reshape(-1,4)[:,:3]-a[:,:3]).max()); assert f < 0.02*max(1,a[:,:3].max()), (h,f); [bpy.data.images.remove(i) for i in (o,d)]
def kucult(h):
    """NORMAL → 16 bit normalize, UV → 16 bit normalize (göz fark etmez; Godot içe aktarırken zaten sıkıştırır)"""
    import json, struct
    b = open(h,"rb").read(); n = struct.unpack("<I",b[12:16])[0]; j = json.loads(b[20:20+n]); B = b[20+n+8:]; hed = {}
    for m in j["meshes"]:
        for p in m["primitives"]:
            for ad,tip in (("NORMAL",5122),("TEXCOORD_0",5123)):
                if ad in p["attributes"]: hed[p["attributes"][ad]] = tip
    g = bytearray(); bv = []
    for i,c in enumerate(j["accessors"]):
        q = j["bufferViews"][c["bufferView"]]; o = q.get("byteOffset",0)+c.get("byteOffset",0); k = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}[c["type"]]; dt = {5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}[c["componentType"]]; assert "byteStride" not in q; A = np.frombuffer(B,dt,c["count"]*k,o); yeni = {x:y for x,y in q.items() if x in ("buffer","target")}
        if i in hed and dt is np.float32:
            A = A.reshape(-1,k)
            if hed[i] == 5122: A = A/np.maximum(np.linalg.norm(A,axis=1,keepdims=True),1e-9); Q = np.zeros((len(A),4),np.int16); Q[:,:3] = np.round(A*32767); yeni["byteStride"] = 8
            elif A.min() >= 0 and A.max() <= 1: Q = np.round(A*65535).astype(np.uint16); yeni["byteStride"] = 4
            else: Q = None
            if Q is not None: c.update(componentType=hed[i],normalized=True); c.pop("min",None); c.pop("max",None); A = Q
        while len(g) % 4: g.append(0)
        yeni.update(byteOffset=len(g),byteLength=A.nbytes); g += A.tobytes(); c["bufferView"] = len(bv); c.pop("byteOffset",None); bv.append(yeni)
    while len(g) % 4: g.append(0)
    j["bufferViews"] = bv; j["buffers"] = [{"byteLength":len(g)}]; s = json.dumps(j,separators=(",",":")).encode(); s += b" "*(-len(s) % 4)
    open(h,"wb").write(struct.pack("<4sII",b"glTF",2,28+len(s)+len(g))+struct.pack("<I4s",len(s),b"JSON")+s+struct.pack("<I4s",len(g),b"BIN\0")+bytes(g))
def maske(ad, w, tam=True):
    """atlasın dolu yeri (0…1, w × w): orm'un pürüzü hiç sıfır olmaz, boş yer sıfırdır"""
    p = K+ad+"_orm.png"
    if not os.path.exists(p): return None
    m = (np.asarray(Image.open(p).convert("RGB")).max(2) > 0).astype(np.float32); n = m.shape[0]
    if w > n and w % n == 0: m = m.repeat(w//n,0).repeat(w//n,1)
    elif w < n and n % w == 0: m = m.reshape(w,n//w,w,n//w).mean((1,3))
    elif w != n: m = np.asarray(Image.fromarray(m).resize((w,w),Image.BILINEAR))      # 3072'lik kabartma
    return m
def doldur(a, m):
    """itme-çekme: boş yer en yakın renkle dolar. Siyah boşluk mip'te adaların kenarına sızıyor, uzaktan kesik kesik koyu çizgi oluyordu. a: (w,w,k) kayan, m: ağırlık"""
    a = a.astype(np.float32); P_ = [(a*m[...,None],m)]
    while P_[-1][1].shape[0] % 2 == 0:
        c,w = P_[-1]; n = w.shape[0]//2; c = c.reshape(n,2,n,2,-1).sum((1,3)); w = w.reshape(n,2,n,2).sum((1,3)); k = np.maximum(w,1.); P_.append((c/k[...,None],w/k))
    c,w = P_[-1]; ort = c.sum((0,1))/max(float(w.sum()),1e-6); ust = np.where(w[...,None] > 1e-3,c/np.maximum(w,1e-6)[...,None],ort)
    for c,w in P_[-2::-1]:
        b = ust.repeat(2,0).repeat(2,1); b = (np.roll(b,1,0)+b*2+np.roll(b,-1,0))/4; b = (np.roll(b,1,1)+b*2+np.roll(b,-1,1))/4; ust = c+b*(1-np.minimum(w,1.))[...,None]
    return ust
def yatistir(im, nk, ad):
    """Toksvig: pikselden ince kabartma parıltıda beyaz kum gibi yanıp sönüyordu (lastik, tel, vida); normalin yerel dağılımı pürüze eklenir. Yağlıboya duvar: yansıma su dalgası gibi kıvrılıyordu → pürüz yükselir, düzleşir."""
    o = np.asarray(im).astype(np.float32)/255; n_ = im.size[0]; b = Image.open(nk).convert("RGB"); b = b if b.size[0] % n_ == 0 else b.resize((n_,n_),Image.BOX); N = np.asarray(b).astype(np.float32)/127.5-1; N[...,2] = np.sqrt(np.clip(1-N[...,0]**2-N[...,1]**2,0,1)); k = b.size[0]//n_
    if k > 1: N = N.reshape(n_,k,n_,k,3).mean((1,3))
    for e in (0,1): N = (np.roll(N,2,e)+np.roll(N,1,e)*2+N*2+np.roll(N,-1,e)*2+np.roll(N,-2,e))/8
    r = np.clip(np.linalg.norm(N,axis=2),0.05,1); g = o[...,1]
    if ad in ("duvar","duvar_sag","tavan"): g = np.clip(0.62+(g-g.mean())*0.3,0.55,0.95)
    o[...,1] = np.clip((g**4+np.minimum(2*(1-r)/r,0.35))**0.25,0,1); return Image.fromarray((o*255+.5).astype(np.uint8))
def dolu(A, ad):      # ışık dokusunun boş yeri de dolar (satır sırası alttan)
    m = maske(ad,A.shape[0]) if ad not in ("zemin","duvar","tavan","duvar_sag") else None
    if m is None or m.min() > 0: return A
    m = ((m[::-1] > 0) & (A[...,:3].max(2) > 0)).astype(np.float32); return doldur(A,m) if m.min() < 1 else A
def pay_doldur(A, r=12):      # ışıyan adanın çevresi r piksel kendi rengiyle dolar (mip karartmasın), ötesi sıfır kalır (dosya küçük)
    from scipy.ndimage import distance_transform_edt
    d,(y,x) = distance_transform_edt(A[...,:3].max(2) <= 0.05,return_indices=True); B_ = A[y,x]; B_[d > r] = 0; return B_
top = 0
for g in sorted(glob.glob(K+"*.glb")):
    ad = os.path.basename(g)[:-4]
    if AD and ad not in AD: continue
    if ad == "kepenk": pass        # geometri kanat.glb'de
    else:
        glb(g,H+ad+".glb")
        if ad in AYRI and os.path.exists(K+ad+"_yayin.exr"): print("ISIYAN",ad,ince.ayir(H+ad+".glb",oku(K+ad+"_yayin.exr")[::-1,:,:3].max(2)),"üçgen",flush=True)
        kucult(H+ad+".glb"); imp(H+ad+".glb",SAHNE % "false")
    KQ = int(os.environ.get("KABART","80"))
    for tur,hed,q,nm in (("renk","renk",84,2),("renk_en","en_renk",84,2),("orm","orm",78,2),("normal","kabart",KQ,1)):
        p = K+ad+"_"+tur+".png"
        if os.path.exists(p):
            im = Image.open(p).convert("RGB"); im = im.resize((im.size[0]//2,)*2,Image.BOX) if tur == "orm" and im.size[0] > 2048 else im
            if tur == "orm": im = yatistir(im,K+ad+"_normal.png",ad)
            if tur == "orm" and ad in INCE: O_ = np.asarray(im).astype(np.float32)[::-1].copy(); ince.gomulu(ince.sahip(K+ad+".glb",O_.shape[0]),O_,(0,),3,0.35); im = Image.fromarray(np.clip(O_[::-1]+.5,0,255).astype(np.uint8))
            if tur == "normal" and (ad[:5] == "halka" or ad == "kol"): q = 96        # cilalı düz metalde JPEG'in 8 × 8 blokları yansımada kare kare görünüyordu
            mk_ = maske(ad,im.size[0]) if ad not in ("zemin","duvar","tavan","duvar_sag") else None
            if mk_ is not None and mk_.min() < 0.5: d_ = np.asarray(im); im = Image.fromarray(np.clip(doldur(d_,((mk_ > 0.99) & (d_.max(2) > 0)).astype(np.float32))+.5,0,255).astype(np.uint8))      # payı dokunun kendisi söyler: orm'un kenar payı piksel olarak iki kat geniş
            y = H+ad+"_"+hed+".jpg"; im.save(y,quality=q,subsampling=0 if tur != "orm" else 2,optimize=True); imp(y,DOKU % (2,"false",nm))
    if os.path.exists(K+ad+"_is0.exr"):      # taban: ortalama renk + üç yönün payı (0…3 → JPG)
        I = [oku(K+f"{ad}_is{i}.exr") for i in range(3)]; I3 = oku(K+ad+"_is3.exr") if os.path.exists(K+ad+"_is3.exr") else None
        if ad in INCE:
            T_ = sum(I)/3; T0 = T_.copy(); SA = ince.sahip(K+ad+".glb",T_.shape[0]); print("GOMULU",ad,ince.gomulu(SA,T_,(0,1,2),ek=I3),"piksel"); print("INCE",ad,ince.kat(K+ad+".glb",[(T_,[(0,1,2)])]+([(I3,[(0,),(1,),(2,)])] if I3 is not None else [])),flush=True); I = [np.concatenate([np.where(T0[...,:3] > 2e-4,q[...,:3]/np.maximum(T0[...,:3],2e-4),1.)*T_[...,:3],q[...,3:]],2) for q in I]
        I = [dolu(q,ad) for q in I]; ort = sum(I)/3; Y = np.array([.2126,.7152,.0722],np.float32); yo = ort[...,:3] @ Y; r = np.stack([(q[...,:3] @ Y)/np.maximum(yo,1e-5) for q in I],-1); r = np.clip(np.where(yo[...,None] > 1e-4,r,1.),0.,3.)
        exr(ort,H+ad+"_is0.exr"); imp(H+ad+"_is0.exr",DOKU % (2,"false",2)); y = H+ad+"_oran.jpg"; Image.fromarray((r[::-1]/3*255+.5).astype(np.uint8)).save(y,quality=92,subsampling=0,optimize=True); imp(y,DOKU % (2,"true",2))
    for t in ("is3","yayin"):
        e = K+ad+"_"+t+".exr"
        if os.path.exists(e): A = oku(e) if t == "yayin" or I3 is None else I3; A = dolu(A,ad) if t == "is3" else (pay_doldur(A) if ad in AYRI else A); n = max(1,A.shape[0]//2048) if t == "yayin" else 1; A = A if n == 1 else A.reshape(A.shape[0]//n,n,A.shape[1]//n,n,4).mean((1,3)); exr(A,H+ad+"_"+t+".exr"); imp(H+ad+"_"+t+".exr",DOKU % (2,"false",2))
    b = sum(os.path.getsize(f) for f in glob.glob(H+ad+"[._]*"))/1e6; top += b; print("PAKET",ad,round(b,1),"MB",flush=True)
if os.path.exists(K+"yansima.exr") and (not AD or "yansima" in AD): exr(oku(K+"yansima.exr"),H+"yansima.exr",7); imp(H+"yansima.exr",DOKU % (2,"false",2))
print("TOPLAM",round(sum(os.path.getsize(f) for f in glob.glob(H+"*"))/1e6,1),"MB")
