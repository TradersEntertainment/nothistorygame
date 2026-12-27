#!/usr/bin/env python3
"""G33d GENLİK ölçüsü: konuşmada ağız ne kadar açılıp kapanıyor.

"Çene ağırlığı" burada TAM A'YA GÖRE (vizem ölçeği, A pozu = 1): oyundaki etkin çene ağırlığı
min(w_agiz_ac · konusma, cene_a) / cene_a. (G33c raporundaki "Fatih ≤ 0,26" CSV'nin konusma çarpanı uygulanmamış ham
w değeriydi: etkin değer 0,26 · 2,55 / 0,718 ≈ 0,92. Asıl sorun tepe değil, ORTANCA: ünlü karelerinin çoğu düşük.)

Kare sınıfı: o anda (akış konumu, ONDEN'siz) hizalama çizelgesinde etkin vizem.
Ölçüler: ünlü (a e ı i o ö u ü) çene ortancası (≥ 0,55); a/e/o %90 dilimi (≥ 0,85); ünsüz (ORTA/DIS/F) ortalaması
(ünlüden düşük); m/b/p ±50 ms içinde kapalı kare (≥ %90); ≥ 120 ms sessizliğin 150 ms sonrasında kapalı (≥ %90);
ses–ağız ilintisi (sesli karelerde çene ↔ zarf dB, −1..+1 kare gecikmenin en iyisi; ≥ 0,6); ünlü–ünsüz–ünlü
dizilerinde ünsüz karesinde çenenin iki ünlü tepesinin ortalamasına oranı (kapanmaya gidiyor mu; < 0,7).

  python3 tests/_agiz33d/genlik.py sim [--n 400] [--anahtar K ...]     # Python benzetimi (lip_sync.gd poz() kopyası)
  python3 tests/_agiz33d/genlik.py cekim OLCU.csv ANAHTAR MODEL [--video V.mp4 --bas N]  # oyun içi çekimin CSV'si
LIP_GD=<yol>: başka bir lip_sync.gd sürümü (önce ölçüsü). Benzetim, lip_sync.gd'deki sabitleri dosyadan okur (POZ, KARIS_*, ONDEN, CENE_OLU, UNSUZ_TAVAN ve G33d eklemeleri)."""
import csv, os, random, re, subprocess, sys
import numpy as np

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(KOK, "tools", "agiz"))
import hizala as HZ  # noqa: E402

DINLENME, KAPALI, F, YUV_O, YUV_U, GEN_E, GEN_I, ACIK, ORTA, DIS = range(10)
UNLU = (YUV_O, YUV_U, GEN_E, GEN_I, ACIK)
AEO = (ACIK, GEN_E, YUV_O)


def veri(model):
    s = open(os.path.join(KOK, "scripts/npc/g_deri_yuz_veri.gd"), encoding="utf-8").read()
    m = re.search(r'"%s": \{([^}]*)\}' % re.escape(model), s)
    d = {}
    for k in ("cene_a", "konusma"):
        mm = re.search(r'"%s": ([0-9.]+)' % k, m.group(1)) if m else None
        d[k] = float(mm.group(1)) if mm else (0.8 if k == "cene_a" else 1.0)
    return d


