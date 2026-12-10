#!/usr/bin/env python3
"""onkol_onar.py <girdi.glb> <cikti.glb> [--yan L_,R_] [--rampa 0.25] [--kuru]
Ön kol deri ağırlıklarını sağlam modellerin dağılımına getirir. Fatih (0.99.144, sahibi: "Fatih'in eli hâlâ garip"):
ön kol köşelerinin (yeşil yen) %25-31'i bileğe dek omuz kemiğine (Upperarm) bağlıydı; sağlam modellerde (Nihat2, Hikmet)
bu pay ön kolun ortasında sıfıra iner. Dirsek bükülünce yen omuza doğru geri çekiliyor, bilek derisi elle yen arasında
uzun, ince, soluk bir boru gibi geriliyordu. El payı da bileğe dek 0 olup bilekte 0,53'e sıçrıyordu (kol uzatması ve
bilek bükümü bütün gerilmeyi tek halkaya topluyordu). Sağ ön kolda bacak bükülme kemiği payı da vardı (yürürken kol bacağa
çekilir). t: dirsekten (0) bileğe (1) ön kol ekseni boyunca.
  Köşeler: t 0..1,3 (bilek halkası ve el kökü dahil), kola bağlı (> 0,5). Etki kol ekseninden uzaklıkla söner: iç yen ve
  ten (r ≤ 0,06) tam, r ≥ 0,10 hiç (kaftanın geniş dış yeni üst koldan sarkar; bacak payı da onda kalır, yoksa dış yenle
  iç yen arasında kumaş yırtılıp sivri bir parça kemerin önüne çıkıyordu).
  1. Yabancı pay: t > 0,15'te bu kolun zincirinde olmayan kemiklerin (bacak, gövde) payı ön kola geçer.
  2. Üst kol payı tavanı: 0,5 · e^(-t/0,2) (sağlam modellerin dağılımı; < 0,02 ise 0). Artan pay ön kol kemiklerine.
  3. El rampası: t 0,65..1'de el payı (Hand + parmaklar) en az RAMPA · smoothstep((t-0,65)/0,35) (bilekte 0,25; Nihat'ın
     manşet tavanı 0,3'ün altında); eksik pay ön kol kemiklerinden alınır.
Ön kol kemiklerine geçen pay köşenin kendi ön kol kemiklerine oranla bölünür (yoksa t < 0,5 ForearmTwist01, değilse
ForearmTwist02; yoksa Forearm). En büyük 4 pay kalır, toplam 1. Ağ, köşe konumları, animasyonlar aynen kalır; dikiş
kopyaları aynı ağırlığı alır (denetlenir). Erişimciler yerinde yazılır (dosya boyu değişmez)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import oku, acc, yaz
from el_onar import yerinde

PARMAK = ["Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc"]
UST_TAVAN0 = 0.5
UST_UZUNLUK = 0.2
YABANCI_T = 0.15
EL_T0 = 0.65
R_TAM = 0.06        # kol ekseninden (model birimi): Fatih'in yeşil iç yeni ve bilek derisi 0,01-0,07
R_SIFIR = 0.10      # kaftanın geniş kırmızı dış yeni 0,10-0,24
T_SON = 1.3         # bilek halkası ve el kökü de (Fatih'in bilek köşelerinde %6-25 omuz payı)


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


def profil(V, J, W, kemik, E, ax, L, etiket):
    t = (V - E) @ ax / L
    sat = []
    for lo in np.arange(0.0, 1.3, 0.1):
        m = (t >= lo) & (t < lo + 0.1) & ((np.isin(J, kemik["kol"]) * W).sum(1) > 0.5)
        if m.sum() == 0:
            continue
        u = (np.isin(J, kemik["ust"]) * W).sum(1)[m].mean()
        e = (np.isin(J, kemik["eltaraf"]) * W).sum(1)[m].mean()
        y = (1.0 - (np.isin(J, kemik["kol"]) * W).sum(1))[m].mean()
        sat.append("%.1f:u%.2f/e%.2f/y%.2f" % (lo, u, e, y))
    print("ONKOLONAR %s %s" % (etiket, " ".join(sat)))


def main(argv):
    girdi, cikti = argv[0], argv[1]
    yanlar = ["L_", "R_"]
    if "--yan" in argv:
        yanlar = argv[argv.index("--yan") + 1].split(",")
    rampa = float(argv[argv.index("--rampa") + 1]) if "--rampa" in argv else 0.25
    kuru = "--kuru" in argv
    j, b = oku(girdi)
    assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1
    pr = j["meshes"][0]["primitives"][0]
    V = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    jt = j["accessors"][pr["attributes"]["JOINTS_0"]]["componentType"]
    J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
    W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
    assert j["accessors"][pr["attributes"]["WEIGHTS_0"]]["componentType"] == 5126
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    ki = {a: k for k, a in enumerate(ad)}
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    B = {a: np.linalg.inv(ibm[k]) for k, a in enumerate(ad)}
    _, grp = np.unique(np.round(V, 6), axis=0, return_inverse=True)
    grp = grp.ravel()
    Jn, Wn = J.copy(), W.copy()
    for y in yanlar:
        if y + "Hand" not in ki or y + "Forearm" not in ki:
            print("ONKOLONAR %s kemik yok, atlandi" % y)
            continue
        kemik = {
            "ust": [ki[a] for a in ad if a.startswith(y) and a[len(y):].startswith("Upperarm")],
            "on": [ki[a] for a in ad if a.startswith(y) and a[len(y):].startswith("Forearm")],
            "eltaraf": [ki[a] for a in ad if a.startswith(y) and (a == y + "Hand" or any(a.startswith(y + p) for p in PARMAK))],
        }
        kemik["kol"] = kemik["ust"] + kemik["on"] + kemik["eltaraf"]
        on_set, ust_set, el_set, kol_set = (set(kemik[k]) for k in ("on", "ust", "eltaraf", "kol"))
        tw1 = ki.get(y + "ForearmTwist01", ki[y + "Forearm"])
        tw2 = ki.get(y + "ForearmTwist02", tw1)
        el_k = ki[y + "Hand"]
        E = B[y + "Forearm"][:3, 3]
        H = B[y + "Hand"][:3, 3]
        L = float(np.linalg.norm(H - E))
        ax = (H - E) / L
        t = (V - E) @ ax / L
        r = np.linalg.norm((V - E) - np.outer((V - E) @ ax, ax), axis=1)
        wk = (np.isin(J, kemik["kol"]) * W).sum(1)
        aday = np.nonzero((t > 0.0) & (t <= T_SON) & (wk > 0.5) & (r < R_SIFIR))[0]
        etki = 1.0 - smooth((r - R_TAM) / (R_SIFIR - R_TAM))
        profil(V, J, W, kemik, E, ax, L, y + " once")
        say = {"yabanci": 0, "ust": 0, "el": 0}
        for i in aday:
            ti = float(t[i])
            f = float(etki[i])
            d = {}
            for jj, ww in zip(J[i], W[i]):
                if ww > 1e-7:
                    d[int(jj)] = d.get(int(jj), 0.0) + float(ww)
            on_w = {k: w for k, w in d.items() if k in on_set}
            hedef = on_w if sum(on_w.values()) > 1e-6 else {(tw1 if ti < 0.5 else tw2): 1.0}
            hs = sum(hedef.values())

            def ona(miktar):
                for k, w in hedef.items():
                    d[k] = d.get(k, 0.0) + miktar * w / hs
            degisti = False
            # 1. yabancı
            if ti > YABANCI_T:
                yab = sum(w for k, w in d.items() if k not in kol_set)
                if yab * f > 1e-4:
                    for k in [k for k in d if k not in kol_set]:
                        d[k] *= 1.0 - f
                        if d[k] < 1e-6:
                            del d[k]
                    ona(yab * f)
                    say["yabanci"] += 1
                    degisti = True
            # 2. üst kol tavanı
            cap = UST_TAVAN0 * np.exp(-ti / UST_UZUNLUK)
            if cap < 0.02:
                cap = 0.0
            cap = f * cap + (1.0 - f) * 1.0
            u = sum(w for k, w in d.items() if k in ust_set)
            if u > cap + 1e-4:
                for k in [k for k in d if k in ust_set]:
                    d[k] *= cap / u
                    if d[k] < 1e-6:
                        del d[k]
                ona(u - cap)
                say["ust"] += 1
                degisti = True
            # 3. el rampası
            if ti > EL_T0:
                hedef_el = f * rampa * float(smooth((ti - EL_T0) / (1.0 - EL_T0)))
                e = sum(w for k, w in d.items() if k in el_set)
                o = sum(w for k, w in d.items() if k in on_set)
                eksik = min(hedef_el - e, o)
                if eksik > 1e-4:
                    for k in [k for k in d if k in on_set]:
                        d[k] *= (o - eksik) / o
                    d[el_k] = d.get(el_k, 0.0) + eksik
                    say["el"] += 1
                    degisti = True
            if not degisti:
                continue
            en = sorted(d.items(), key=lambda x: -x[1])[:4]
            tw = sum(w for _, w in en)
            Jn[i] = [x for x, _ in en] + [0] * (4 - len(en))
            Wn[i] = [w / tw for _, w in en] + [0.0] * (4 - len(en))
        profil(V, Jn, Wn, kemik, E, ax, L, y + " sonra")
        print("ONKOLONAR %s aday=%d yabanci=%d ust=%d el=%d" % (y, len(aday), say["yabanci"], say["ust"], say["el"]))
    # dikiş kopyaları aynı ağırlığı almalı
    fark = 0
    for g in np.unique(grp[np.nonzero((Jn != J).any(1) | (np.abs(Wn - W) > 1e-9).any(1))[0]]):
        uy = np.nonzero(grp == g)[0]
        a0 = {int(x): w for x, w in zip(Jn[uy[0]], Wn[uy[0]]) if w > 1e-7}
        for i in uy[1:]:
            ai = {int(x): w for x, w in zip(Jn[i], Wn[i]) if w > 1e-7}
            if set(ai) != set(a0) or max(abs(ai[k] - a0[k]) for k in a0) > 1e-5:
                fark += 1
    print("ONKOLONAR dikis_farki=%d degisen=%d" % (fark, int(((Jn != J).any(1) | (np.abs(Wn - W) > 1e-9).any(1)).sum())))
    if kuru:
        return 0
    yerinde(j, b, pr["attributes"]["JOINTS_0"], Jn.astype(np.uint16 if jt == 5123 else np.uint8))
    yerinde(j, b, pr["attributes"]["WEIGHTS_0"], Wn.astype(np.float32))
    gecici = cikti + ".gecici"
    yaz(gecici, j, b)
    j2, b2 = oku(gecici)
    p2 = j2["meshes"][0]["primitives"][0]
    W2 = acc(j2, b2, p2["attributes"]["WEIGHTS_0"]).astype(float)
    V2 = acc(j2, b2, p2["attributes"]["POSITION"]).astype(float)
    toplam = np.abs(W2.sum(1) - 1).max()
    print("ONKOLONAR agirlik_toplam_sapma=%.1e konum_farki=%.1e" % (toplam, np.abs(V2 - V).max()))
    if toplam > 1e-4 or not np.isfinite(W2).all() or np.abs(V2 - V).max() > 1e-6 or fark:
        os.remove(gecici)
        print("ONKOLONAR HATA cikti tutarsiz, yazilmadi")
        return 2
    os.replace(gecici, cikti)
    print("ONKOLONAR TAMAM")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
