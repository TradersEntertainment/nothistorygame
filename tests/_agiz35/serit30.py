#!/usr/bin/env python3
"""G35 ek 1 şerit: 30 kare/sn, ardışık 24 kare, İKİ satır (12 + 12), kayıpsız PNG. Süre 15 kare/sn'lik 12 karelik şeritle aynı
(0,8 sn), kırpım ve ilk kare kuralı da aynı (tests/_agiz35/serit.py'nin yazdığı <şerit>.png.json; konumu t0'ı geçen ilk kare).

  python3 tests/_agiz35/serit30.py --dizin <.../hikmet_oyun_1080> --anahtar K --t0 SN --kod A123 --kirp x,y,w,h --cikti s.png [--yari 1|2]
Çıktı: s.png (iki satır), s_1.png, s_2.png (satırlar tek tek, tam çözünürlük)."""
import argparse, csv, glob, importlib.util, math, os, sys
from PIL import Image, ImageDraw

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(KOK, "tools", "agiz"))
sp = importlib.util.spec_from_file_location("serit33", os.path.join(KOK, "tests/_agiz33/serit.py"))
S = importlib.util.module_from_spec(sp); sp.loader.exec_module(S)


def harfler(anahtar):
    """tests/_agiz33/serit.py main() ile aynı harf aralıkları (yutulmuş ünlü dolgusuyla)"""
    import dolgu33e as DG
    r = S.HZ.tek(anahtar, "tr"); harf = r["tani"]["harf"]
    F_, e_ = DG.M.ozellik(r["x"])
    _, ek = DG.dolgu(r["kareler"], e_, F_[:, 13] / 3.0)
    hf = {S.HZ.ACIK: "a", S.HZ.GEN_E: "e", S.HZ.GEN_I: "i", S.HZ.YUV_O: "o", S.HZ.YUV_U: "u"}
    for ta, tb, vz in ek:
        harf = [(a, b, h) for a, b, h in harf if b <= ta or a >= tb] + [(a, min(b, ta), h) for a, b, h in harf if a < ta < b] + \
            [(ta, tb, hf.get(vz, "a"))] + [(max(a, tb), b, h) for a, b, h in harf if a < tb < b and a >= ta]
        harf.sort(key=lambda q: q[0])
    return r["metin"], harf


def main():
    ap = argparse.ArgumentParser()
    for k in ("dizin", "anahtar", "kod", "kirp", "cikti"):
        ap.add_argument("--" + k)
    ap.add_argument("--t0", type=float); ap.add_argument("--en", type=int, default=240)
    a = ap.parse_args()
    kip = "yakin" if "_yakin_" in os.path.basename(a.dizin.rstrip("/")) else "oyun"
    kareler = {int(os.path.basename(p).split("_")[-1][:-4]): p for p in glob.glob(os.path.join(a.dizin, "kare_%s_*.png" % kip))}
    rows = [r for r in csv.DictReader(open(os.path.join(a.dizin, "olcu35_%s.csv" % kip))) if int(r["kare"]) in kareler]
    i0 = next(i for i, r in enumerate(rows) if float(r["konum"]) >= a.t0)
    rows = rows[i0:i0 + 24]
    metin, harf = harfler(a.anahtar)
    x, y, w, h = [int(v) for v in a.kirp.split(",")]
    ims = [Image.open(kareler[int(r["kare"])]).convert("RGB") for r in rows]
    if kip == "oyun":
        k = max(1, math.ceil(a.en / h)); fw, fh = w * k, h * k; ara = 4
        bas = "%d×%d oyuncu görüntüsü, ×%d büyütülmüş" % (ims[0].width, ims[0].height, k)
    else:
        fw = a.en; fh = int(h * fw / w); ara = 0; bas = metin
    ust, alt = 34, 40
    sat = []
    for s in range(2):
        Sh = Image.new("RGB", (12 * fw + 11 * ara, (ust if s == 0 else 0) + fh + alt), (24, 24, 28)); d = ImageDraw.Draw(Sh)
        y0 = ust if s == 0 else 0
        if s == 0:
            d.text((8, 6), "Şerit %s  |  %s  |  %s  |  30 kare/sn" % (a.kod, a.anahtar, bas), fill=(235, 235, 235), font=S.font(18))
        for j in range(12):
            n = s * 12 + j
            if n >= len(rows):
                break
            c = ims[n].crop((x, y, x + w, y + h)).resize((fw, fh), Image.NEAREST if kip == "oyun" else Image.LANCZOS)
            px = j * (fw + ara); Sh.paste(c, (px, y0)); t = float(rows[n]["konum"])
            d.text((px + 4, y0 + fh + 2), "%.2f s" % t, fill=(170, 170, 170), font=S.font(13))
            d.text((px + 4, y0 + fh + 18), S.harf_an(harf, t), fill=(255, 255, 255), font=S.font(16))
        sat.append(Sh)
    T = Image.new("RGB", (sat[0].width, sat[0].height + sat[1].height)); T.paste(sat[0], (0, 0)); T.paste(sat[1], (0, sat[0].height))
    T.save(a.cikti); kok = a.cikti[:-4]
    sat[0].save(kok + "_1.png"); sat[1].save(kok + "_2.png")
    print("SERIT30", a.cikti, T.size, "kare", len(rows))


if __name__ == "__main__":
    main()
