# G44 dik duruş: ölçü ve model başına sayılar (scripts/npc/g_deri_durus_veri.gd). Kaynak: tools/model/durus_dok.tscn'in dökümleri
# (oyunun hazırladığı son ağ, iskelet uzayı). Üç döküm (GDERI_DIKSIRT0=1: düzeltmesiz):
#   GDERI_DIKSIRT0=1 GDERI_DIK0=1 godot --headless --fixed-fps 60 --path . res://tools/model/durus_dok.tscn -- cikti=<D>/ham bekle=3     (alanın uygulandığı dinlenme pozu)
#   GDERI_DIKSIRT0=1              godot ... -- cikti=<D>/dur                                                                            (oyundaki boşta duruş: hedefler buradan)
#   python3 durus_olc.py yaz <D>                  → g_deri_durus_veri.gd
#                                 godot ... -- cikti=<D>/son ; python3 durus_olc.py bak <D>/dur <D>/son      → önce/sonra özet
# Ölçüler (cm, oyun ölçeği; kesitler ÜÇGENLERDEN): kulak = kulak hizası − omuz kütlesinin (üst kolun ilk 10 cm'si) ortası; duvar = kafa
# arkası − sırtın en çıkık yeri. Kafa derinliği başlık/saç yüzünden KAFA aralığına, sırt yük/pelerin/kapüşon yüzünden omuz kütlesinin en çok
# GOVDE cm arkasına kısılır; asa ve elde eşya kol kümesindedir, ölçüye girmez.
import sys, os, json, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, multiprocessing as mp
from durus_alan import ss, lerp, KH, gv, Alan
YASLI = {"hikmet", "aksemseddin", "buro_riza", "gurani", "galileo", "leonardo", "sokrates", "diyojen", "mimarsinan", "einstein"}
AZ = {"bizans_pecheli": .35}      # alanın payı: örtüsü kol ile gövde arasında bölünük, tam alanda omuz arkasında delik açılıyor
KAFA = (17., 27.); GOVDE = 24.; ETEK = 2.; YUK = 17.      # YUK: sert yükün başladığı yer (omuz kütlesinin gerisi)
HEDEF = {False: (2.8, .6), True: (3.4, 1.2)}      # yaşlı mı → (duvar, kulak)

def oku(p):
    b = open(p, "rb").read(); i = b.index(b"\n"); h = json.loads(b[:i]); o = i + 1; n = h["n"]
    al = lambda t, k: np.frombuffer(b, t, k, o)
    r = al(np.int16, n*3).reshape(n, 3)/1e4; o += n*6; q = al(np.int16, n*3).reshape(n, 3)/1e4; o += n*6
    g = al(np.uint8, n); o += n; wb = al(np.uint8, n)/255.; o += n; wk = al(np.uint8, n)/255.; o += n
    return h, r, q, g, wb, wk, al(np.int32, h["t"]).reshape(-1, 3)

def hazir(yol, poz=0):
    """köşeler (x öne, Spine02'den; y yukarı; z yana; cm), kemikler, grup, ağırlıklar, üçgenler"""
    h, r, q, g, wb, wk, ix = oku(yol); V = q if poz else r; K = {n: np.array(v[1 if poz else 0]) for n, v in h["kemik"].items()}
    cm = h["olcek"]*100; f = np.array(h["on"]); up = np.array([0, 1., 0]); s = np.cross(up, f); o = K["Spine02"]*np.array([1, 0, 1])
    C = lambda v: np.stack([(v-o)@f, v[..., 1], (v-o)@s], -1)*cm
    return h, C(V), {n: C(p) for n, p in K.items()}, g, wb, wk, ix

def kes(P, ix, y, sec=None):
    T = P[ix]; a = T[:, :, 1]-y; m = (a.min(1) < 0) & (a.max(1) >= 0)
    if sec is not None: m &= sec
    T = T[m]; a = a[m]; out = []
    for i, j in ((0, 1), (1, 2), (2, 0)):
        c = (a[:, i] < 0) != (a[:, j] < 0); t = np.where(c, a[:, i]/np.where(c, a[:, i]-a[:, j], 1), 0)[:, None]
        p = T[:, i]+(T[:, j]-T[:, i])*t; p[~c] = np.nan; out.append(p)
    O = np.stack(out, 1).reshape(-1, 3); return O[~np.isnan(O[:, 0])].reshape(-1, 2, 3)

