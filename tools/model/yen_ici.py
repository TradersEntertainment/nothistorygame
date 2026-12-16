#!/usr/bin/env python3
"""yen_ici.py <girdi.glb> <cikti.glb> [--esik 30] [--ton 1.3] [--desen] [--kivrimsiz] [--png <yol>] [--kuru]
Geniş yenin İÇİNİ (iç duvar ve ele dönük kapak) dokuda yenin kendi kumaşıyla doldurur. Theodoros (w18 inceleme, cv/z/
th_yen_s2.jpg, plan adım 18: "avuç-yukarı jestte ön kol kameraya dönünce yen içi simsiyah"): malzeme zaten çift yüzlü
(GLB doubleSided, GDeri CULL_DISABLED), iç yüzler var ve normalleri doğru; Tripo bu yüzleri dokuda KARA boyamış (L yanı
153 iç köşenin 87'si, R yanı 143'ün 103'ü parlaklık < 40/255; ortanca 0,01-0,09). GDeri'nin çalışma zamanı kol astarı
(_kol_astar) yalnız bilekteki kapağı (el kemiğinden ön kol boyunun %30'u geride, normali ele dönük) boyar ve Theodoros'ta
hiç çalışmıyor (kapak köşelerinin çoğu doygun koyu altın: "renkli kapak, astar yok"); çan biçimli geniş yende kara iç duvar
dirsekten t 0,6'dan başlıyor (normali eksene dönük), çanın içindeki dar alt yen borusu da kara.
Ölçü (tests/_w19t/yen_olc.gd, 10a ışığı, on34): yen içi / dış kumaş parlaklık oranı jest3 0,30, dinlenme 0,11-0,14,
kol inerken R yanında 0,02.
Seçim (ağ uzayı, kol başına; t: ön kol ekseninde dirsekten (0) bileğe (1), r: eksene uzaklık / ön kol boyu):
  yen içi = üç köşesi de kolun zincirine > 0,5 bağlı, t 0,4..T_UST, r > 0,25 (bilek eti değil), yüz normali eksene
  (< -0,25) ya da ele (> 0,4) dönük üçgenler, ve çanın içindeki dar boru (BORU_T, BORU_R); bunlardan rengi kara olanlar
  (7 noktalı örneğin ortancasında ya da en az KARA_PAY örnekte en parlak kanal < ESIK). Altın sırmanın iç kıvrımı
  (koyu altın, 33-140) ve kahve geçiş dokunulmaz.
  kaynak = aynı kolun dış kumaşı: t 0,1..0,9, r > 0,4, normali dışa dönük, yeşil (sırma ve gölge çizgisi değil).
Dolgu: seçilen üçgenlerin UV maskesi (1 px genişletilmiş, başka üçgenin pikselleri hariç) kaynak kumaşın ortanca renginde,
parlaklığı kaynak kumaşın ortancası × TON olan düz astarla dolar (DUZ). --desen: yan_doku.py'nin yöntemi (maske adalara
ayrılır, her ada kaynak maskesinde en çok örten kaydırmadan kopyalanıp aynı parlaklığa ölçeklenir). Düz astar KIVRIM
gölgesiyle (piksel başına üçgenin 3B yerinden: ön kol çevresindeki açıya göre uzunlamasına kıvrımlar + derinde koyulma;
ortalaması düz astarın parlaklığı); --kivrimsiz: tek ton. Ağ, UV, ağırlık, animasyon aynen; doku kendi bufferView'ına yazılır,
JPEG özgün nicemleme tablolarıyla; yazımdan sonra bütün erişimciler bayt bayt aynı (denetlenir).
--png: doldurulan dokuyu ayrıca PNG yazar. --kuru: yalnız sayılar."""
import sys, os, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, JpegImagePlugin
from glb import oku, acc, yaz
from yan_doku import maske, adalar, bufferview_degistir

