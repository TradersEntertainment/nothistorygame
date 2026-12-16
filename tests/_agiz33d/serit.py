#!/usr/bin/env python3
"""G33d şerit üretimi: tests/_agiz33/serit.py ile (ardışık 12 kare, 15 kare/sn, altında o anki harf) önce ve sonra
şeritleri AYNI kırpım ve AYNI satır içi başlangıçla (t0) ayrı dosyalara; kör inceleme için başlık nötr.
  python3 tests/_agiz33d/serit.py --ad AD --anahtar K --once V.mp4,OLCU.csv,BAS --sonra V.mp4,OLCU.csv,BAS
        --kirp x,y,w,h --t0 SN --cikti DIZIN [--kod-once X --kod-sonra Y]   (çıktı: DIZIN/serit_<kod>.jpg)
Varsayılan kırpım 400,240,360,270 (1280×720 yakın çekimde ağız ≈ (580, 330)): G33c şeritlerinden küçük değil."""
import argparse, os, subprocess, sys

K = os.path.dirname(os.path.abspath(__file__))


def bir(v, kod, a):
    video, olcu, bas = v.split(",")
    out = os.path.join(a.cikti, "serit_%s.jpg" % kod)
    subprocess.run([sys.executable, os.path.join(K, "..", "_agiz33", "serit.py"), "--video", video, "--olcu", olcu,
                    "--bas", bas, "--anahtar", a.anahtar, "--t0", str(a.t0), "--kirp", a.kirp, "--cikti", out,
                    "--baslik", "Şerit %s" % kod], check=True)
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--ad"); ap.add_argument("--anahtar"); ap.add_argument("--once", default="")
    ap.add_argument("--sonra", default=""); ap.add_argument("--kirp", default="400,240,360,270")
    ap.add_argument("--t0", type=float, default=0.3); ap.add_argument("--cikti")
    ap.add_argument("--kod-once", default=None); ap.add_argument("--kod-sonra", default=None)
    a = ap.parse_args()
    os.makedirs(a.cikti, exist_ok=True)
    if a.once:
        print(bir(a.once, a.kod_once or (a.ad + "_once"), a))
    if a.sonra:
        print(bir(a.sonra, a.kod_sonra or (a.ad + "_sonra"), a))
