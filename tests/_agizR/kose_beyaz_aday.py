#!/usr/bin/env python3
"""agizR (C) köşe beyazı adayları: tools/agiz/kose_beyaz33g.py'nin "sonra" ölçüsünü (bugünkü POZ + diş gölgesi) bir modelin
kose_on / kose_ic adaylarıyla (olcu.json'a YAZMADAN, bellekte) yeniden hesaplar. "-" adayı = kose_on/kose_ic yok (POZ 0,16 / −0,26).
kose_ou.py YUZTASMA'yı artırmayan en büyük öne ötelemeyi seçer; köşe beyazını artıran modellerde bu araçla köşe beyazını da
artırmayan aday aranır.
  python3 -I tests/_agizR/kose_beyaz_aday.py <ad> <on>/<ic> ... [-]     → KBADAY model=<ad> on=<on> ic=<ic> sonra=<px> en_kotu=..."""
import copy, importlib.util, json, os, sys

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
_sp = importlib.util.spec_from_file_location("kb33g", os.path.join(KOK, "tools", "agiz", "kose_beyaz33g.py"))
kb = importlib.util.module_from_spec(_sp)
_sp.loader.exec_module(kb)


def sonra(ad, on, ic):
    o = dict(json.load(open(kb.OLCU))[ad])
    o.pop("kose_on", None)
    o.pop("kose_ic", None)
    if on is not None:
        o["kose_on"], o["kose_ic"] = on, ic
    m = kb.yukle(ad, None)
    kb.sayfa.POZ.clear()
    kb.sayfa.POZ.update(copy.deepcopy(kb.POZ_YENI))
    return kb.olc(ad, o, m, kb.doku(m), kb.sinif_yap(m), True, {}, "sonra")


if __name__ == "__main__":
    ad = sys.argv[1]
    for a in sys.argv[2:]:
        on, ic = (None, None) if a == "-" else (float(a.split("/")[0]), float(a.split("/")[1]))
        px, en = sonra(ad, on, ic)
        print("KBADAY model=%s on=%s ic=%s sonra=%d en_kotu=%s" % (ad, on, ic, px, en), flush=True)
