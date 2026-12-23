# kenar.py : ışık atlasında ada kenarı onarımı ve ince adaların UV'sini içeri çekme (paket.py, karis.py kullanır)
#   Atlasta adalar bitişik; ışık dokusu renk dokusundan 3-8 kat kaba. Kenar tekselinde komşu adanın ışığı karışıyor: kornişte pembe çizgi,
#   kapı üstünde koyu ek yeri. onar(): kenar tekseli, aynı adanın içindeki tam örtülü tekselden doldurulur.
#   ince(): 4 tekselden dar adada iç teksel yok; UV'si dar yönde ortasına toplanır (dokusu düz olan silme, kenar, çıta).
import json, struct, numpy as np
from PIL import Image, ImageDraw
_c = {}
def oku(yol):
    b = open(yol, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; return json.loads(b[20:20+n]), bytearray(b[28+n:])
def _eris(j, g, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]; k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    o = v.get("byteOffset", 0)+a.get("byteOffset", 0); assert not v.get("byteStride") or v["byteStride"] == k*np.dtype(t).itemsize
    return np.frombuffer(g, t, a["count"]*k, o).reshape(-1, k)
def adalar(j, g):
    """her ilkel için (uv dizisi [yazılabilir görünüm], üçgenler, köşe başına ada no); ada = UV'de bitişik üçgenler"""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    P = []; k0 = 0; UV = []; TR = []
    for m in j["meshes"]:
        for p in m["primitives"]:
            if "TEXCOORD_0" not in p["attributes"]: continue
            uv = _eris(j, g, p["attributes"]["TEXCOORD_0"]); t = _eris(j, g, p["indices"]).reshape(-1, 3).astype(np.int64); P.append((uv, t)); UV.append(uv); TR.append(t+k0); k0 += len(uv)
    U = np.concatenate(UV); T = np.concatenate(TR); _, ters = np.unique(np.round(U*65536*4).astype(np.int64), axis=0, return_inverse=True); ters = ters.reshape(-1); n = ters.max()+1
    e = ters[np.concatenate([T[:, :2], T[:, 1:]])]; _, l = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)), False); return P, U, T, l[ters]
def boyuna(A, glb, y0=2.55, en_=16, boy=50, s=9.):
    """tavan dibindeki dar uzun adalar (korniş yüzleri) boyunca ışığı yumuşatır: birkaç teksellik yüzde gürültü boydan boya leke oluyordu. A: üst satır v = 0"""
    from scipy.ndimage import gaussian_filter1d as G
    N = A.shape[0]; en, _ = _harita(glb, N); j, g = oku(glb); P, U, T, L = adalar(j, g); Y = np.concatenate([_eris(j, g, p["attributes"]["POSITION"])[:, 1] for m in j["meshes"] for p in m["primitives"] if "TEXCOORD_0" in p["attributes"]]); n = L.max()+1
    mn = np.full((n, 2), 9.); mx = np.full((n, 2), -9.); np.minimum.at(mn, L, U); np.maximum.at(mx, L, U); w = (mx-mn)*N; yo = np.full(n, 9.); np.minimum.at(yo, L, Y); A = A.copy(); k = 0
    for i in np.nonzero((yo > y0) & (w.min(1) < en_) & (w.max(1) > boy))[0]:
        a, b = np.floor(mn[i]*N).astype(int)-1, np.ceil(mx[i]*N).astype(int)+1; a = np.maximum(a, 0); q = (slice(a[1], b[1]), slice(a[0], b[0])); m = (en[q] == i+1).astype(np.float32); e = 1 if w[i][0] > w[i][1] else 0
        d = G(m, s, axis=e, mode="constant"); B = G(A[q]*m[..., None], s, axis=e, mode="constant")/np.maximum(d, 1e-4)[..., None]; A[q] = np.where(m[..., None] > 0, B, A[q]); k += 1
    return A, k