class Lip:
    """lip_sync.gd poz() Python kopyası (sabitler dosyadan)"""

    def __init__(self):
        s = open(os.environ.get("LIP_GD") or os.path.join(KOK, "scripts/npc/lip_sync.gd"), encoding="utf-8").read()
        self.s = s
        blk = s[s.index("const POZ := ["):]
        blk = blk[:blk.index("\n]") + 2]
        self.POZ = [[float(x) for x in m] for m in re.findall(r"\[([0-9.]+), ([0-9.]+), ([0-9.]+)\]", blk)]
        self.POZ = [p for p in self.POZ][:10]

        def c(ad, vars_=None):
            m = re.search(r"const %s := ([0-9.\-]+)" % ad, s)
            return float(m.group(1)) if m else vars_
        self.KARIS_ADIM = c("KARIS_ADIM")
        self.KARIS_W = [float(x) for x in re.search(r"const KARIS_W := \[([^\]]*)\]", s).group(1).split(",")]
        self.ONDEN = c("ONDEN")
        self.KAPALI_EN_AZ = c("KAPALI_EN_AZ")
        self.CENE_OLU = c("CENE_OLU")
        self.UNSUZ_TAVAN = c("UNSUZ_TAVAN")
        # G33d eklemeleri (yoksa eski davranış)
        self.VURGU_TABAN = c("VURGU_TABAN", 0.78)
        self.ZARF_TABAN = c("ZARF_TABAN", 0.2)
        self.ZARF_KAZANC = c("ZARF_KAZANC", 1.0)
        self.UNLU_TUT = c("UNLU_TUT", 0.0)
        self.ORTA_KARIS = c("ORTA_KARIS", 0.5)
        tz = c("TUT_ZARF", None)
        self.TUT_ZT = tz
        self.g33d = "G33D_GENLIK" in s

    def _bul(self, ts, t):
        return int(np.searchsorted(ts, t, side="right")) - 1

    def _an(self, c, t):
        ts, vs, gs = c["t"], c["v"], c["g"]
        i = self._bul(ts, t)
        if i < 0:
            return np.zeros(3)
        vz = vs[i]
        out = np.array(self.POZ[vz], float)
        if vz in UNLU:
            out[0] *= self.VURGU_TABAN + (1 - self.VURGU_TABAN) * gs[i] / 255.0
        elif vz in (ORTA, DIS):
            kom = np.zeros(3)
            say = 0
            for j in (i - 1, i + 1):
                if 0 <= j < len(vs) and vs[j] in UNLU:
                    kom += self.POZ[vs[j]]
                    say += 1
            if say:
                kom /= say
                out = out + (kom - out) * (self.ORTA_KARIS if vz == ORTA else 0.3)
                out[0] = min(out[0], self.UNSUZ_TAVAN)
        return out

    def zarf(self, c, t):
        z = c["z"]
        if not len(z):
            return -1.0
        x = t * 1000.0 / 20
        i = int(np.clip(int(x), 0, len(z) - 1))
        j = min(i + 1, len(z) - 1)
        return (z[i] + (z[j] - z[i]) * np.clip(x - i, 0, 1)) / 255.0

    def poz(self, c, t):
        tt = t + self.ONDEN
        if self.g33d:
            return self._poz_g33d(c, tt)
        out = np.zeros(3)
        for j in range(5):
            out += self._an(c, tt + (j - 2) * self.KARIS_ADIM) * self.KARIS_W[j]
        z = self.zarf(c, tt)
        if z >= 0:
            out[0] *= np.clip(self.ZARF_TABAN + self.ZARF_KAZANC * z, 0, 1)
        out[0] = np.clip((out[0] - self.CENE_OLU) / (1 - self.CENE_OLU), 0, 1)
        out[1] *= 0.5 + 0.5 * np.clip(out[0] / 0.4, 0, 1)
        out[2] *= 0.35 + 0.65 * np.clip(out[0] / 0.5, 0, 1)
        return self._mbp(c, tt, out)

    def _mbp(self, c, tt, out):
        ts, vs = c["t"], c["v"]
        i = self._bul(ts, tt)
        for k in (i, i - 1):
            if 0 <= k < len(vs) and vs[k] == KAPALI:
                bas = ts[k]
                son = ts[k + 1] if k + 1 < len(ts) else bas + self.KAPALI_EN_AZ
                if bas - 0.008 <= tt <= max(son, bas + self.KAPALI_EN_AZ):
                    out[0] = 0.0
                    out[2] *= 0.3
        return out

    def TUT_I(self, c, t, tt):
        return (self._bul(c["t"], tt), self._bul(c["t"], t)) if self.TUT_ONDEN else (self._bul(c["t"], t),)

    TUT_ONDEN = False

    def _poz_g33d(self, c, tt):
        t = tt - self.ONDEN
        out = np.zeros(3)
        for j in range(5):
            out += self._an(c, tt + (j - 2) * self.KARIS_ADIM) * self.KARIS_W[j]
        z = self.zarf(c, tt)
        zk = 1.0
        if z >= 0:
            zk = float(np.clip(self.ZARF_TABAN + self.ZARF_KAZANC * z, 0, 1))
            out[0] *= zk
        for iu in self.TUT_I(c, t, tt):
            if iu >= 0 and c["v"][iu] in UNLU:
                tut = self.POZ[c["v"][iu]][0] * self.UNLU_TUT * (zk if self.TUT_ZT is None else float(
                    np.clip(self.TUT_ZT + (1 - self.TUT_ZT) * z / 0.8, 0, 1)) if z >= 0 else 1.0) * (
                    self.VURGU_TABAN + (1 - self.VURGU_TABAN) * c["g"][iu] / 255.0)
                out[0] = max(out[0], tut)
        out[0] = np.clip((out[0] - self.CENE_OLU) / (1 - self.CENE_OLU), 0, 1)
        out[1] *= 0.5 + 0.5 * np.clip(out[0] / 0.4, 0, 1)
        out[2] *= 0.35 + 0.65 * np.clip(out[0] / 0.5, 0, 1)
        return self._mbp(c, tt, out)