# Kara iç yüz eşiği (en parlak kanal, 0-255): Theodoros iç yüzlerinin kara kümesi (8,6,2), (9,7,3); koyu altın geçiş
# (42,31,11) ve sırma (116,96,53) bunun üstünde kalır
ESIK = 30
# Üçgende kara sayılan en az örnek (7 noktadan): kara ile kumaş arasındaki üçgenler (ortancası kumaş, yarısı kara) yen
# ağzında kara diş bırakıyordu (R yeninin alt dudağı, w19/t olc/t10_yakin.jpg)
KARA_PAY = 3
# İç yüz seçiminin bilek ucu (t): yen ağzının ele bakan halkası bileğin biraz ötesinde (t 1,02-1,06, r 0,3-0,46; kara
# 5-18). GDeri _kol_astar Theodoros'ta çalışmıyor (kapak köşelerinin çoğu doygun koyu altın: "renkli kapak")
T_UST = 1.06
# Çanın içindeki dar boru (alt yen; t 0,7..1,06, r 0,1..0,25 ön kol boyu, normali dışa): Tripo kara boyamış, çanın
# ağzından bakınca görünüyor. t < 0,7'de bu yarıçapta dış kumaş var, alınmaz
BORU_T = (0.7, 1.06)
BORU_R = (0.1, 0.25)
# Astar tonu: ada ortalama parlaklığı = kaynak kumaşın ortancası × TON. İç duvar ışığa sırtını döndüğü için gölgede kalır;
# ölçü (tests/_w19t/yen_olc.gd tohum=1, 10a ışığı, on34 R yeni iç / dış oranı jest1, jest2, jest4): eşitlemesiz × 0,85
# 0,25 / 0,21 / - (kara diş), 1,0 0,40 / 0,36 / 0,39, 1,2 0,50 / 0,45 / 0,48 (hedef >= 0,40; bu ölçü R çanı 50°
# döndürülmüşken, en gölgeli durum). Gölgedeki astar dış kumaşın aydınlık yüzünden yine koyu görünür (iç 0,29-0,38, dış
# 0,79-0,81). Onarım 1: çanın yönü çalışma zamanında (g_deri.gd YEN SARKITMA); 10a oyun içinde L çanı kutudan kaçarken
# 90-150° dönüyor ve astar ışıktan tam sırtını çeviriyor: TON 1,2 ile bütün cübbenin yeşil ortancasına göre (sert başvuru)
# en düşük 0,39 (konus2 #03-#04, 2/24 kare < 0,40); aynı kolun dış kumaşına göre en düşük 0,54. TON 1,3 (ada ölçeği
# 0,61-2,43, sınıra değmiyor): bkz. SONRAKİ satır
TON = 1.3
# Ada ölçeğinin sınırı (kaynak parça çok koyu/açıksa desen bozulmasın). Theodoros'ta TON 1,3 ile 0,61-2,43: Tripo dış
# kumaşa gölge boyamış, büyük adaların kaynak ortalaması 31-47 (ortanca 57)
OLCEK = (0.5, 2.5)
# Bir adanın kaynakta aranan kaydırma sayısı (yan_doku.py ile aynı; örtüşme ~1'e varınca erken biter)
DENEME = 400
# Düz astar (varsayılan): adalar kaynak kumaşın ortanca renginde, parlaklığı hedefte TEK renkle dolar. Desenli dolgu (--desen:
# her ada kaynaktan ayrı kaydırmayla kopya) adaların sınırında desen ve Tripo'nun boyadığı gölge kopuyordu: üçgen kenarlı
# açık/koyu yamalar, çan aşağı sarkıp içi göründüğünde "kırık cam" (w19/t ok/iz2_astar.jpg, tv1 okuma ve laugh/arms_cross:
# "köşeli astar"). Astar ayrı (düz) kumaş; gölgeyi ışık verir
DUZ = True
# ASTAR KIVRIMI (onarım 2; --kivrimsiz eskisi): çürütücü tv2 okuma ve stüdyo jest0: sarkan L çanının içi "büyük, düz,
# kıvrımsız yeşil bir yamuk PANO" (tek tonlu astar ışıkla da gölgelenmiyor: iç duvar ışığa sırtını dönük). Astarın
# parlaklığı piksel başına çarpanla: (1 + Σ A_k·cos(N_k·θ + k_k·t + faz_k))·D(t); θ ön kol ekseni çevresindeki açı, t eksen
# boyunca (dirsek 0, bilek 1). N 7 ve 11: çan ağzının çevresinde (r ~0,19 ağ birimi) 17 / 11 cm'lik kıvrım aralığı (dünya);
# A toplamı 0,24. D(t): derinde (t <= DERIN[0]) DERIN[2], ağızda (t >= DERIN[1]) 1. Çarpanın ortalaması astar piksellerinde
# 1'e ölçeklenir: ortalama parlaklık TON ölçüsünü değiştirmez (>= 0,40 ölçütü)
KIV_N = (14, 23)
KIV_A = (0.24, 0.12)
KIV_K = (3.0, -5.0)
KIV_FAZ = (0.4, 1.9)
DERIN = (0.55, 1.0, 0.7)
# KANAT KIVRIMI (onarım 2): çanın sarkan yaprağı Tripo'da ön koldan dışa uzanan DÜZ bir kanat (yüz normali eksene ve
# dışa değil teğete: |nd| < KANAT_ND; t > 0,45, r > 0,3): okumada L çanı kutudan kaçıp döndüğünde bu yüz kameraya
# dönüyor ve tek düze yeşil desenle "kıvrımsız yamuk pano" görünüyor (çürütücü tv2 m/oku_th_on_yakin.jpg; w19/t
# ok/kv_okub: kara olmayan iç duvar ve dış çan seçimleri o yüzü kapsamıyordu). Mevcut doku (deseni kalır) kanat boyunca
# uzanan kıvrımlarla çarpılır: θ yerine eksenden uzaklık r (kanat üstünde θ hemen sabit), aralık KANAT_N (r/L biriminde
# 2π/KANAT_N ~ 0,18 L ~ 5 cm dünya); ortalama 1
KANAT_ND = 0.3
KANAT_N = (35.0, 57.0)
KANAT_A = (0.24, 0.12)
# Üçgen başına renk örneği: ağırlık merkezi ve altı iç nokta (köşelerdeki UV dikişi taşmasını örneklemez)
BAR = np.array([[1 / 3, 1 / 3, 1 / 3], [.6, .2, .2], [.2, .6, .2], [.2, .2, .6], [.45, .45, .1], [.1, .45, .45], [.45, .1, .45]])
# Kol zinciri sayılmayan kemikler (yanın adıyla başlasalar da)
BACAK = ("Thigh", "Calf", "Foot", "Toe")