def ornek(S, n=7):
    t = np.linspace(0, 1, n)[None, :, None]; return (S[:, None, 0]+(S[:, None, 1]-S[:, None, 0])*t).reshape(-1, 3)

def serit(S, zm):
    if len(S) == 0: return np.zeros(0)
    Q = ornek(S); return Q[np.abs(Q[:, 2]) < zm][:, 0]

def olc(yol, poz=0):
    h, P, K, g, wb, wk, ix = hazir(yol, poz); tg = g[ix]; bas = (tg == 1).all(1); gov = (tg == 0).all(1)
    gz = (K["Kapak_R"]+K["Kapak_L"])/2 if "Kapak_R" in K else K["Head"]+np.array([9, 15, 0.])
    dud = K["DudakAlt"] if "DudakAlt" in K else gz-np.array([0, 7, 0]); e = []
    for dy in (-1.5, 0, 1.5, 3):
        x = serit(kes(P, ix, gz[1]+dy, bas), 4)
        if len(x): e.append(gz[0]-x.min())
    R = dict(cm=h["olcek"]*100, yuz_d=float(gz[1]-dud[1]), ense_ham=float(np.median(e)) if e else 21.)
    for ad, k, i in (("goz_x", gz, 0), ("goz_y", gz, 1), ("bas_x", K["Head"], 0), ("bas_y", K["Head"], 1), ("boyun_x", K["NeckTwist01"], 0),
            ("boyun_y", K["NeckTwist01"], 1), ("s2_y", K["Spine02"], 1), ("kalca_y", K["Hip"], 1)): R[ad] = float(k[i])
    Q = P[:, [0, 2, 1]]; om = []; L, S = K["L_Upperarm"], K["R_Upperarm"]
    if not poz:
        for a in (L, S):
            for d in (3, 5, 7, 9):
                X = kes(Q, ix, a[2]+np.sign(a[2])*d)
                if len(X) == 0: continue
                X = ornek(X, 5); X = X[(X[:, 2] > a[1]-10) & (X[:, 2] < a[1]+12) & (np.abs(X[:, 0]-a[0]) < 16)][:, 0]
                if len(X) > 6: om.append((np.percentile(X, 3)+np.percentile(X, 97))/2)
    R["omuz_x"] = float(np.median(om)) if om else float("nan")
    R.update(eklem_x=float((L[0]+S[0])/2), eklem_y=float((L[1]+S[1])/2), omuz_z=float(abs(L[2]-S[2])/2)); pr = []
    for k in range(15):
        y = K["Hip"][1]+(K["NeckTwist01"][1]-K["Hip"][1])*k/12.; x = serit(kes(P, ix, y, gov), 9)
        pr.append((float(y), float(x.min()) if len(x) else float("nan"), float(x.max()) if len(x) else float("nan")))
    # DUVAK: ensede kafadan gövdeye TEK üçgende inen kumaşın alanı (cm2); dış katı kafaya zayıf bağlı, iç katı kafayla gider
    T = P[ix]; m = T.mean(1); c = max(R["goz_y"]-1.55*R["yuz_d"], R["boyun_y"]); w = wb[ix]
    s = (np.abs(m[:, 2]) < 8) & (np.abs(m[:, 1]-c+3) < 7) & (m[:, 0] < R["boyun_x"]-5) & (w.max(1) > .7) & (w.min(1) < .35)
    R["duvak"] = float(np.linalg.norm(np.cross(T[s, 1]-T[s, 0], T[s, 2]-T[s, 0]), axis=1).sum()/2)
    # YÜK: sırtta SERT eşya (çanta, kalkan, sadak): orta sırt kalça altından çok daha geride, kumaşı başa (börk yatırması) ya da kollara
    # (pelerin yaka) bağlı değil. Alan onu ezmez: olduğu yerde kalır
    M = R["omuz_x"]; H = R["kalca_y"]; N = R["boyun_y"]-H; dr = lambda y, s: (lambda x: M-x.min() if len(x) else np.nan)(serit(kes(P, ix, y, s), 12))
    gv0 = gov & (w.max(1) < .3); ust = [dr(H+N*u, gv0) for u in (.5, .6, .7, .8, .9)]; al = [dr(H+N*u, gv0) for u in (-.35, -.25, -.15)]; bs = [dr(c+d, w.max(1) >= .3) for d in (-8, -4, 0, 4)]
    R["yuk"] = False
    if not poz and not np.isnan(ust).all() and not np.isnan(al).all():
        s = (m[:, 0] < M-YUK-1) & (m[:, 1] > H+.35*N) & (m[:, 1] < R["boyun_y"]); a = np.linalg.norm(np.cross(T[s, 1]-T[s, 0], T[s, 2]-T[s, 0]), axis=1)
        kol = (a*wk[ix].mean(1)[s]).sum()/max(a.sum(), 1e-6); R["yuk"] = bool(np.nanmedian(ust) > 20.8 and np.nanmedian(ust)-np.nanmin(al) > 11 and np.nan_to_num(bs).max() < 20 and kol < .15)
    R["prof"] = pr; return R