def ince(j, g, N, ad=""):
    """N: ışık dokusunun boyu. Dar yönü 4 tekselden küçük adaların UV'si o yönde ortaya toplanır"""
    P, U, T, L = adalar(j, g); n = L.max()+1; mn = np.full((n, 2), 9.); mx = np.full((n, 2), -9.)
    np.minimum.at(mn, L, U); np.maximum.at(mx, L, U); w = (mx-mn)*N; o = (mn+mx)/2; k = np.ones((n, 2))
    dar = w < 4.0; k = np.where(dar, np.clip((w-1.5)/np.maximum(w, 1e-6), 0.12, 1.), (w-1.2)/np.maximum(w, 1.3));      # geniş ada: her kenardan 0,6 teksel (çift doğrusal örnek komşuya değmesin)
    Y = (o[L]+(U-o[L])*k[L]).astype(np.float32); i = 0
    for uv, _ in P: uv[:] = Y[i:i+len(uv)]; i += len(uv)
    return int(dar.any(1).sum()), n
def _harita(glb, N, S=4):
    if (glb, N) in _c: return _c[glb, N]
    j, g = oku(glb); P, U, T, L = adalar(j, g); im = Image.new("I", (N*S, N*S), 0); d = ImageDraw.Draw(im); X = (U*N*S-0.5)
    for t in T: d.polygon([tuple(X[q]) for q in t], fill=int(L[t[0]])+1)
    a = np.asarray(im).astype(np.int32).reshape(N, S, N, S).transpose(0, 2, 1, 3).reshape(N, N, S*S); ic = (a == a[..., :1]).all(-1) & (a[..., 0] > 0)
    s = np.sort(a, -1); en = s[..., S*S//2].copy(); bos = en == 0; en[bos] = s[..., -1][bos]; _c[glb, N] = (en, ic); return en, ic      # çoğunluğun adası; boşsa değdiği ada
def onar(A, glb):
    """A: (N, N, 3) ışık (üst satır v = 0). Kenar tekselleri aynı adanın içinden, dışarı iki teksel taşırılır"""
    N = A.shape[0]; en, ic = _harita(glb, N); A = A.copy(); coz = ic.copy(); en = en.copy(); yon = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
    for tur in range(4):
        T = np.zeros_like(A); W = np.zeros(A.shape[:2], np.float32); el = np.zeros(A.shape[:2], np.int32)
        for a, b in yon:
            q = np.roll(coz, (a, b), (0, 1)); e = np.roll(en, (a, b), (0, 1)); hed = ~coz & q; bosta = hed & (en == 0) & (el == 0); el[bosta] = e[bosta]
        L_ = np.where(en == 0, el, en)
        for a, b in yon:
            q = np.roll(coz, (a, b), (0, 1)) & (np.roll(en, (a, b), (0, 1)) == L_) & ~coz; w = 1.0 if a == 0 or b == 0 else 0.5; T[q] += np.roll(A, (a, b), (0, 1))[q]*w; W[q] += w
        y = W > 0; A[y] = T[y]/W[y][:, None]; coz |= y; en = np.where(y, L_, en)
    return A
TON = {"rg_us": 0.70, "rg_g": 1.02, "bg_g": 1.85, "k": 0.82, "a": 0.012, "b": 0.55}      # büro: gölge mor-mavi, ışık sıcak (ölçülen gölge R/G 2,6 idi; her malzeme kızarıyordu)
def sogut(A, L, t=None):
    """A: (N, N, 3) doğrusal ışık; L: üç yönün ortalama parlaklığı (N, N). Parlaklığı korur, yalnız rengi değiştirir: koyu teksel serin, parlak teksel sıcak ama kan kırmızısı değil"""
    t = {**TON, **(t or {})}; y = np.array([.2126, .7152, .0722], np.float32); A = np.maximum(A, 0.); l0 = A @ y; g = np.maximum(A[..., 1], 1e-6); rg = np.clip(A[..., 0]/g, .2, 6.); bg = np.clip(A[..., 2]/g, .1, 8.)
    x = np.clip((np.log(np.maximum(L, 1e-6))-np.log(t["a"]))/(np.log(t["b"])-np.log(t["a"])), 0, 1); w = (1-x*x*(3-2*x))*t["k"]
    rg = rg**t["rg_us"]; rg = rg**(1-w)*t["rg_g"]**w; bg = bg**(1-w)*t["bg_g"]**w; R = np.stack([rg, np.ones_like(rg), bg], -1); return (R*(l0/np.maximum(R @ y, 1e-6))[..., None]).astype(np.float32)