def kivrim(UV, IX, V, sec, yan_et, cerceve, w_, h_, mh2, kanat=False):
    """Astar piksellerinin kıvrım çarpanı (h_, w_): seçili üçgenler UV'de taranır, piksel merkezinin ağırlık merkezi
    koordinatıyla 3B yer, yanın ön kol çerçevesinde (θ, t). Üçgen dışındaki halka pikselleri en yakın taranmış komşudan;
    çarpanın ortalaması mh2 üstünde 1."""
    S = np.full((h_, w_), np.nan)
    for k in np.nonzero(sec)[0]:
        yi = yan_et[k]
        if yi < 0:
            continue
        E, ax, L = cerceve[yi]
        e1 = np.cross(ax, [0.0, 1.0, 0.0])
        if np.linalg.norm(e1) < 1e-6:
            e1 = np.cross(ax, [1.0, 0.0, 0.0])
        e1 /= np.linalg.norm(e1)
        e2 = np.cross(ax, e1)
        P = UV[IX[k]] * [w_, h_]
        x0, y0 = np.floor(P.min(0)).astype(int)
        x1, y1 = np.ceil(P.max(0)).astype(int)
        xs, ys = np.meshgrid(np.arange(max(x0, 0), min(x1 + 1, w_)), np.arange(max(y0, 0), min(y1 + 1, h_)))
        q = np.stack([xs.ravel() + 0.5, ys.ravel() + 0.5], 1)
        T = np.array([P[0] - P[2], P[1] - P[2]]).T
        if abs(np.linalg.det(T)) < 1e-9:
            continue
        l12 = np.linalg.solve(T, (q - P[2]).T).T
        bc = np.c_[l12, 1.0 - l12.sum(1)]
        ic = (bc >= -0.02).all(1)
        if not ic.any():
            continue
        bc = np.clip(bc[ic], 0.0, None)
        bc /= bc.sum(1, keepdims=True)
        X = bc @ V[IX[k]]
        d = X - E
        t = d @ ax / L
        th = np.arctan2(d @ e2, d @ e1)
        f = np.ones(len(X))
        if kanat:
            r = np.linalg.norm(d - np.outer(d @ ax, ax), axis=1) / L
            for N, A, Kt, F in zip(KANAT_N, KANAT_A, KIV_K, KIV_FAZ):
                f += A * np.cos(N * r + Kt * t + F)
        else:
            for N, A, Kt, F in zip(KIV_N, KIV_A, KIV_K, KIV_FAZ):
                f += A * np.cos(N * th + Kt * t + F)
            u = np.clip((t - DERIN[0]) / (DERIN[1] - DERIN[0]), 0.0, 1.0)
            f *= DERIN[2] + (1.0 - DERIN[2]) * u * u * (3.0 - 2.0 * u)
        S[ys.ravel()[ic], xs.ravel()[ic]] = f
    # Halka: en yakın taranmış komşu (4 yön, yinelemeli)
    for _ in range(4):
        bos = mh2 & np.isnan(S)
        if not bos.any():
            break
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            kay = np.roll(np.roll(S, dy, 0), dx, 1)
            al = bos & np.isnan(S) & ~np.isnan(kay)
            S[al] = kay[al]
    S[mh2 & np.isnan(S)] = 1.0
    S[~mh2] = np.nan
    S[mh2] /= S[mh2].mean()
    return S


