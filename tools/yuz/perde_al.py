#!/usr/bin/env python3
"""G31c (madde 8): ağız içi cebi (perde) köşe konumlarını başka bir yüzlü GLB'den (G31b'nin sonucu) alır — yalnız perde
köşeleri (COLOR_0 alfası 253/254), sayı ve sıra aynıysa ve kaynak köşeleri (kopya ağırlık) aynıysa. Neden: araç içi taşma
düzeltme döngüsü yola duyarlı; G31b'nin aracı aynı kaynakla bugün koşunca da farklı (daha kötü) sonuç veriyor, G31b'nin
bulduğu yerleşim bazı modellerde daha az sızıyor. Yalnız YUZTASMA'yı iyileştirdiğinde tutulur (karşılaştırma bu betikte).
Kullanım: perde_al.py <eski_kadro_klasörü> [--parca=<dosya>] ad...   → PERDEAL satırları; olcu.json tasma_arac/perde_kaynak güncellenir."""
import os, sys, json, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, KADRO
from glb import yaz
import tasma_denetim as TD

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")


def perde_yaz(ad, eski_yol, cikti):
    a = yukle(ad, eski_yol); b = yukle(ad)
    la = np.round(a["C"][:, 3] * 255); lb = np.round(b["C"][:, 3] * 255)
    ia = np.nonzero((la == 253) | (la == 254))[0]; ib = np.nonzero((lb == 253) | (lb == 254))[0]
    if len(ia) != len(ib) or (la[ia] != lb[ib]).any():
        return False, "perde sayısı farklı"
    if (a["J"][ia] != b["J"][ib]).any() or np.abs(a["W"][ia] - b["W"][ib]).max() > 1e-4:
        return False, "perde ağırlığı farklı"
    j, bb = b["j"], b["b"]
    acc = j["accessors"][b["pr"]["attributes"]["POSITION"]]
    bv = j["bufferViews"][acc["bufferView"]]
    assert acc["componentType"] == 5126 and ("byteStride" not in bv or bv["byteStride"] == 12)
    o = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    P = b["P"].copy(); P[ib] = a["P"][ia]
    veri = P.astype(np.float32).tobytes()
    bb[o:o + len(veri)] = veri
    yaz(cikti, j, bb)
    return True, ""


if __name__ == "__main__":
    eski = sys.argv[1]
    parca = None
    argv = [a for a in sys.argv[2:] if not a.startswith("--parca=")]
    for a in sys.argv[2:]:
        if a.startswith("--parca="):
            parca = a[8:]        # paralel koşu: sonuç yalnız bu dosyaya (birlestir.py)
    olc = json.load(open(OLCU))
    for ad in argv:
        r = olc[ad]
        once = TD.denetle(ad, r, ayrinti=True)
        gec = os.path.join(KADRO, "." + ad + ".perde.glb")
        ok, neden = perde_yaz(ad, os.path.join(eski, ad + ".glb"), gec)
        if not ok:
            print("PERDEAL %s atlandi (%s) tasma=%s" % (ad, neden, list(once))); continue
        sonra = TD.denetle(ad, r, yol=gec, ayrinti=True)
        if sum(sonra) < sum(once):
            shutil.move(gec, os.path.join(KADRO, ad + ".glb"))
            r["tasma_arac"] = list(sonra); r["perde_kaynak"] = "G31b"
            print("PERDEAL %s alindi tasma %s -> %s" % (ad, list(once), list(sonra)))
        else:
            os.remove(gec)
            print("PERDEAL %s tutulmadi tasma %s (G31b perdesiyle %s)" % (ad, list(once), list(sonra)))
    if parca:
        json.dump({a: olc[a] for a in argv}, open(parca, "w"), ensure_ascii=False, indent=1, sort_keys=True)
    else:
        json.dump(olc, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