def _is(a): return a[1], olc("%s/%s.bin" % a[:2], a[2])
def hepsi(kok, poz):
    ads = sorted(x[:-4] for x in os.listdir(kok) if x.endswith(".bin"))
    with mp.Pool(2) as p: return dict(p.imap(_is, [(kok, a, poz) for a in ads], chunksize=8))

def dolu(v): i = np.arange(len(v)); m = ~np.isnan(v); return np.interp(i, i[m], v[m])
def ense(r): return min(max(r["ense_ham"], KAFA[0]), KAFA[1])
def sonuc(R, I):
    """boşta duruşta (I) kulak ve duvar; R: aynı ağın dinlenmesi (omuz kütlesi eklemle taşınır)"""
    m0 = I["eklem_x"]+R["omuz_x"]-R["eklem_x"]; P = np.array(I["prof"]); u = np.arange(15)/12; b = np.maximum(dolu(P[:, 1]), m0-GOVDE)
    return I["goz_x"]-.5*(.53*ense(R)+R["goz_x"]-R["bas_x"])-m0, I["goz_x"]-ense(R)-b[(u > .4) & (u < .92)].min()

def par(ad, R, D, I):
    """R: alanın uygulandığı dinlenme (DIK0), D/I: oyundaki dinlenme/boşta"""
    r = dict(R); kul, duv = sonuc(D, I); hd, hk = HEDEF[ad in YASLI]; M = r["omuz_x"]; P = np.array(r["prof"]); yh, yn = r["kalca_y"], r["boyun_y"]
    Y = yh+KH*(yn-yh); xb = np.maximum(np.interp(Y, P[:, 0], dolu(P[:, 1])), M-GOVDE); xf = np.maximum(np.interp(Y, P[:, 0], dolu(P[:, 2])), xb+12)
    S = float(np.clip(max(kul-hk, min(.45*(duv-hd), kul+1.5)), 0, 8.)); derin = (xf-xb)[(KH > .4) & (KH < .9)].mean()
    B = float(np.clip(duv-S-hd, 0, min(8.5, .19*derin))); r.update(S=S, B=B, C=float(np.interp(derin, [30., 42.], [1.2, .2])), U=1.); g = gv(r, Y); m = (KH > .4) & (KH < .92); bT = xb[m].min()+B
    # KALÇA payı: oyundaki boşta duruşta ceketin/kaftanın arkası sırttan en çok ETEK cm geride kalsın (sırt öne gelince etek arkada fırlıyordu)
    Q = np.array(I["prof"]); u = np.arange(15)/12; qb = dolu(Q[:, 1]); kal = float(np.clip(qb[(u > .4) & (u < .92)].min()+B-ETEK-qb[0], .4*B, B))
    # SIRT: kürek hizasından (bT) ense yakasına yumuşak yay; altında kalçaya sönen öne itiş
    un = 1.12; xn = max(np.interp(un, KH, xb)-S*np.interp(un, KH, g), bT); yay = bT+(xn-bT)*np.clip((KH-.62)/(un-.62), 0, 1.15)**1.8
    ust = yay-xb; ust = np.where(KH < .75, np.maximum(ust, 0), ust)      # çukur bel geriye itilmez
    alt = np.where(KH < 0, kal*ss(-.5, 0, KH), lerp(kal, B, np.clip(KH/.6, 0, 1)))
    db = lerp(alt, ust, ss(.45, .7, KH))
    db = np.convolve(np.r_[db[0], db, db[-1]], [.25, .5, .25], "valid"); db = np.maximum(db, -S); db[0] = 0
    if R["yuk"]: xb = np.maximum(xb, M-YUK); db = np.minimum(db, 0); r["yx"] = M-YUK      # yükün altındaki sırt da yükle birlikte yerinde
    r.update(xb=xb.tolist(), xf=xf.tolist(), db=db.tolist(), kul=kul, duv=duv, kal=kal, dv=float(ss(90, 200, R["duvak"])), cene_y=float(max(r["goz_y"]-1.55*r["yuz_d"], yn)))
    if ad in AZ: r.update(S=S*AZ[ad], U=AZ[ad], C=r["C"]*AZ[ad], db=[x*AZ[ad] for x in r["db"]])
    return r

