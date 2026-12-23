# ince.py : paketlemeden önce iki kusuru kökünden siler.
#  1) ayir(): ışıyan adalar ayrı yüzey olur ve COLOR_0 = 0 taşır (öteki yüzeyde renk yok, motor 1 okur). Işıma dokusu atlasın dörtte biri boyda;
#     ampulün ışığı komşu adanın (mengene tabanı, halka pahı) kenarına taşıp kesik kesik parlak çizgi bırakıyordu.
#  2) kat(): 6 mm'den ince yüzler (oluk dibi, pah, kâğıt kenarı) birkaç metreden pikselden incedir; simsiyahsa kesik siyah nokta dizisi olur.
#     Işıkları 3 cm çevredeki geniş yüzlerin ışığına yaklaşır (en az 0,62, en çok 1,45 katı).
import json, struct
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
TUR = {5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8,5122:np.int16}; EN = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
def ac(h):
    b = open(h,"rb").read(); n = struct.unpack("<I",b[12:16])[0]; return json.loads(b[20:20+n]), b[28+n:]
def al(j, B, i):
    c = j["accessors"][i]; q = j["bufferViews"][c["bufferView"]]; o = q.get("byteOffset",0)+c.get("byteOffset",0); dt = TUR[c["componentType"]]; k = EN[c["type"]]; assert "byteStride" not in q; return np.frombuffer(B,dt,c["count"]*k,o).reshape(-1,k)
def ag(j, B):
    p = j["meshes"][0]["primitives"][0]; return al(j,B,p["indices"]).ravel().astype(np.int64).reshape(-1,3), al(j,B,p["attributes"]["POSITION"]).astype(np.float64), al(j,B,p["attributes"]["TEXCOORD_0"]).astype(np.float64), al(j,B,p["attributes"]["NORMAL"]).astype(np.float64)
def adalar(ix, po, uv):
    _,t = np.unique(np.round(np.c_[uv*65535,po*1e4]).astype(np.int64),axis=0,return_inverse=True); t = t.ravel()[ix]; n = int(t.max())+1
    nc,et = connected_components(coo_matrix((np.ones(len(ix)*2),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),shape=(n,n)),False); return nc, et[t[:,0]]
def isiyan(ix, po, uv, Y):
    """Y: ışıma dokusu (üstten satır, en büyük kanal). Ada, yüzünün %60'ı ışıklıysa ışır; 2 pikselden küçük ada yalnız büyük bir ışıyanın 2 cm yakınındaysa."""
    h,w = Y.shape; nc,ad = adalar(ix,po,uv); U = uv[ix]; a = np.abs((U[:,1,0]-U[:,0,0])*(U[:,2,1]-U[:,0,1])-(U[:,1,1]-U[:,0,1])*(U[:,2,0]-U[:,0,0]))/2*w*h; L = np.zeros(len(ix))
    for q in ((1,1,1),(4,1,1),(1,4,1),(1,1,4)):
        s = (U*(np.array(q)/sum(q))[None,:,None]).sum(1); L += Y[np.clip((s[:,1]*h).astype(int),0,h-1),np.clip((s[:,0]*w).astype(int),0,w-1)] > 0.05
    top = np.bincount(ad,a,nc); pay = np.bincount(ad,a*L/4,nc)/np.maximum(top,1e-12); buyuk = (pay > 0.6) & (top > 2); s = buyuk[ad]
    if s.any():
        kc = (pay > 0.6) & (top <= 2); k = np.where(kc[ad])[0]
        if len(k): d,_ = cKDTree(po[ix[s]].reshape(-1,3)).query(po[ix[k]].mean(1)); s[k[d < 0.02]] = True
    return s