def arg(argv, ad, v):
    return type(v)(argv[argv.index(ad) + 1]) if ad in argv else v


def main(argv):
    if "-h" in argv or "--help" in argv or len(argv) < 2 or argv[0].startswith("--"):
        print(__doc__)
        return 0 if ("-h" in argv or "--help" in argv) else 2
    girdi, cikti = argv[0], argv[1]
    esik = arg(argv, "--esik", float(ESIK))
    ton = arg(argv, "--ton", TON)
    duz = DUZ and "--desen" not in argv
    j, b = oku(girdi)
    assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1
    pr = j["meshes"][0]["primitives"][0]
    V = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    N = acc(j, b, pr["attributes"]["NORMAL"]).astype(float)
    UV = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float)
    IX = acc(j, b, pr["indices"]).astype(int).reshape(-1, 3)
    J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
    W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    B = {a: np.linalg.inv(ibm[k]) for k, a in enumerate(ad)}
    ti = j["materials"][pr["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    imj = j["images"][j["textures"][ti]["source"]]
    bvi = imj["bufferView"]
    assert sum(1 for im in j["images"] if im.get("bufferView") == bvi) == 1, "görüntü görünümü paylaşılıyor"
    bv = j["bufferViews"][bvi]
    o = bv.get("byteOffset", 0)
    kaynak_doku = Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]])))
    px = np.array(kaynak_doku.convert("RGB")).astype(float)
    h_, w_ = px.shape[:2]
    uvs = np.einsum("pk,tkc->tpc", BAR, UV[IX])
    ornek = px[np.clip((uvs[..., 1] % 1 * h_).astype(int), 0, h_ - 1), np.clip((uvs[..., 0] % 1 * w_).astype(int), 0, w_ - 1)]
    tc = np.median(ornek, axis=1)
    c = V[IX].mean(1)
    n = N[IX].mean(1)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    yesil = (tc[:, 1] > tc[:, 0] + 3) & (tc[:, 1] > tc[:, 2] + 10)
    # Kara: örneklerin ortancası ya da en az KARA_PAY örnek kara (yarısı kara yarısı kumaş üçgen)
    kara = (tc.max(1) < esik) | (np.sort(ornek.max(2), axis=1)[:, KARA_PAY - 1] < esik)
    hedef = np.zeros(len(IX), bool)
    kaynak = np.zeros(len(IX), bool)
    cerceve = {}
    yan_et = np.full(len(IX), -1)
    kanat = np.zeros(len(IX), bool)
    for y in ["L_", "R_"]:
        if y + "Forearm" not in B or y + "Hand" not in B:
            print("YENICI %s kemik yok, atlandı" % y)
            continue
        E = B[y + "Forearm"][:3, 3]
        H = B[y + "Hand"][:3, 3]
        L = float(np.linalg.norm(H - E))
        ax = (H - E) / L
        kol = [k for k, a in enumerate(ad) if a.startswith(y) and not any(s in a for s in BACAK)]
        wk = (np.isin(J, kol) * W).sum(1)
        kolu = wk[IX].min(1) > 0.5
        t = (c - E) @ ax / L
        rv = (c - E) - np.outer((c - E) @ ax, ax)
        r = np.linalg.norm(rv, axis=1) / L
        rn = rv / np.maximum(np.linalg.norm(rv, axis=1), 1e-9)[:, None]
        nd = (n * rn).sum(1)
        na = n @ ax
        ic = kolu & (t > 0.4) & (t < T_UST) & (r > 0.25) & ((nd < -0.25) | (na > 0.4))
        boru = kolu & (t > BORU_T[0]) & (t < BORU_T[1]) & (r > BORU_R[0]) & (r <= BORU_R[1])
        dis = kolu & (t > 0.1) & (t < 0.9) & (r > 0.4) & (nd > 0.3) & yesil
        hedef |= (ic | boru) & kara
        kaynak |= dis
        yi = len(cerceve)
        cerceve[yi] = (E, ax, L)
        yan_et[(ic | boru) & kara] = yi
        kn = kolu & (t > 0.45) & (t < 1.06) & (r > 0.3) & (np.abs(nd) < KANAT_ND) & ~((ic | boru) & kara)
        yan_et[kn] = yi
        kanat |= kn
        print("YENICI %s kanat %d üçgen" % (y, kn.sum()))
        print("YENICI %s iç %d üçgen (kara %d), iç boru %d (kara %d); kaynak dış kumaş %d" % (y, ic.sum(), (ic & kara).sum(),
              boru.sum(), (boru & kara).sum(), dis.sum()))
    if not hedef.any() or not kaynak.any():
        print("YENICI seçilen ya da kaynak yok: yazılmadı")
        return 1
    mh = maske(UV, IX, hedef, w_, h_)
    mo = maske(UV, IX, ~hedef, w_, h_)
    mk = maske(UV, IX, kaynak, w_, h_) & ~maske(UV, IX, ~kaynak, w_, h_)
    print("YENICI UV çakışma: hedef∩öteki %d px (hedef %d px), kaynak %d px" % ((mh & mo).sum(), mh.sum(), mk.sum()))
    # Doku süzgecinin karıştırdığı 1 px halka da dolar; başka üçgenin pikselleri hariç
    mh2 = mh.copy()
    mh2[1:] |= mh[:-1]
    mh2[:-1] |= mh[1:]
    mh2[:, 1:] |= mh[:, :-1]
    mh2[:, :-1] |= mh[:, 1:]
    mh2 &= ~(mo & ~mh)
    et, say = adalar(mh2)
    p2 = px.copy()
    ky, kx = np.nonzero(mk)
    PAR = np.array([0.3, 0.59, 0.11])
    # Astarın hedef parlaklığı: kaynak kumaşın ortanca parlaklığı × TON (ada başına ölçeklenir; Tripo dış kumaşa gölge
    # boyamış, kaydırma koyu bölgeye düşerse astar yeniden "delik" gibi kalır)
    hedef_par = float(np.median(px[mk] @ PAR)) * ton
    olcek = []
    ortusme = []
    if duz:
        renk = np.median(px[mk], axis=0)
        renk = renk * hedef_par / max(float(renk @ PAR), 1.0)
        p2[mh2] = renk
        if "--kivrimsiz" not in argv:
            S = kivrim(UV, IX, V, hedef, yan_et, cerceve, w_, h_, mh2)
            p2[mh2] = renk[None, :] * S[mh2][:, None]
            print("YENICI kıvrım: çarpan %.2f-%.2f (ortalama %.3f, %d px)" % (S[mh2].min(), S[mh2].max(), S[mh2].mean(), int(mh2.sum())))
            mkn = maske(UV, IX, kanat, w_, h_) & ~maske(UV, IX, ~kanat, w_, h_) & ~mh2
            if mkn.any():
                S2 = kivrim(UV, IX, V, kanat, yan_et, cerceve, w_, h_, mkn, kanat=True)
                p2[mkn] = px[mkn] * S2[mkn][:, None]
                print("YENICI kanat kıvrımı: %d üçgen, %d px, çarpan %.2f-%.2f" % (int(kanat.sum()), int(mkn.sum()), S2[mkn].min(), S2[mkn].max()))
        print("YENICI düz astar: renk %s (kaynak ortancası × %.2f)" % (np.round(renk).astype(int).tolist(), hedef_par / max(float(np.median(px[mk], axis=0) @ PAR), 1.0)))
    for i in range(1, say + 1) if not duz else []:
        yy, xx = np.nonzero(et == i)
        en_iyi = (-1.0, 0, 0)
        for s in range(DENEME):
            rr = np.random.default_rng(1000 * i + s).integers(len(ky))
            dy, dx = ky[rr] - int(yy.mean()), kx[rr] - int(xx.mean())
            ty, tx = yy + dy, xx + dx
            ok = (ty >= 0) & (ty < h_) & (tx >= 0) & (tx < w_)
            ort = ok.copy()
            ort[ok] = mk[ty[ok], tx[ok]]
            if ort.mean() > en_iyi[0]:
                en_iyi = (ort.mean(), dy, dx)
            if en_iyi[0] > 0.999:
                break
        _, dy, dx = en_iyi
        ty, tx = np.clip(yy + dy, 0, h_ - 1), np.clip(xx + dx, 0, w_ - 1)
        parca = px[ty, tx]
        k = float(np.clip(hedef_par / max(float((parca @ PAR).mean()), 1.0), *OLCEK))
        p2[yy, xx] = parca * k
        olcek.append(k)
        ortusme.append(en_iyi[0])
    if not duz:
        print("YENICI %d ada, %d px; kaynak örtüşme en az %.3f ortanca %.3f; hedef parlaklık %.1f, ada ölçeği %.2f-%.2f"
              % (say, int(mh2.sum()), min(ortusme), float(np.median(ortusme)), hedef_par, min(olcek), max(olcek)))
    else:
        print("YENICI %d ada, %d px; hedef parlaklık %.1f" % (say, int(mh2.sum()), hedef_par))
    out = Image.fromarray(np.clip(p2, 0, 255).astype(np.uint8))
    if "--png" in argv:
        out.save(arg(argv, "--png", ""))
    if "--kuru" in argv:
        print("YENICI kuru: yazılmadı")
        return 0
    buf = io.BytesIO()
    if kaynak_doku.format == "JPEG":
        out.save(buf, "JPEG", qtables=kaynak_doku.quantization, subsampling=JpegImagePlugin.get_sampling(kaynak_doku))
        imj["mimeType"] = "image/jpeg"
    else:
        out.save(buf, "PNG")
        imj["mimeType"] = "image/png"
    veri = buf.getvalue()
    eski_bayt = bv["byteLength"]
    eski = {i: acc(j, b, i).tobytes() for i in range(len(j["accessors"]))}
    b2 = bufferview_degistir(j, b, bvi, veri)
    yaz(cikti, j, b2)
    j3, b3 = oku(cikti)
    fark = [i for i in range(len(j3["accessors"])) if acc(j3, b3, i).tobytes() != eski[i]]
    assert not fark, "erişimci değişti: %s" % fark[:8]
    print("YENICI doku %d -> %d bayt; %d erişimci aynı -> %s" % (eski_bayt, len(veri), len(eski), cikti))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
