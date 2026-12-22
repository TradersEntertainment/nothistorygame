#!/usr/bin/env python3
"""G33g: YUZTASMA (vizem; tools/agiz/tasma_hizli.py / tasma_vz.py ile aynı tanım, pozlar ve açılar) ÖNCE ve SONRA.
  önce  = --once=<klasör> GLB'leri + G33f POZ (agiz_o DudakUst +0,045) + G33f statik_poz.json (--once_poz=<dosya>)
  sonra = kadro GLB'leri + bugünkü sayfa.POZ + tools/agiz/statik_poz.json
  python3 tests/_agiz33g/tasma_once_sonra.py --once=<klasör> --once_poz=<statik_poz.json> [--is=N] [ad ...]
Satır: TASMAOS model=<ad> once=<px> sonra=<px>; son: TASMAOS_TOPLAM once=<N> sonra=<N> PASS|FAIL (sonra ≤ 57 ve ≤ once)"""
import os, sys, json, copy
from multiprocessing import Pool
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools")
sys.path.insert(0, os.path.join(K, "agiz"))
sys.path.insert(0, os.path.join(K, "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import tasma_denetim as TD
import tasma_vz as TV
import sayfa

ONCE = ONCE_POZ = None
POZ_YENI = copy.deepcopy(sayfa.POZ)
TD_YENI = copy.deepcopy(TD.POZLAR)


def td_poz(st):
    p = copy.deepcopy(TD_YENI)
    for v, k in (("ACIK", "A"), ("O", "O"), ("U", "U"), ("E", "E"), ("I", "I"), ("DIS", "DIS"), ("F", "F"), ("ORTA", "ORTA")):
        x = st[k]; d = {"agiz_ac": x[0]}
        if x[1] > 0:
            d["agiz_o"] = x[1]
        if x[2] > 0:
            d["agiz_e"] = x[2]
        if v == "F":
            d["agiz_f"] = 1.0
        p["vz_" + v] = d
    p["agiz_o"] = dict(p["vz_O"]); p["agiz_e"] = dict(p["vz_E"])
    return p


def tasma(ad, yol):
    olc = json.load(open(TD.OLCU))[ad]
    s = TD.denetle(ad, olc, yol=yol, secim=[(pz, a) for pz in TV.VZ for a in (0, 45, -45, 90, -90)])
    return (s[0] + s[1]) if s else 0


def bir(ad):
    eski = copy.deepcopy(POZ_YENI); eski["agiz_o"]["DudakUst"]["t"] = [0.17, 0.045, 0.0]
    eski["agiz_o"]["Agiz"]["t"] = [0.16, 0.0, -0.36]     # G33f köşe içe (G33g tur 3: 0,26)
    sayfa.POZ.clear(); sayfa.POZ.update(eski)
    TD.POZLAR.clear(); TD.POZLAR.update(td_poz(json.load(open(ONCE_POZ))))
    o = tasma(ad, os.path.join(ONCE, ad + ".glb"))
    sayfa.POZ.clear(); sayfa.POZ.update(copy.deepcopy(POZ_YENI))
    TD.POZLAR.clear(); TD.POZLAR.update(copy.deepcopy(TD_YENI))
    s = tasma(ad, None)
    return ad, o, s


if __name__ == "__main__":
    isci = next((int(a[5:]) for a in sys.argv[1:] if a.startswith("--is=")), 2)
    ONCE = next((a[7:] for a in sys.argv[1:] if a.startswith("--once=")), None)
    ONCE_POZ = next((a[11:] for a in sys.argv[1:] if a.startswith("--once_poz=")), None)
    if not ONCE or not ONCE_POZ:
        sys.exit("--once=<klasör> --once_poz=<statik_poz.json> gerekli")
    adlar = [a for a in sys.argv[1:] if not a.startswith("--")]
    olc = json.load(open(TD.OLCU))
    adlar = adlar or sorted(a for a, r in olc.items() if r.get("yuz"))
    to = ts = 0
    with Pool(isci) as pl:
        for ad, o, s in pl.imap(bir, adlar):
            to += o; ts += s
            print("TASMAOS model=%s once=%d sonra=%d%s" % (ad, o, s, "  ARTTI" if s > o else ""), flush=True)
    print("TASMAOS_TOPLAM model=%d once=%d sonra=%d %s" % (len(adlar), to, ts, "PASS" if ts <= 57 and ts <= to else "FAIL"))