def cizelge(an, dil="tr"):
    r = HZ.tek(an, dil)
    kar = r["kareler"]
    if dil == "tr" and os.environ.get("DOLGU33E", "1") == "1":
        # G33e: oyundaki çizelge tools/agiz/dolgu33e.py sonrası (yutulmuş ünlü dolgusu; yalnız tr)
        import dolgu33e as DG
        F, e = DG.M.ozellik(r["x"])
        kar, _ = DG.dolgu(kar, e, F[:, 13] / 3.0)
    return dict(t=np.array([k[0] for k in kar]), v=[k[1] for k in kar], g=[k[2] for k in kar],
                z=np.array(r["zarf"], float), harf=r["tani"].get("harf", []))


def zarf_db(c, t):
    z = c["z"]
    i = int(np.clip(int(t * 1000 / 20), 0, len(z) - 1))
    return z[i] / 255.0 * 40.0 - 40.0


def olcu(ornekler):
    """ornekler: [(c, [(t_akis, cene_rel)])] → sözlük"""
    unlu, aeo, unsuz = [], [], []
    mbp = mbp_ok = ses = ses_ok = 0
    il = []
    vcv = []
    for c, orn in ornekler:
        ts, vs = c["t"], c["v"]
        tt = np.array([o[0] for o in orn])
        cc = np.array([o[1] for o in orn])
        sinif = []
        for t in tt:
            i = int(np.searchsorted(ts, t, side="right")) - 1
            sinif.append(vs[i] if i >= 0 else DINLENME)
        sinif = np.array(sinif)
        for t, ce, s in zip(tt, cc, sinif):
            if s in UNLU:
                unlu.append(ce)
            if s in AEO:
                aeo.append(ce)
            if s in (ORTA, DIS, F):
                unsuz.append(ce)
        for i in range(len(ts)):
            if vs[i] == KAPALI:
                mbp += 1
                yak = np.abs(tt - ts[i]) <= 0.05 + 0.045
                if yak.any() and (cc[yak] <= 0.02).any():
                    mbp_ok += 1
            elif vs[i] == DINLENME and i + 1 < len(ts) and ts[i + 1] - ts[i] >= 0.15:
                ses += 1
                k = np.where((tt >= ts[i] + 0.15 - 0.017) & (tt < ts[i + 1]))[0]
                if len(k) == 0 or cc[k[0]] <= 0.02:
                    ses_ok += 1
        # ilinti
        zz = np.array([zarf_db(c, t) for t in tt])
        sesli = zz > -30
        if sesli.sum() > 8 and np.std(cc[sesli]) > 1e-6:
            il.append(max(float(np.corrcoef(cc[sesli], np.roll(zz, g)[sesli])[0, 1]) for g in (-1, 0, 1)))
        # ünlü - ünsüz - ünlü: ünsüz kesiminin en küçük çenesi / iki komşu ünlü kesiminin tepelerinin ortalaması
        for i in range(1, len(vs) - 1):
            if vs[i] in (ORTA, DIS, F, KAPALI) and vs[i - 1] in UNLU and vs[i + 1] in UNLU:
                e = ts[i + 2] if i + 2 < len(ts) else ts[i + 1] + 0.1
                a = cc[(tt >= ts[i - 1]) & (tt < ts[i])]
                b = cc[(tt >= ts[i + 1]) & (tt < e)]
                m = cc[(tt >= ts[i] - 0.02) & (tt < ts[i + 1] + 0.02)]
                if len(a) and len(b) and len(m):
                    tep = (a.max() + b.max()) / 2
                    if tep > 0.2:
                        vcv.append(m.min() / tep)
    p = lambda a, q: float(np.percentile(a, q)) if len(a) else float("nan")  # noqa: E731
    return dict(unlu_med=p(unlu, 50), unlu_p25=p(unlu, 25), aeo_p90=p(aeo, 90), aeo_med=p(aeo, 50),
                unsuz_ort=float(np.mean(unsuz)) if unsuz else float("nan"), mbp=(mbp_ok, mbp), ses=(ses_ok, ses),
                ilinti=float(np.median(il)) if il else float("nan"), vcv_med=p(vcv, 50), vcv_n=len(vcv),
                n_unlu=len(unlu))