def ayir(h, Y):
    """glb'yi yerinde değiştirir; ışıyan üçgen sayısını döndürür"""
    j,B = ac(h); assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1; ix,po,uv,no = ag(j,B); s = isiyan(ix,po,uv,Y)
    if not s.any() or s.all(): return int(s.sum())
    p = j["meshes"][0]["primitives"][0]; g = bytearray(B)
    def ekle(A, tip, hedef, **k):
        while len(g) % 4: g.append(0)
        j["bufferViews"].append({"buffer":0,"byteOffset":len(g),"byteLength":A.nbytes,"target":hedef}); g.extend(A.tobytes()); ct = {np.dtype(np.float32):5126,np.dtype(np.uint32):5125,np.dtype(np.uint8):5121}[A.dtype]
        j["accessors"].append(dict(bufferView=len(j["bufferViews"])-1,componentType=ct,count=A.size//EN[tip],type=tip,**k)); return len(j["accessors"])-1
    def yuzey(sec, renk):
        kul,ters = np.unique(ix[sec],return_inverse=True); at = {}
        for ad_,i in p["attributes"].items():
            A = al(j,B,i)[kul]; at[ad_] = ekle(A.copy(),"VEC%d" % A.shape[1],34962,**({"min":[float(x) for x in A.min(0)],"max":[float(x) for x in A.max(0)]} if ad_ == "POSITION" else {}))
        if renk: at["COLOR_0"] = ekle(np.tile(np.array([0,0,0,255],np.uint8),(len(kul),1)),"VEC4",34962,normalized=True)
        q = {k:v for k,v in p.items() if k not in ("attributes","indices")}; q.update(attributes=at,indices=ekle(ters.ravel().astype(np.uint32),"SCALAR",34963)); return q
    yeni = [yuzey(~s,False),yuzey(s,True)]; j["meshes"][0]["primitives"] = yeni
    # kullanılmayan eski dizileri at
    kul = sorted({i for q in yeni for i in [q["indices"],*q["attributes"].values()]}); ga = {e:y for y,e in enumerate(kul)}; ac_ = [j["accessors"][i] for i in kul]; kb = sorted({a["bufferView"] for a in ac_}); gb = {e:y for y,e in enumerate(kb)}; G2 = bytearray(); bv = []
    for i in kb:
        q = dict(j["bufferViews"][i]); d = g[q["byteOffset"]:q["byteOffset"]+q["byteLength"]]
        while len(G2) % 4: G2.append(0)
        q["byteOffset"] = len(G2); G2 += d; bv.append(q)
    for a in ac_: a["bufferView"] = gb[a["bufferView"]]
    for q in yeni: q["indices"] = ga[q["indices"]]; q["attributes"] = {k:ga[v] for k,v in q["attributes"].items()}
    while len(G2) % 4: G2.append(0)
    j.update(accessors=ac_,bufferViews=bv,buffers=[{"byteLength":len(G2)}]); t = json.dumps(j,separators=(",",":")).encode(); t += b" "*(-len(t) % 4)
    open(h,"wb").write(struct.pack("<4sII",b"glTF",2,28+len(t)+len(G2))+struct.pack("<I4s",len(t),b"JSON")+t+struct.pack("<I4s",len(G2),b"BIN\0")+bytes(G2)); return int(s.sum())
def orneklem(ix, a, aralik):      # her üçgenden alanına göre nokta: (üçgen no, ağırlıklar)
    n = np.minimum(np.ceil(a/aralik**2),4000).astype(int); t = np.repeat(np.arange(len(ix)),n); r = np.random.default_rng(5); u = np.sqrt(r.random(len(t))); v = r.random(len(t)); return t, np.c_[1-u,u*(1-v),u*v]
def kat(h, KAT, ince=0.006, alt=0.62, ust=1.45):
    """KAT: [(dizi e×e×k (ALTTAN satır), kanal öbekleri)]: her öbek ayrı ölçülür; diziler yerinde değişir"""
    j,B = ac(h); ix,po,uv,no = ag(j,B); P = po[ix]; U = uv[ix]; N = np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); a2 = np.linalg.norm(N,axis=1); N /= np.maximum(a2,1e-12)[:,None]
    ke = np.linalg.norm(P-np.roll(P,1,1),axis=2).max(1)
    # ince yüz: komşu üçgenle düzlemdeş olan şerit de incedir; ölçü ada içi düzlem parçasının en dar kenarı
    _,t = np.unique(np.round(po*1e5).astype(np.int64),axis=0,return_inverse=True); t = t.ravel()[ix]; key = np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); uc = np.tile(np.arange(len(ix)),3); s = np.lexsort((key[:,1],key[:,0])); k_,u_ = key[s],uc[s]; es = np.where((k_[1:] == k_[:-1]).all(1))[0]; A,C = u_[es],u_[es+1]; duz = (N[A]*N[C]).sum(1) > 0.965
    nc,pr = connected_components(coo_matrix((np.ones(int(duz.sum())),(A[duz],C[duz])),shape=(len(ix),)*2),False); alan = np.bincount(pr,a2/2,nc); kn = np.zeros(nc); np.maximum.at(kn,pr,ke); gen = (alan/np.maximum(kn,1e-9))[pr]      # alan / en uzun kenar ≈ genişlik
    dar = (gen < ince) & (a2 > 1e-12); wt,ww = orneklem(ix[~dar],a2[~dar]/2,0.012); gi = np.where(~dar)[0][wt]; gp = (P[gi]*ww[...,None]).sum(1); gu = (U[gi]*ww[...,None]).sum(1); di = np.where(dar)[0]
    if not len(di) or len(gi) < 20: return 0
    dp = P[di].mean(1); ag_ = cKDTree(gp); uz,ko = ag_.query(dp,k=12,distance_upper_bound=0.03); var = np.isfinite(uz); ko = np.where(var,ko,0); yon = (N[gi][ko]*N[di][:,None]).sum(2) > -0.3; w = np.where(var & yon,1/(uz.clip(0,1)+0.004),0.); sw = w.sum(1); degis = 0
    for D,obek in KAT:
        e = D.shape[0]; X = lambda q: (np.clip(((1-q[...,1])*e).astype(int),0,e-1),np.clip((q[...,0]*e).astype(int),0,e-1))
        ny = X(gu); SAH = np.zeros((e,e),bool); GEN = np.zeros((e,e),bool)
        def noktalar(sec, kat_):      # üçgenleri yarım piksel aralıkla örnekler: (sıra, piksel)
            a_ = np.abs((U[sec,1,0]-U[sec,0,0])*(U[sec,2,1]-U[sec,0,1])-(U[sec,1,1]-U[sec,0,1])*(U[sec,2,0]-U[sec,0,0]))/2*e*e; k_ = np.linalg.norm(U[sec]-np.roll(U[sec],1,1),axis=2).max(1)*e; n = np.clip(np.ceil(np.maximum(a_*kat_,k_*3)),3,60000).astype(int); tt = np.repeat(np.arange(len(sec)),n); r = np.random.default_rng(3); u = np.sqrt(r.random(len(tt))); v = r.random(len(tt)); bu = np.c_[1-u,u*(1-v),u*v]; return tt, X((U[sec][tt]*bu[...,None]).sum(1))
        GEN[noktalar(np.where(~dar)[0],3)[1]] = True; tt,px = noktalar(di,6); iyi = ~GEN[px] & (sw[tt] > 0); tt,px = tt[iyi],(px[0][iyi],px[1][iyi]); SAH[px] = True      # geniş yüzle ortak piksele dokunulmaz
        for kanal in obek:
            cr = np.stack([(D[...,c][ny][ko]*w).sum(1)/np.maximum(sw,1e-9) for c in kanal],1); C_ = np.zeros((e,e,len(kanal)),np.float32); C_[px] = cr[tt]; cy = C_.mean(2); Y = D[...,list(kanal)].mean(2); ac_ = np.where(SAH & (Y < alt*cy),(alt*cy-Y)/np.maximum(cy,1e-6),0.); kis = np.where(SAH & (Y > ust*cy) & (cy > 1e-4),ust*cy/np.maximum(Y,1e-6),1.)
            for q,c in enumerate(kanal): D[...,c] = D[...,c]*kis+ac_*C_[...,q]
        degis = int(SAH.sum())
    return len(di), degis
