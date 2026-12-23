#!/usr/bin/env python3
"""G33g dudak boyası (boya_sil.py biyik3 kipi; Fatih'te G33f'de kör incelemede "çıkartma" görünüşünü gideren boya) başka
modellere: sakallı/bıyıklı ya da dudağı tenle aynı modellerde (İmparator, Hikmet) dudak sakaldan/tenden ayrı okunsun.
Nihat2'nin G33d "biyik" boyası doygun kırmızı ("yapıştırılmış kırmızı halka"): boyanmamış G33c dokusundan (BOYA_KAYNAK_GLB)
biyik3 ile, doygunluk B3_DOYGUN yerine --doygun ile.
  python3 tools/agiz/boya33g.py --cikti=<klasör> [--doygun=0.85] [--kaynak_glb=<{ad} kalıbı>] ad ...
GLB yalnız --cikti'ya yazılır (kadro bağına yazılmaz)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
cik = next(a[8:] for a in sys.argv[1:] if a.startswith("--cikti="))
doy = next((float(a[9:]) for a in sys.argv[1:] if a.startswith("--doygun=")), None)
kg = next((a[13:] for a in sys.argv[1:] if a.startswith("--kaynak_glb=")), None)
if kg:
    os.environ["BOYA_KAYNAK_GLB"] = kg
import boya_sil as BS  # noqa: E402
if doy is not None:
    BS.B3_DOYGUN = doy
for ad in [a for a in sys.argv[1:] if not a.startswith("--")]:
    print(BS.isle(ad, "biyik3", None, False, True, os.path.join(cik, ad + ".glb")), "doygun=%.2f" % BS.B3_DOYGUN, flush=True)
