#!/usr/bin/env python3
"""agizR (C): model başına O/U köşe derinliği (tools/agiz/kose_sinir.py kalıbı). POZ agiz_o "Agiz" ötelemesi kadro geneli
(0,16 öne, −0,26 içe; G33h r3) yerine model başına olcu.json "kose_on" / "kose_ic" (tools/yuz/sayfa.py poz_karisim ve
scripts/npc/g_deri_yuz.gd _uygula ikisi de okur; yoksa POZ değeri).
Her model için:
  taban = (0,16, −0,26) ile O/U pozlarında (vz_O, vz_U, agiz_o × 0, ±45, ±90; G33d YUZTASMA tanımı) poz başına taşma;
  her içe değeri IC (−0,26 … −0,18) için, poz başına taşmayı tabanın ÜSTÜNE ÇIKARMAYAN en büyük öne değeri (≤ 0,40);
  bu çiftlerden O ve U ±14° ve ±28° (yakın çekim kamerası 0,25 / 0,5 rad; agizR tur 2) çevrimdışı çizimde açıklık
  asimetrisi D'nin (|Al − Ar| / A, agizO deneme_ou.py tanımı) en büyüğünü en aza indiren seçilir (eşitlikte içe −0,26'ya
  yakın olan); O önden yükseklik/en tabanın YUVARLAK_ESIK'inden (0,95; tur 1: 0,9 — kör inceleme tur 1 nihat "O yayvan
  oval", hikmet "O yana eğik") aşağı düşen çift seçilmez. --kb=<G33h r3 kose_beyaz.txt>: seçilen çiftin köşe beyazı
  (tools/agiz/kose_beyaz33g.py "sonra" ölçüsü, bellekte) modelin r3 değerini aşarsa D sırasıyla sonraki aday denenir.
  Seçilen değer tabanla aynıysa (0,16, −0,26) olcu.json'a alan yazılmaz.
  python3 -I tests/_agizR/kose_ou.py [--is=N] [--yaz] [--json=çıktı.json] [ad ...]     (boş: bütün yüzlü kadro)
  python3 -I tests/_agizR/kose_ou.py --jsondan=çıktı.json --yaz     (yeniden hesaplamadan önceki --json çıktısını yazar)
  --koru=<önceki json>:<ad,...>  bu modellerde önceki turun seçimi (aday listesindeyse) korunur
  python3 -I tests/_agizR/kose_ou.py --adaydan=önceki.json [--kb=r3_kose_beyaz.txt] --json=yeni.json  (YUZTASMA'yı
      artırmayan adaylar önceki koşunun "aday" listesinden; yalnız D/yuvarlaklık/köşe beyazı yeniden)
Satır: KOSEOU model=<ad> on=<x> ic=<z> taban_tasma=<px> secilen_tasma=<px> D_once=<d> D_sonra=<d> ..."""
import copy, json, os, sys, time
from multiprocessing import Pool
K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(K, "tools", "yuz")); sys.path.insert(0, os.path.join(K, "tools", "model"))
sys.path.insert(0, os.path.join(K, "tools", "agiz")); sys.path.insert(0, os.path.join(K, "tests", "_agiz33g"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np  # noqa: E402
import ortak  # noqa: E402
from ortak import yukle, doku, cizdoku, ON, rot_y  # noqa: E402
from sayfa import uygula, poz_karisim  # noqa: E402
import tasma_denetim as TD  # noqa: E402

TABAN = (0.16, -0.26)
ONLER = [0.40, 0.36, 0.32, 0.28, 0.24, 0.20, 0.16]
ICLER = [-0.26, -0.24, -0.22, -0.20, -0.18]
D_ACI = (14, -14, 28, -28)
YUVARLAK_ESIK = 0.95
ADAYDAN = {}
KB_R3 = {}
KORU = {}
OU = ("vz_O", "vz_U", "agiz_o")
ACILAR = (0, 45, -45, 90, -90)
SP = json.load(open(os.path.join(K, "tools", "agiz", "statik_poz.json")))


def kur(olc, on, ic):
    o = dict(olc)
    o["kose_on"] = on
    o["kose_ic"] = ic
    return o


def tasma_poz(ad, o):
    """O/U pozlarında poz başına taşma (5 açı toplamı)"""
    r = {}
    for pz in OU:
        s = TD.denetle(ad, o, secim=[(pz, a) for a in ACILAR])
        r[pz] = 0 if s is None else s[0] + s[1]
    return r


def poz_ag(o, p):
    sp = SP[p]
    ag = {"agiz_ac": float(sp[0]), "agiz_o": float(sp[1]), "agiz_e": float(sp[2])}
    ko = float(o.get("kose_o", 1.0)); ke = float(o.get("kose_e", 1.0)); ca = float(o.get("cene_a", 0.8))
    return {k: (x * ko if k == "agiz_o" else x * ke if k == "agiz_e" else x * ca) for k, x in ag.items() if x > 0}


def aciklik(tid, deri):
    """agizO deneme_ou.py ile aynı: deri dışı üçgen pikselleri (ağız içi) bbox ortasına göre sol/sağ alan asimetrisi"""
    m = tid >= deri
    ys, xs = np.nonzero(m)
    if len(xs) < 5:
        return dict(px=int(len(xs)), D=0.0, yuk_en=0.0)
    cx = 0.5 * (xs.min() + xs.max())
    al = (xs < cx).sum(); ar = (xs > cx).sum()
    return dict(px=int(len(xs)), D=round(float(abs(al - ar) / len(xs)), 3),
                yuk_en=round(float((ys.max() - ys.min() + 1) / (xs.max() - xs.min() + 1)), 3))


def ciz(ad, o, m, tex, pz, aci, boy=300):
    g = m["g31b"]; ipd = float(o["ipd"])
    ust = np.array(g["dudak_ust"]); alt = np.array(g["dudak_alt"])
    mc = 0.5 * (m["P"][ust[len(ust) // 2]] + m["P"][alt[len(alt) // 2]])
    deri = int(g.get("rulo_tri", [len(m["I"])])[0])
    P2 = uygula(m, poz_karisim(ad, o, poz_ag(o, pz)))
    R = ON @ rot_y(aci).T; q = mc @ R.T; olc = 0.75 * ipd
    img, tid, _ = cizdoku(P2, m["I"], m["UV"], tex, R, (q[0], q[1] + 0.05 * ipd), olc, boy=boy, isik=True, vc=m["C"])
    return img, aciklik(tid, deri)


def d_olc(ad, o, m, tex):
    r = {}
    for pz in ("O", "U"):
        for aci in D_ACI + (0,):
            r["%s%+d" % (pz, aci)] = ciz(ad, o, m, tex, pz, aci)[1]
    dmax = max(r["%s%+d" % (pz, a)]["D"] for pz in ("O", "U") for a in D_ACI)
    return r, dmax


def kb_olc(ad, on, ic):
    """köşe beyazı (kose_beyaz33g "sonra", bellekte; tests/_agizR/kose_beyaz_aday.py)"""
    import importlib.util
    sp = importlib.util.spec_from_file_location("kbaday", os.path.join(K, "tests", "_agizR", "kose_beyaz_aday.py"))
    kb = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(kb)
    return kb.sonra(ad, None if (on, ic) == TABAN else on, None if (on, ic) == TABAN else ic)[0]


def bir(ad):
    t0 = time.time()
    olc = dict(json.load(open(TD.OLCU))[ad])
    try:
        m = yukle(ad); tex = doku(m)
        r0, d0 = d_olc(ad, kur(olc, *TABAN), m, tex)
        aday = []
        if ad in ADAYDAN:
            onc = ADAYDAN[ad]
            taban = onc["taban_poz"]
            for on, ic in onc["aday"]:
                aday.append((on, ic, None))
        else:
            taban = tasma_poz(ad, kur(olc, *TABAN))
            for ic in ICLER:
                for on in ONLER:
                    if on <= TABAN[0] and ic == TABAN[1]:
                        break
                    t = tasma_poz(ad, kur(olc, on, ic))
                    if all(t[p] <= taban[p] for p in OU):
                        aday.append((on, ic, t))
                        break
        sira = []
        for on, ic, t in aday:
            r, d = d_olc(ad, kur(olc, on, ic), m, tex)
            if r["O+0"]["yuk_en"] < YUVARLAK_ESIK * r0["O+0"]["yuk_en"]:
                continue
            if d < d0 - 1e-9:
                sira.append((d, -ic, on, ic, t, r))
        sira.sort(key=lambda x: (x[0], x[1]))
        en = (TABAN[0], TABAN[1], taban, r0, d0)
        kb_not = None
        for d, _, on, ic, t, r in sira:
            if ad in KB_R3:
                kb = kb_olc(ad, on, ic)
                if kb > KB_R3[ad]:
                    kb_not = (kb_not or []) + [[on, ic, kb]]
                    continue
            en = (on, ic, t if t is not None else taban, r, d)
            break
        on, ic, t, r, d = en
        return dict(model=ad, on=on, ic=ic, taban_tasma=sum(taban.values()), secilen_tasma=sum(t.values()),
                    taban_poz=taban, secilen_poz=t, D_once=d0, D_sonra=d, aday=[(a, b) for a, b, _ in aday],
                    O_yuk_en_once=r0["O+0"]["yuk_en"], O_yuk_en_sonra=r["O+0"]["yuk_en"],
                    ayrinti_once={k: v["D"] for k, v in r0.items()}, ayrinti_sonra={k: v["D"] for k, v in r.items()},
                    kb_red=kb_not, sure=round(time.time() - t0, 1))
    except Exception as ex:
        return dict(model=ad, hata=repr(ex), on=TABAN[0], ic=TABAN[1])


def main():
    isci = 2; yaz = False; js = None; adlar = []; jsondan = None
    for a in sys.argv[1:]:
        if a.startswith("--is="):
            isci = int(a[5:])
        elif a.startswith("--jsondan="):
            jsondan = a[10:]
        elif a == "--yaz":
            yaz = True
        elif a.startswith("--json="):
            js = a[7:]
        elif a.startswith("--adaydan="):
            ADAYDAN.update(json.load(open(a[10:])))
        elif a.startswith("--koru="):
            # --koru=<önceki tur json>:<ad,ad...>: bu modellerde önceki turun seçimi korunur (kör incelemede o seçimle
            # iyileşen konuşmacı; ör. agizR r1 fatih_yakin 6/6/5 → 8/8/6). Önceki seçim YUZTASMA uygun aday listesinde
            # değilse korunmaz.
            kf, ka = a[7:].rsplit(":", 1)
            KORU.update({k: v for k, v in json.load(open(kf)).items() if k in ka.split(",")})
        elif a.startswith("--kb="):
            for ln in open(a[5:]):
                if ln.startswith("KOSEBEYAZ model="):
                    f = dict(x.split("=", 1) for x in ln.split()[1:] if "=" in x)
                    KB_R3[f["model"]] = int(f["sonra"])
        else:
            adlar.append(a)
    olcu = json.load(open(TD.OLCU))
    adlar = adlar or sorted(a for a, r in olcu.items() if r.get("yuz"))
    sonuc = {}
    if jsondan:
        sonuc = json.load(open(jsondan))
        adlar = []
    with Pool(isci) as pl:
        for r in pl.imap(bir, adlar):
            sonuc[r["model"]] = r
            if "hata" in r:
                print("KOSEOU_HATA model=%s %s" % (r["model"], r["hata"]), flush=True)
                continue
            print("KOSEOU model=%s on=%.2f ic=%.2f taban_tasma=%d secilen_tasma=%d D_once=%.3f D_sonra=%.3f O_yuk_en=%.3f>%.3f aday=%s sure=%s" % (
                r["model"], r["on"], r["ic"], r["taban_tasma"], r["secilen_tasma"], r["D_once"], r["D_sonra"],
                r["O_yuk_en_once"], r["O_yuk_en_sonra"], r["aday"], r["sure"]), flush=True)
    for ad, k in KORU.items():
        r = sonuc.get(ad)
        if r is None or "hata" in r:
            continue
        on, ic = k["on"], k["ic"]
        if (on, ic) != TABAN and [on, ic] not in [list(x) for x in r["aday"]]:
            print("KOSEOU_KORU model=%s %.2f/%.2f aday değil → korunmadı" % (ad, on, ic), flush=True)
            continue
        print("KOSEOU_KORU model=%s %.2f/%.2f → %.2f/%.2f (önceki tur)" % (ad, r["on"], r["ic"], on, ic), flush=True)
        r["koru_secim"] = [r["on"], r["ic"]]
        r["on"], r["ic"] = on, ic
    if js:
        json.dump(sonuc, open(js, "w"), ensure_ascii=False, indent=1)
    if yaz:
        olc = json.load(open(TD.OLCU))
        n = 0
        for ad, r in sonuc.items():
            if "hata" in r:
                continue
            olc[ad].pop("kose_on", None); olc[ad].pop("kose_ic", None)
            if (r["on"], r["ic"]) != TABAN:
                olc[ad]["kose_on"] = r["on"]
                olc[ad]["kose_ic"] = r["ic"]
                n += 1
        json.dump(olc, open(TD.OLCU, "w"), ensure_ascii=False, indent=1)
        print("KOSEOU_YAZ model=%d degisen=%d (sonra: python3 tools/yuz/veri.py)" % (len(sonuc), n))


if __name__ == "__main__":
    main()