def yaz(ad, d):
    print("GENLIK %s unlu_ortanca=%.3f unlu_p25=%.3f aeo_p90=%.3f aeo_ortanca=%.3f unsuz_ort=%.3f mbp=%d/%d (%.1f%%) "
          "sessizlik=%d/%d (%.1f%%) ilinti=%.3f vcv_ortanca=%.3f (n=%d) unlu_kare=%d" % (
              ad, d["unlu_med"], d["unlu_p25"], d["aeo_p90"], d["aeo_med"], d["unsuz_ort"], d["mbp"][0], d["mbp"][1],
              100.0 * d["mbp"][0] / max(d["mbp"][1], 1), d["ses"][0], d["ses"][1], 100.0 * d["ses"][0] / max(d["ses"][1], 1),
              d["ilinti"], d["vcv_med"], d["vcv_n"], d["n_unlu"]), flush=True)


def sim(anahtarlar, fps=30.0, tohum=33):
    L = Lip()
    rng = random.Random(tohum)
    orn = []
    for an in anahtarlar:
        try:
            c = cizelge(an)
        except Exception as e:   # noqa: BLE001
            print("  atla", an, e)
            continue
        son = c["t"][-1] if len(c["t"]) else 0
        t = rng.random() / fps
        o = []
        while t < son + 0.3:
            o.append((t, float(L.poz(c, t)[0])))
            t += 1 / fps
        orn.append((c, o))
    return orn


def cekim(csv_yol, an, model):
    v = veri(model)
    rows = list(csv.DictReader(open(csv_yol)))
    c = cizelge(an)
    o = []
    for r in rows:
        if r["kaynak"] not in ("ses", "saat") or float(r["konum"]) < 0:
            continue
        w = float(r["cene"])
        o.append((float(r["konum"]), min(w * v["konusma"], v["cene_a"]) / v["cene_a"]))
    return [(c, o)]


def ilinti_video(video, csv_yol, bas, model, fps=30.0):
    """tests/_agiz33/olc.py ilintisi (videonun sesi, kare RMS dB, sesli = tepe −30 dB üstü; gecikme −1..+1 kare) ama
    YALNIZ satırın kendi ses karelerinde (kaynak = ses): çekimde sonra çalan başka replik / ortam sesi karışmasın.
    Çene etkin (tam A'ya göre)."""
    import sys as _s
    _s.path.insert(0, os.path.join(KOK, "tests", "_agiz33"))
    import olc as OL
    v = veri(model)
    x = OL.ses(video)
    sr = 16000
    rows = [r for r in csv.DictReader(open(csv_yol)) if r.get("kaynak") == "ses"]
    n = int(len(x) / sr * fps)
    zarf = np.full(n, -100.0)
    for i in range(n):
        p_ = x[int(i * sr / fps):int((i + 1) * sr / fps)]
        if len(p_):
            zarf[i] = 10 * np.log10(np.mean(p_.astype(np.float64) ** 2) + 1e-12)
    kare = np.array([int(r["kare"]) for r in rows]) - int(bas)
    cene = np.array([min(float(r["cene"]) * v["konusma"], v["cene_a"]) / v["cene_a"] for r in rows])
    ok = (kare >= 1) & (kare < n - 1)
    kare, cene = kare[ok], cene[ok]
    tepe = np.percentile(zarf[kare], 98)
    il = {}
    for g in (-1, 0, 1):
        zz = zarf[kare + g]
        m = zz > tepe - 30
        if m.sum() > 5 and np.std(cene[m]) > 1e-6:
            il[g] = float(np.corrcoef(cene[m], zz[m])[0, 1])
    g = max(il, key=lambda k: il[k]) if il else 0
    return il.get(g, float("nan")), g


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "sim":
        n = int(a[a.index("--n") + 1]) if "--n" in a else 300
        if "--anahtar" in a:
            ks = a[a.index("--anahtar") + 1:]
        else:
            ks = HZ.anahtarlar("tr")
            ks = [k for k in ks if k.startswith("D") and HZ.okunan(k, "tr")]
            random.Random(7).shuffle(ks)
            ks = ks[:n]
        yaz("sim(%d satir)" % len(ks), olcu(sim(ks)))
    elif a[0] == "cekim":
        yaz("cekim %s %s" % (a[2], a[3]), olcu(cekim(a[1], a[2], a[3])))
        if "--video" in a:
            il, g = ilinti_video(a[a.index("--video") + 1], a[1], int(a[a.index("--bas") + 1]), a[3])
            print("GENLIK_VIDEO %s %s ilinti_ses=%.3f gecikme=%+d" % (a[2], a[3], il, g))
