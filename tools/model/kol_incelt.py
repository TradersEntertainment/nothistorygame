#!/usr/bin/env python3
"""kol_incelt.py <girdi.glb> <cikti.glb> [--yan L_,R_] [--kuru]
Kol kesitine eksen boyunca incelen bir TAVAN koyar (kesit kendi düzleminde, kesit başına tek katla küçülür;
katmanlar iç içe kalır). Topoloji, UV, renk, ağırlıklar ve doku değişmez; yalnız konum ve normal.
Nihat2 (inceleme15 17_buro_nihat_konus_*, *_3yan: "üst kol balon, ön kol kalın kısa boru"; 10a_nihat_*_2oyuncu: "el yenden
doğrudan çıkıyor, tabanca eli"): üst kol 11,3 %H boyda 10-11 %H en (öbür kadro 9-10), ön kol bilekte incelmiyor (derinlik
8,8 %H boydan boya; asker_yeniceri/hikmet 7,4-7,8), yen ağzı / el eni oyunda (el_k ile) 1,55 (asker_yeniceri 1,22, fatih 1,0-1,1).
Ölçü KESİT MERKEZİ çevresinde: eklem ekseni nihat2'de kesitin kenarından geçiyor (w16 profil2'nin eklem çevresi yarıçapı
dışmerkezli kesitte 0,4-10,7 %H arası dağılıyor; w17 kes_bak). Tekdüze kol çarpanı (w16 W16D_KOL_) iç yüzü de çeker (kol-
gövde boşluğu açılır) ve ön kolu bilekte inceltmez: reddedildi.
  1. Parça başına çerçeve (üst kol: Upperarm -> Forearm, ön kol: Forearm -> Hand); "yukarı" = dünya yukarısının eksene dik
     bileşeni (T-pozda kolun üstü; kol inince dışa döner, w16 genlik), "yan" = eksen x yukarı.
  2. Kesit (eksene dik düzlem, üç köşesi de kolda üçgenler): sınır kutusu merkezi, merkez çevresinde 24 açı diliminin en
     büyük yarıçap ortalaması r_m ve en alt nokta (iç yüz).
  3. s(t) = hedef(t) / r_m(t) (en çok 1). Kesit, yukarı ekseninde merkez ile kesit altı arasındaki dayanağa (λ; 1 = iç yüz)
     doğru küçülür: kol inince gövdeye bakan yan yerinde kalır, kol-gövde boşluğu açılmaz. Ön kolda λ bilekte 0,5'e iner
     (yen ağzı elin çevresinde kalsın). Omuz başında (eksik kesit) değerler ilk güvenilir kesitle sürer.
     Parça uçlarında smoothstep rampası; köşenin kol kemiklerine ağırlığı kadar uygulanır (omuz/gövde karışık köşeler az).
     Ön kolun rampası elin avucundan önce biter: parmak ve avuç köşeleri (Kavrama.parmak_olc) değişmez.
  4. Normal: dönüşümün Jacobian'ının ters devriğiyle.
Çıktı denetimi: konum/normal dışındaki tüm öznitelikler ve indeksler birebir; yeniden okunan konum eşit."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import oku, acc, yaz
from el_onar import yerinde

KOL = ["Upperarm", "UpperarmTwist01", "UpperarmTwist02", "Forearm", "ForearmTwist01", "ForearmTwist02", "Hand"]
# Parçalar: (ad, baş kemik, son kemik, dayanak düğümleri, hedef r_m düğümleri, rampa (0'dan tama, tamdan 0'a; eksen oranı),
#            güvenilir kesit başı). Düğümler (t, değer) parçalı doğrusal.
#  Dayanak λ (yukarı ekseninde kesit merkezi ile kesit altı arası; 1 = iç yüz yerinde, 0 = merkez): kol inince T-pozun altı
#   gövdeye bakar; iç yüz yerinde kalırsa kol-gövde boşluğu açılmaz.
#  Üst kol: λ 1 (iç yüz). Hedef 4,1 (t 0,25-0,5: omuz altı şişlik) -> 4,0 (dirsek). nihat2 r_m L 5,3 -> 4,8, R 5,5 -> 4,8;
#   asker_yeniceri 4,8 -> 4,2, hikmet 5,3 -> 4,6 (12,8 %H boyda; nihat2 11,3-11,9). w17 ilk tur 4,5 -> 4,1 doğrusal oyunda
#   (10a goster 3yan, d2v) "balon büyük ölçüde duruyor" dedirtti: omuz altı s 0,83 kaldı ve t<0,25 (eksik kesit, r_m küçük
#   ölçülüyor) s 1,00 idi -> omuzdan kola basamak. Şimdi omuz altı s ~0,77-0,80; t < güvenilir baş (0,25) kesit değerleri
#   (s, iç yüz, merkez) 0,25'tekiyle sürer, omuz geçişini rampa ve köşenin kol ağırlığı yumuşatır.
#  Ön kol: λ 1 (t 0-0,6) -> 0,5 (bilek). w17 ilk tur merkez dayanaklıydı: ön kol ortası/bilekte boşluk +0,6..0,73 %H arttı
#   (d2v bosluk4; sınır +0,3). Bilekte 0,5: yen ağzı elin çevresinde en çok ~0,3 %H kayar (yen ağzı merkezli kalsın diye
#   tümüyle iç yüze dayanmıyor). Hedef 4,2 -> 3,3: nihat2 4,7 -> 4,0 (bilekte incelmiyor); asker_yeniceri 4,1 -> 2,9-3,0,
#   hikmet 4,4 -> 3,2-3,4. Rampa: dirsekte 0 -> 0,2'de tam; bilekte (t=1) tam -> el kökünde (t=1,25 ≈ bilekten 3 cm:
#   başparmak kökü) 0; manşet ve bilek teni yenle birlikte aynı katla incelir (sonra manset_dolgu inceltilmiş yüzden okur).
PARCA = [
    ("ust", "Upperarm", "Forearm", ((0.0, 1.0), (1.0, 1.0)), ((0.25, 4.1), (0.5, 4.1), (1.0, 4.0)), (0.0, 0.2, 0.95, 1.1), 0.25),
    ("on", "Forearm", "Hand", ((0.0, 1.0), (0.6, 1.0), (1.0, 0.5)), ((0.0, 4.2), (1.0, 3.3)), (0.0, 0.2, 1.0, 1.25), 0.0),
]
# Dilim aralığı (eksen oranı) ve kesite giren üçgen eşiği: üç köşenin de kola ağırlığı > 0,5 (w16 profil2/kol_sec)
DILIM = 0.05
KOL_ESIK = 0.5
# s alt sınırı: daha ince kesit katman (yen-gömlek-ten) sıkışması doğurur
S_MIN = 0.7


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


def kemik(j, b):
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    return ad, {a: k for k, a in enumerate(ad)}, np.array([np.linalg.inv(m) for m in ibm])


def kesit(Q, IX, sec, tb):
    """Q: (n,3) yerel (t oranı, yukarı, yan; birim). Eksene dik düzlemlerle üçgen kesiti -> her tb için kesit merkezi
    (yukarı, yan), merkez çevresi r_m ve iç yüz (en alt yukarı değeri); kesit yoksa nan"""
    out = np.full((len(tb), 4), np.nan)
    T = IX[sec[IX].all(1)]
    for i, t0 in enumerate(tb):
        d = Q[T, 0] - t0
        sg = np.sign(d)
        k = (sg.max(1) > 0) & (sg.min(1) < 0)
        T_, d_ = T[k], d[k]
        P = []
        for e0, e1 in ((0, 1), (1, 2), (2, 0)):
            q = np.sign(d_[:, e0]) != np.sign(d_[:, e1])
            u = d_[q, e0] / (d_[q, e0] - d_[q, e1])
            P.append(Q[T_[q, e0]] + (Q[T_[q, e1]] - Q[T_[q, e0]]) * u[:, None])
        P = np.concatenate(P)
        if len(P) < 6:
            continue
        cu = (P[:, 1].max() + P[:, 1].min()) / 2; cs = (P[:, 2].max() + P[:, 2].min()) / 2
        r = np.hypot(P[:, 1] - cu, P[:, 2] - cs)
        s24 = (np.arctan2(P[:, 2] - cs, P[:, 1] - cu) % (2 * np.pi) / (2 * np.pi) * 24).astype(int) % 24
        mx = np.array([r[s24 == k_].max() if (s24 == k_).any() else np.nan for k_ in range(24)])
        out[i] = [cu, cs, np.nanmean(mx), P[:, 1].min()]
    return out


def doldur(x):
    i = np.arange(len(x)); ok = np.isfinite(x)
    return np.interp(i, i[ok], x[ok]) if ok.any() else np.zeros_like(x)


def rampa_f(t, rampa):
    return np.minimum(smooth((t - rampa[0]) / (rampa[1] - rampa[0])), smooth((rampa[3] - t) / (rampa[3] - rampa[2])))


def parca_incelt(V, N, J, W, IX, ki, Bm, y, parca, H):
    ad_, bas, son, dayanak, hedef, rampa, guven = parca
    S = Bm[ki[y + bas]][:3, 3]; E = Bm[ki[y + son]][:3, 3]
    L = np.linalg.norm(E - S); ax = (E - S) / L
    up = np.array([0.0, 1.0, 0.0]); up -= ax * (up @ ax); up /= np.linalg.norm(up)
    Rm = np.array([ax, up, np.cross(ax, up)])
    def yerel(X):
        Q = (X - S) @ Rm.T
        Q[:, 0] /= L
        return Q
    kem = [ki[y + n] for n in KOL if (y + n) in ki]
    wk = np.clip((np.isin(J, kem) * W).sum(1), 0.0, 1.0)
    sec = wk > KOL_ESIK
    Q0 = yerel(V)
    t = Q0[:, 0]
    f = rampa_f(t, rampa) * wk
    tb = np.arange(rampa[0] - DILIM, rampa[3] + DILIM + 1e-9, DILIM)
    k0 = kesit(Q0, IX, sec, tb)
    cu, cs, rm, ua = (doldur(k0[:, i]) for i in range(4))
    hd = np.interp(tb, [x for x, _ in hedef], [y_ for _, y_ in hedef]) / 100.0 * H
    s_b = np.clip(hd / np.maximum(rm, 1e-9), S_MIN, 1.0)
    # güvenilir kesitten önce (omuz başı: kesit gövdeyle birleşik, r_m eksik ölçülür) değerler baştaki kesitle sürer
    ig = np.searchsorted(tb, guven - 1e-9)
    for x in (s_b, cu, cs, ua):
        x[:ig] = x[ig]
    lam = np.interp(tb, [x for x, _ in dayanak], [y_ for _, y_ in dayanak])
    au_b = cu - lam * (cu - ua)
    av_b = cs
    s_t = np.interp(t, tb, s_b); au = np.interp(t, tb, au_b); av = np.interp(t, tb, av_b)
    se = 1.0 - f * (1.0 - s_t)
    Qn = Q0.copy()
    Qn[:, 1] = au + se * (Q0[:, 1] - au)
    Qn[:, 2] = av + se * (Q0[:, 2] - av)
    Vx = Qn.copy(); Vx[:, 0] *= L
    Vn = Vx @ Rm + S
    # Normal: J^{-T} n (yerel; x = t·L); se, au, av'nin t türevi sayısal
    dt = 1e-3
    se_x = ((1.0 - rampa_f(t + dt, rampa) * wk * (1.0 - np.interp(t + dt, tb, s_b))) - se) / (dt * L)
    au_x = (np.interp(t + dt, tb, au_b) - au) / (dt * L)
    av_x = (np.interp(t + dt, tb, av_b) - av) / (dt * L)
    Jm = np.zeros((len(V), 3, 3))
    Jm[:, 0, 0] = 1.0
    Jm[:, 1, 0] = au_x * (1 - se) + se_x * (Q0[:, 1] - au)
    Jm[:, 1, 1] = se
    Jm[:, 2, 0] = av_x * (1 - se) + se_x * (Q0[:, 2] - av)
    Jm[:, 2, 2] = se
    Nl = N @ Rm.T
    Nn_l = np.einsum("nji,nj->ni", np.linalg.inv(Jm), Nl)
    Nn_l /= np.linalg.norm(Nn_l, axis=1, keepdims=True) + 1e-12
    degisen = f > 1e-6
    Nn = N.copy(); Nn[degisen] = (Nn_l @ Rm)[degisen]
    Vn = np.where(degisen[:, None], Vn, V)
    k1 = kesit(yerel(Vn), IX, sec, tb)
    gor = (tb >= 0.0) & (tb <= 1.0 + 1e-9)
    return Vn, Nn, dict(tb=tb[gor], once=k0[gor, 2] / H * 100, sonra=k1[gor, 2] / H * 100, hedef=hd[gor] / H * 100,
                        ic_once=k0[gor, 3] / H * 100, ic_sonra=k1[gor, 3] / H * 100, s=s_b[gor], kose=int(degisen.sum()),
                        kayma=float(np.linalg.norm(Vn - V, axis=1).max()))


def main(argv):
    girdi, cikti = argv[0], argv[1]
    def arg(a, v):
        return argv[argv.index(a) + 1] if a in argv else v
    yanlar = arg("--yan", "L_,R_").split(",")
    j, b = oku(girdi)
    assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1
    pr = j["meshes"][0]["primitives"][0]
    at = pr["attributes"]
    once = {k: acc(j, b, v).copy() for k, v in at.items()}
    once["IX"] = acc(j, b, pr["indices"]).copy()
    V = once["POSITION"].astype(float); N = once["NORMAL"].astype(float)
    J = once["JOINTS_0"].astype(int); W = once["WEIGHTS_0"].astype(float)
    IX = once["IX"].astype(int).reshape(-1, 3)
    H = V[:, 1].max() - V[:, 1].min()
    _, ki, Bm = kemik(j, b)
    for y in yanlar:
        for p in PARCA:
            V, N, r = parca_incelt(V, N, J, W, IX, ki, Bm, y, p, H)
            print("KOLINCELT %s%s kose=%d kayma_max=%.4f (t %s)" % (y, p[0], r["kose"], r["kayma"], " ".join("%4.2f" % x for x in r["tb"])))
            for nm in ("once", "sonra", "hedef", "ic_once", "ic_sonra", "s"):
                print("KOLINCELT %s%s %-8s %s" % (y, p[0], nm, " ".join("%4.2f" % x if nm == "s" else "%4.1f" % x for x in r[nm])))
    if "--kuru" in argv:
        return 0
    yerinde(j, b, at["POSITION"], V.astype(np.float32))
    yerinde(j, b, at["NORMAL"], N.astype(np.float32))
    pa = j["accessors"][at["POSITION"]]
    pa["min"] = [float(x) for x in V.min(0)]
    pa["max"] = [float(x) for x in V.max(0)]
    gecici = cikti + ".gecici"
    yaz(gecici, j, b)
    j2, b2 = oku(gecici)
    p2 = j2["meshes"][0]["primitives"][0]
    hata = []
    for k in at:
        x = acc(j2, b2, p2["attributes"][k])
        if k in ("POSITION", "NORMAL"):
            if len(x) != len(once[k]):
                hata.append(k + " sayi")
        elif not np.array_equal(x, once[k]):
            hata.append(k + " degisti")
    if not np.array_equal(acc(j2, b2, p2["indices"]), once["IX"]):
        hata.append("indeks")
    if np.abs(acc(j2, b2, p2["attributes"]["POSITION"]).astype(float) - V).max() > 1e-6:
        hata.append("konum")
    if hata:
        os.remove(gecici)
        print("KOLINCELT HATA", hata, "yazilmadi")
        return 2
    os.replace(gecici, cikti)
    print("KOLINCELT TAMAM")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
