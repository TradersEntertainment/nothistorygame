#!/usr/bin/env python3
"""G33d şerit üretimi: tests/_agiz33/serit.py ile (ardışık 12 kare, 15 kare/sn, altında o anki harf) önce ve sonra
şeritleri AYNI kırpım ve AYNI satır içi başlangıçla (t0) ayrı dosyalara; kör inceleme için başlık nötr.
  python3 tests/_agiz33d/serit.py --ad AD --anahtar K --once V.mp4,OLCU.csv,BAS[,x,y,w,h] --sonra V.mp4,OLCU.csv,BAS[,x,y,w,h]
        --kirp x,y,w,h --t0 SN --cikti DIZIN [--kod-once X --kod-sonra Y]   (çıktı: DIZIN/serit_<kod>.jpg)
Varsayılan kırpım 400,240,360,270 (1280×720 yakın çekimde ağız ≈ (580, 330)): G33c şeritlerinden küçük değil."""
import argparse, os, subprocess, sys

K = os.path.dirname(os.path.abspath(__file__))


def kirp_of(olcu, bas, kirp):
    """CSV'de ağzın ekran yeri (ax, ay; G33d çekim aracı) varsa aynı boyda kırpım ağız ortalı (ağız kırpımın yatay
    ortasında, dikeyde üstten 0,45'inde: G33c şeritlerindeki yer); yoksa verilen kırpım"""
    import csv
    x, y, w, h = [int(t) for t in kirp.split(",")]
    try:
        rows = [r for r in csv.DictReader(open(olcu)) if int(r["kare"]) >= int(bas) and r.get("ax") and float(r["ax"]) > 0]
    except (OSError, ValueError, KeyError):
        rows = []
    if len(rows) > 5:
        ax = sorted(float(r["ax"]) for r in rows)[len(rows) // 2]
        ay = sorted(float(r["ay"]) for r in rows)[len(rows) // 2]
        x = int(round(ax - w / 2)); y = int(round(ay - 0.45 * h))
    return "%d,%d,%d,%d" % (x, y, w, h)


def bir(v, kod, a):
    p = v.split(",")
    video, olcu, bas = p[:3]
    kirp = ",".join(p[3:7]) if len(p) >= 7 else kirp_of(olcu, bas, a.kirp)
    out = os.path.join(a.cikti, "serit_%s.jpg" % kod)
    subprocess.run([sys.executable, os.path.join(K, "..", "_agiz33", "serit.py"), "--video", video, "--olcu", olcu,
                    "--bas", bas, "--anahtar", a.anahtar, "--t0", str(a.t0), "--kirp", kirp, "--cikti", out,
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