def sahip(h, e):
    """her pikselin adası (e × e, ALTTAN satır; −1 = boş)"""
    j,B = ac(h); ix,po,uv,no = ag(j,B); nc,ad = adalar(ix,po,uv); U = uv[ix]*e; a = np.abs((U[:,1,0]-U[:,0,0])*(U[:,2,1]-U[:,0,1])-(U[:,1,1]-U[:,0,1])*(U[:,2,0]-U[:,0,0]))/2; k = np.linalg.norm(U-np.roll(U,1,1),axis=2).max(1); n = np.ceil(np.maximum(a*5,k*2)+2).astype(np.int64); S = np.full((e,e),-1,np.int32); bas = 0; r = np.random.default_rng(7); top = np.cumsum(n)
    while bas < len(ix):      # 20 milyonluk dilimler
        son = max(bas+1,int(np.searchsorted(top,(top[bas-1] if bas else 0)+20_000_000))); tt = np.repeat(np.arange(bas,min(son,len(ix))),n[bas:son]); u = np.sqrt(r.random(len(tt))); v = r.random(len(tt)); q = U[tt,0]*(1-u)[:,None]+U[tt,1]*(u*(1-v))[:,None]+U[tt,2]*(u*v)[:,None]; S[np.clip((e-q[:,1]).astype(int),0,e-1),np.clip(q[:,0].astype(int),0,e-1)] = ad[tt]; bas = son
    return S
def gomulu(S, D, kanal, adim=2, esik=0.10, ek=None):
    """üstüne parça binen yüzün altta kalan pikselleri simsiyah pişer, bilineer süzme o siyahı parçanın kıyısına kesik çizgi olarak sızdırır.
    Komşusunun %10'undan karanlık piksel aynı adanın ışıklı komşularının ortalamasını alır (adim piksel içeri). ek: aynı pikselleri aynı biçimde dolan ikinci dizi (floresan katmanları: kendi gerçek gölgeleri karışmasın)"""
    say = 0; kay = [(y,x) for y in (-1,0,1) for x in (-1,0,1) if (y,x) != (0,0)]; kanal = list(kanal)
    for _ in range(adim):
        Y = D[...,kanal].max(2); top = np.zeros(Y.shape+(len(kanal),),np.float32); w = np.zeros(Y.shape,np.float32); en = np.zeros(Y.shape,np.float32); te = np.zeros(Y.shape+(3,),np.float32)
        for k in kay: s = (np.roll(S,k,(0,1)) == S) & (S >= 0); y = np.where(s,np.roll(Y,k,(0,1)),0); en = np.maximum(en,y)
        for k in kay: y = np.roll(Y,k,(0,1)); s = (np.roll(S,k,(0,1)) == S) & (S >= 0) & (y > 0.4*en); top += np.roll(D[...,kanal],k,(0,1))*s[...,None]; w += s; te += 0 if ek is None else np.roll(ek[...,:3],k,(0,1))*s[...,None]
        m = (S >= 0) & (w > 0) & (Y < esik*en); say += int(m.sum())
        for q,c in enumerate(kanal): D[...,c] = np.where(m,top[...,q]/np.maximum(w,1),D[...,c])
        if ek is not None: ek[...,:3] = np.where(m[...,None],te/np.maximum(w,1)[...,None],ek[...,:3])
    return say
