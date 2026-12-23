#!/usr/bin/env python3
"""G35 şerit: kayıpsız PNG kare dizininden (tests/_agiz35/cek.sh) ardışık 12 kare (15 kare/sn), PNG olarak.
OYUNCU çekimi tests/_agizO/serit.py ile (baş kırpımı, en yakın komşu tam kat), YAKIN çekim tests/_agiz33/serit.py ile
(ağız ortalı sabit kırpım). Önce ve sonra AYNI kırpım (--yuz: kırpımın hesaplandığı ölçü; verilmezse kendi ölçüsü).

  python3 tests/_agiz35/serit.py --dizin <.../hikmet_oyun_1080> --anahtar K --t0 SN --kod A123 --cikti s.png [--kirp x,y,w,h]"""
import argparse, glob, importlib.util, os, sys
from PIL import Image

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(KOK, "tools", "agiz"))


def yukle(ad, yol):
    sp = importlib.util.spec_from_file_location(ad, os.path.join(KOK, yol))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


O = yukle("seritO", "tests/_agizO/serit.py")
S = O.S


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dizin"); ap.add_argument("--anahtar"); ap.add_argument("--t0", type=float)
    ap.add_argument("--kod"); ap.add_argument("--cikti"); ap.add_argument("--kirp", default="")
    ap.add_argument("--en", type=int, default=240)
    a = ap.parse_args()
    kip = "yakin" if "_yakin_" in os.path.basename(a.dizin) else "oyun"
    kareler = {int(os.path.basename(p).split("_")[-1][:-4]): p for p in glob.glob(os.path.join(a.dizin, "kare_%s_*.png" % kip))}
    olcu = os.path.join(a.dizin, "olcu35_%s.csv" % kip)

    def al(_video, idx):
        return [Image.open(kareler[i]).convert("RGB") for i in idx]
    S.kareler = al
    ek = ["--anahtar", a.anahtar, "--t0", str(a.t0), "--cikti", a.cikti]
    if kip == "oyun":
        sys.argv = ["serit", "--video", a.dizin, "--olcu", olcu, "--bas", "0", "--kod", a.kod,
                    "--olcu_json", a.cikti + ".json"] + ek
        if a.kirp:
            sys.argv += ["--kirp", a.kirp]
        # json içine kırpım yazılır (sonra şeridi aynı kırpımı alır)
        kay = Image.Image.save
        Image.Image.save = lambda im, f, *b, **k: kay(im, f)
        O.main()
    else:
        import csv
        rows = [r for r in csv.DictReader(open(olcu)) if int(r["kare"]) in kareler]
        if a.kirp:
            kr = a.kirp
        else:
            im = Image.open(next(iter(kareler.values())))
            s = im.width / 1280.0
            ax = O.med([float(r["ax"]) for r in rows]) * s
            ay = O.med([float(r["ay"]) for r in rows]) * s
            k = int(round(300 * s))
            kr = "%d,%d,%d,%d" % (max(0, min(ax - k / 2, im.width - k)), max(0, min(ay - k * 0.56, im.height - k)), k, k)
        sys.argv = ["serit", "--video", a.dizin, "--olcu", olcu, "--bas", "0", "--kirp", kr, "--baslik", "Şerit " + a.kod,
                    "--en", str(a.en)] + ek
        kay = Image.Image.save
        Image.Image.save = lambda im, f, *b, **k: kay(im, f)
        S.main()
        open(a.cikti + ".json", "w").write('{"kirp": [%s]}' % kr)


if __name__ == "__main__":
    main()
