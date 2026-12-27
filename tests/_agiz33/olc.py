#!/usr/bin/env python3
"""G33 ölçütleri: oyun içi çekimin kare ölçüsü (tests/_agiz33/cek.gd → olcu_<kip>.csv) + videonun sesi.

  python3 tests/_agiz33/olc.py VIDEO.mp4 OLCU.csv BAS_KARE ANAHTAR [--dil tr]

- Ses–ağız ilintisi: sesli karelerde (kare penceresindeki ses zarfı > tepe −30 dB) çene ağırlığı ile ses zarfı (dB)
  arasındaki Pearson ilintisi; gecikme −1, 0, +1 kare içinde en iyisi.
- Sessizlik: sesteki ≥ 150 ms sessizliklerin başından 150 ms sonra ağız kapalı mı (çene ≤ 0,02).
- m/b/p: çizelgenin KAPALI vizemlerinin ±50 ms'inde çenesi ≤ 0,02 olan kare var mı.
BAS_KARE: CSV'deki kare numarası → videodaki kare (video BAS satırından kesildiyse 0)."""
import csv, os, subprocess, sys
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "agiz"))


def ses(video, sr=16000):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", video, "-vn", "-ac", "1", "-ar", str(sr), "-f", "f32le", "-"],
                       capture_output=True, check=True).stdout
    return np.frombuffer(b, np.float32)


def olc(video, olcu, bas, anahtar, dil="tr", fps=30.0):
    x = ses(video)
    sr = 16000
    rows = list(csv.DictReader(open(olcu)))
    kare = np.array([int(r["kare"]) for r in rows]) - bas
    cene = np.array([float(r["cene"]) for r in rows])
    konum = np.array([float(r["konum"]) for r in rows])
    n = int(len(x) / sr * fps)
    zarf = np.full(n, -100.0)
    for i in range(n):
        p = x[int(i * sr / fps):int((i + 1) * sr / fps)]
        if len(p):
            zarf[i] = 10 * np.log10(np.mean(p.astype(np.float64) ** 2) + 1e-12)
    ok = (kare >= 0) & (kare < n)
    kare, cene, konum = kare[ok], cene[ok], konum[ok]
    z = zarf[kare]
    tepe = np.percentile(z, 98)
    sesli = z > tepe - 30
    il = {}
    for g in (-1, 0, 1):
        k2 = np.clip(kare + g, 0, n - 1)
        zz = zarf[k2]
        m = sesli
        if m.sum() > 5 and np.std(cene[m]) > 1e-6:
            il[g] = float(np.corrcoef(cene[m], zz[m])[0, 1])
    en_g = max(il, key=lambda g: il[g]) if il else 0
    # sessizlik: ≥ 150 ms (≥ 5 kare) arka arkaya sessiz
    ses_yok = z < tepe - 40
    sess, kapandi = 0, 0
    i = 0
    while i < len(z):
        if ses_yok[i]:
            j = i
            while j < len(z) and ses_yok[j]:
                j += 1
            if (j - i) / fps >= 0.15 and i > 0:
                sess += 1
                hedef = i + int(round(0.15 * fps))
                if hedef < j and cene[hedef] <= 0.02:
                    kapandi += 1
            i = j
        else:
            i += 1
    # m/b/p
    mbp, mbp_ok = 0, 0
    try:
        import hizala as HZ
        r = HZ.tek(anahtar, dil)
        for t, vz, _ in r["kareler"]:
            if vz != HZ.KAPALI:
                continue
            mbp += 1
            yak = np.abs(konum - t) <= 0.05
            if yak.any() and (cene[yak] <= 0.02).any():
                mbp_ok += 1
    except Exception as e:   # noqa: BLE001
        print("  mbp ölçülemedi:", e)
    print("AGIZOLC anahtar=%s ilinti=%.3f gecikme=%+d kare sesli_kare=%d sessizlik_kapandi=%d/%d mbp_kapali=%d/%d"
          % (anahtar, il.get(en_g, float("nan")), en_g, int(sesli.sum()), kapandi, sess, mbp_ok, mbp))
    return il.get(en_g, float("nan")), kapandi, sess, mbp_ok, mbp


if __name__ == "__main__":
    a = sys.argv[1:]
    dil = "tr"
    if "--dil" in a:
        i = a.index("--dil"); dil = a[i + 1]; del a[i:i + 2]
    olc(a[0], a[1], int(a[2]), a[3], dil)
