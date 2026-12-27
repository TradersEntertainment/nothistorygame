#!/usr/bin/env python3
"""G33: hizalama doğruluğu için el işaretleme spektrogramları (araç çıktısı ÇİZİLMEZ: işaretleme bağımsız olsun).

  python3 tools/agiz/el_spektro.py sec [--tohum 33]            # 30 TR + 10 EN rastgele satır (1,2–4,5 sn) → liste
  python3 tools/agiz/el_spektro.py ciz --cikti DIZIN            # listedeki satırların büyütülmüş spektrogramları

Resim: 0,8 sn'lik şeritler alt alta, ≈1600 px/sn; ince ızgara 10 ms, etiket 50 ms. Altında tüm bant ve ünlü bandı
şiddeti. Başlıkta okunan metin ve ünlü dizisi (sırası işaretlemede kullanılır)."""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import hizala as HZ

LISTE = os.path.join(HZ.KOK, "docs/_kanit_agiz33/test/hizalama_liste.txt")


def sure(yol):
    import subprocess
    o = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", yol],
                       capture_output=True, text=True).stdout.strip()
    return float(o or 0)


def sec(tohum):
    rnd = random.Random(tohum)
    out = []
    for dil, adet in (("tr", 30), ("en", 10)):
        an = HZ.anahtarlar(dil)
        rnd.shuffle(an)
        n = 0
        for a in an:
            if HZ.okunan(a, dil) is None:
                continue
            s = sure(HZ.ses_yolu(a, dil))
            if 1.2 <= s <= 4.5:
                out.append((dil, a))
                n += 1
                if n >= adet:
                    break
    os.makedirs(os.path.dirname(LISTE), exist_ok=True)
    with open(LISTE, "w", encoding="utf-8") as f:
        f.write("# G33 hizalama doğruluğu: rastgele (tohum %d) 30 TR + 10 EN satır, 1,2–4,5 sn\n" % tohum)
        for d, a in out:
            f.write("%s %s\n" % (d, a))
    print("\n".join("%s %s" % x for x in out))


def ciz(cikti):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    os.makedirs(cikti, exist_ok=True)
    for sat in open(LISTE, encoding="utf-8"):
        if sat.startswith("#") or not sat.strip():
            continue
        dil, an = sat.split()
        m, s = HZ.sesler_of(an, dil)
        x = HZ.ses_oku(HZ.ses_yolu(an, dil))
        T = len(x) / HZ.SR
        SER = 0.8
        ns = int(np.ceil(T / SER))
        tum, unl, sur, dus = HZ.ozellik(x)
        tt = np.arange(len(tum)) * HZ.ADIM + HZ.WIN / 2 / HZ.SR
        fig, ax = plt.subplots(ns * 2, 1, figsize=(17.5, 3.4 * ns), gridspec_kw=dict(height_ratios=[2.4, 1] * ns))
        for i in range(ns):
            a0, a1 = i * SER, (i + 1) * SER
            ax[2 * i].specgram(x, NFFT=256, Fs=HZ.SR, noverlap=240, cmap="magma", vmin=-120)
            ax[2 * i].set_ylim(0, 5000)
            ax[2 * i + 1].plot(tt, tum, color="k", lw=0.8)
            ax[2 * i + 1].plot(tt, unl, color="tab:blue", lw=0.8)
            ax[2 * i + 1].plot(tt, sur, color="tab:orange", lw=0.6)
            for a in (ax[2 * i], ax[2 * i + 1]):
                a.set_xlim(a0, a1)
                a.set_xticks(np.arange(a0, a1 + 1e-6, 0.05))
                a.set_xticklabels(["%.2f" % v for v in np.arange(a0, a1 + 1e-6, 0.05)], fontsize=8)
                a.set_xticks(np.arange(a0, a1 + 1e-6, 0.01), minor=True)
                a.grid(True, which="minor", axis="x", color="w" if a is ax[2 * i] else "0.85", lw=0.4, alpha=0.6)
                a.grid(True, which="major", axis="x", color="c", lw=0.7)
        unlu = "".join(t[0] for t in s if t[2])
        ax[0].set_title("%s [%s] %.2fs | %s | ünlüler (%d): %s" % (an, dil, T, m, len(unlu), unlu), fontsize=10, loc="left")
        fig.tight_layout()
        fig.savefig(os.path.join(cikti, "%s_%s.png" % (dil, an)), dpi=72)
        plt.close(fig)
        print(dil, an, len(unlu), unlu)


if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("is_", choices=["sec", "ciz"])
    ap.add_argument("--tohum", type=int, default=33)
    ap.add_argument("--cikti", default="/tmp/agiz_el")
    a = ap.parse_args()
    sec(a.tohum) if a.is_ == "sec" else ciz(a.cikti)