BAS = '''extends RefCounted
## ÜRETİLDİ: tools/model/durus_olc.py (158 kadro modelinin oyundaki ağından ölçü). Elle düzenleme; aracı koşun. Birim 1e-4 model birimi.
## s: kafanın geri, u: yukarı taşınması; c: göğsün açılması; xb/xf: gövdenin arka/ön yüzü (Spine02'den öne), db: sırtın öne itişi (15 düğüm,
## kalça -0,5 … boyun kökü 1,25); oz ex ey: omuz eklemi (yana, öne, yukarı); cy: çene altı; dv: enseden inen duvak (%); yx: sırttaki sert yükün başladığı yer (varsa); cm: 1 cm (1e-6); im: Head ve Spine02 yüksekliği (bayat veri denetimi)
const M := {
'''
def yaz(kok, cikti):
    if not os.path.exists(kok+"/olcu.json"):      # yeni döküm alınınca silinir
        json.dump([hepsi(kok+"/ham", 0), hepsi(kok+"/dur", 0), hepsi(kok+"/dur", 1)], open(kok+"/olcu.json", "w"))
    R, D, I = json.load(open(kok+"/olcu.json")); o = [BAS]
    for ad in sorted(R):
        p = par(ad, R[ad], D[ad], I[ad]); n = lambda x: int(round(x/p["cm"]*1e4)); l = lambda v: "[%s]" % ", ".join(str(n(x)) for x in v)
        o.append('\t"%s": {"s": %d, "u": %d, "c": %d, "oz": %d, "ex": %d, "ey": %d, "cy": %d, "dv": %d, "cm": %d, "im": [%d, %d], %s"xb": %s, "xf": %s, "db": %s},\n' % (ad,
            n(p["S"]), n(p["U"]), n(p["C"]), n(p["omuz_z"]), n(p["eklem_x"]), n(p["eklem_y"]), n(p["cene_y"]), round(100*p["dv"]), round(1e6/p["cm"]), n(p["bas_y"]), n(p["s2_y"]), '"yx": %d, ' % n(p["yx"]) if p["yuk"] else "", l(p["xb"]), l(p["xf"]), l(p["db"])))
    o.append("}\n"); open(cikti, "w").write("".join(o))

if __name__ == "__main__":
    if sys.argv[1] == "yaz":
        yaz(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../scripts/npc/g_deri_durus_veri.gd"))
    else:      # bak <önce> <sonra>
        V = [(hepsi(k, 0), hepsi(k, 1)) for k in sys.argv[2:]]; ads = sorted(set.intersection(*[set(v[0]) for v in V])); T = np.array([[sonuc(v[0][a], v[1][a]) for a in ads] for v in V])
        for i, k in enumerate(sys.argv[2:]):
            for j, n in enumerate(("kulak", "duvar")): print(k, n, np.round(np.percentile(T[i, :, j], [0, 5, 25, 50, 75, 95, 100]), 1))
        s = T[-1]; print("sınır dışı:", [(a, round(float(s[i, 0]), 1), round(float(s[i, 1]), 1)) for i, a in enumerate(ads) if s[i, 0] > 2 or s[i, 1] > (5 if a in YASLI else 4)])
        json.dump({a: T[:, i].round(2).tolist() for i, a in enumerate(ads)}, open(sys.argv[-1]+"/bak.json", "w"))      # model → [[kulak, duvar] önce, sonra]
