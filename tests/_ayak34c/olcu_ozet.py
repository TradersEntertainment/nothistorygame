#!/usr/bin/env python3
"""G34c: OLCU34C satırlarının özeti (tests/_ayak34c/olcu.gd). Kullanım: olcu_ozet.py <günlük> [<günlük> ...]
Her günlük için bir satır: basılı ayakta burun taşması (en büyük, cm; ≤ 2 hedef), topuk taşması (en büyük, cm), tabanın
basamak üstünde kalan oranı (en küçük; ≥ 0,85 hedef) ve altındaki kare sayısı, basılı ayağın zemine girmesi (> 1 cm kare),
salınımda ayağın zemine girmesi (> 1 cm kare; 0 hedef), çapraz kare (bilekler ters yanda; 0 hedef), dar kare (< 10 cm),
diz–ayak yön farkı (en büyük ve > 25° kare), en düşük leğen, en düşük kalça yüksekliği, en büyük diz bükümü."""
import re, sys, os


def oz(f, bas_t=0.0):
    tb = []; ust = []; tt = []; bici = 0; sal = 0; sal_en = 0.0
    cap = 0; dar = 0; yan_en = 9.0; diz = []; pel = []; kal = []; buk = []; n = 0
    for ln in open(f, errors="replace"):
        if ln.startswith("OLCU34C_BAS"):
            d = dict(x.split("=") for x in ln.split()[1:])
            if float(d["t"]) < bas_t:
                continue
            tb.append(float(d["burun_tasma"])); tt.append(float(d["topuk_tasma"])); ust.append(float(d["ustte"]))
            if float(d["ici"]) > 0.01:
                bici += 1
        elif ln.startswith("OLCU34C_SAL"):
            d = dict(x.split("=") for x in ln.split()[1:])
            if float(d["t"]) < bas_t:
                continue
            if float(d["ici"]) > 0.01:
                sal += 1
                sal_en = max(sal_en, float(d["ici"]))
        elif ln.startswith("OLCU34C_CAP"):
            d = dict(x.split("=") for x in ln.split()[1:])
            if float(d["t"]) < bas_t:
                continue
            n += 1
            y = float(d["yan"])
            yan_en = min(yan_en, y)
            if y < 0:
                cap += 1
            if y < 0.10:
                dar += 1
            for k in ("diz_l", "diz_r"):
                if float(d[k]) >= 0:
                    diz.append(float(d[k]))
            pel.append(float(d["pel"])); kal.append(float(d["kalca"]))
            buk.append(max(float(d["buk_l"]), float(d["buk_r"])))
    m = lambda a, fn, v=float("nan"): fn(a) if a else v
    return {
        "kare": n,
        "burun_tasma_cm": round(m(tb, max) * 100, 1),
        "topuk_tasma_cm": round(m(tt, max) * 100, 1),
        "ustte_en_az": round(m(ust, min), 2),
        "ustte_85_alti": sum(1 for u in ust if u < 0.85),
        "basili_ici": bici,
        "salinim_ici": sal,
        "salinim_ici_en_cm": round(sal_en * 100, 1),
        "capraz": cap,
        "dar10": dar,
        "yan_en_az_cm": round(yan_en * 100, 1),
        "diz_en": round(m(diz, max), 0),
        "diz_25_ustu": sum(1 for x in diz if x > 25),
        "pel_en_az": round(m(pel, min), 3),
        "kalca_en_az": round(m(kal, min), 3),
        "buk_en": round(m(buk, max), 0),
    }


if __name__ == "__main__":
    for f in sys.argv[1:]:
        r = oz(f)
        print(os.path.basename(f), " ".join("%s=%s" % kv for kv in r.items()))
