#!/usr/bin/env python3
"""G33 şerit: konuşma videosundan ardışık 12 kare (15 kare/sn: 30 kare/sn videoda her ikinci kare), altında o anda
söylenen ses (hizalanmış harf; büyük harf = kare anındaki ses, yanında komşuları) ve satır içi zaman.

  python3 tests/_agiz33/serit.py --video V.mp4 --olcu olcu.csv --bas BAS_KARE --anahtar K [--dil tr]
        --t0 SN (satır içi başlangıç, akış sn'si) --cikti serit.jpg [--kirp x,y,w,h] [--baslik "..."]
        [--video2 ONCE.mp4 --olcu2 ... --bas2 ...]   (ikinci satır: önce/sonra)
Kare seçimi CSV'deki akış konumundan (konum ≥ t0 olan ilk kare) yapılır; ölçü satırı yoksa kare = bas + t0·30."""
import argparse, csv, io, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "agiz"))
import hizala as HZ  # noqa: E402

FONT = None
for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/dejavu/DejaVuSans.ttf"):
    if os.path.exists(f):
        FONT = f


def font(n):
    return ImageFont.truetype(FONT, n) if FONT else ImageFont.load_default()


def kare_al(video, i):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", video, "-vf", "select=eq(n\\,%d)" % i, "-vframes", "1", "-f", "image2pipe",
                        "-vcodec", "png", "-"], capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(b)).convert("RGB")


def kareler(video, idx):
    """Birden çok kare tek geçişte"""
    sec = "+".join("eq(n\\,%d)" % i for i in idx)
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", video, "-vf", "select=%s" % sec, "-vsync", "0", "-f", "image2pipe",
                          "-vcodec", "png", "-"], capture_output=True, check=True).stdout
    ims = []
    p = 0
    sig = b"\x89PNG\r\n\x1a\n"
    parts = out.split(sig)[1:]
    for q in parts:
        ims.append(Image.open(io.BytesIO(sig + q)).convert("RGB"))
    return ims


## agizO (G33h r3 Fatih "sessiz" etiketli açık kareler 0,6664 / 0,7243): kare zamanı (CSV konumu) kare başına bir kez
## örneklenir ve kare 1/30 sn görünür; ağız sesi ONDEN (15 ms) önden götürür. Harf aralıklarının arasına düşen kare, en
## yakın sesin aralığına YARIM_KARE'den yakınsa o sesle etiketlenir ("·" yalnız gerçek boşlukta). Fatih'in iki karesi
## sesin −11 / −8 dB'lik (satır tepesine göre) ünlüsündeydi; dolgu33e'nin E aralığı (0,672–0,722) duyulan ünlüden
## (≈ 0,652–0,752) dar kaldığı için 5,6 / 2,3 ms dışarıda "·" yazıyordu.
YARIM_KARE = 1.0 / 60.0


def harf_an(harf, t):
    cur = ""
    i_cur = -1
    for i, (a, b, h) in enumerate(harf):
        if a <= t < b:
            cur, i_cur = h, i
    if i_cur < 0:
        en = YARIM_KARE
        for i, (a, b, h) in enumerate(harf):
            d = a - t if t < a else t - b
            if d <= en:
                en, cur, i_cur = d, h, i
    if i_cur < 0:
        return "·"
    on = "".join(h for _, _, h in harf[max(0, i_cur - 2):i_cur])
    ar = "".join(h for _, _, h in harf[i_cur + 1:i_cur + 3])
    return "%s[%s]%s" % (on, cur.upper(), ar)


def satir(video, olcu, bas, t0, harf, kirp, fps=30.0, kare0=None):
    rows = list(csv.DictReader(open(olcu))) if olcu and os.path.exists(olcu) else []
    rows = [r for r in rows if int(r["kare"]) >= bas]     # kesimden önceki (bölümün kendi repliği) satırlar dışarıda
    k0 = None
    onceki = float("inf")
    for r in rows:      # t0'ı yukarı doğru geçen ilk kare (kesim anında önceki çalışın sonu kalmışsa atla)
        if onceki < t0 <= float(r["konum"]):
            k0 = int(r["kare"]) - bas
            break
        onceki = float(r["konum"])
    if k0 is None:
        k0 = int(round(t0 * fps))
    if kare0 is not None:      # sessiz figüran: başlangıç karesi doğrudan (ölçü satırının kare numarası)
        k0 = kare0 - bas
    idx = [k0 + 2 * i for i in range(12)]
    ims = kareler(video, idx)
    konum = {int(r["kare"]) - bas: float(r["konum"]) for r in rows}
    out = []
    for j, im in enumerate(ims):
        if kirp:
            x, y, w, h = kirp
            im = im.crop((x, y, x + w, y + h))
        t = konum.get(idx[j], t0 + j * 2 / fps)
        out.append((im, t, harf_an(harf, t)))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--video"); ap.add_argument("--olcu"); ap.add_argument("--bas", type=int, default=0)
    ap.add_argument("--video2"); ap.add_argument("--olcu2"); ap.add_argument("--bas2", type=int, default=0)
    ap.add_argument("--etiket", default=""); ap.add_argument("--etiket2", default="")
    ap.add_argument("--anahtar"); ap.add_argument("--dil", default="tr"); ap.add_argument("--t0", type=float, default=0.3)
    ap.add_argument("--cikti"); ap.add_argument("--kirp", default=""); ap.add_argument("--baslik", default="")
    ap.add_argument("--en", type=int, default=240)
    ap.add_argument("--kare0", type=int, default=None)   # sessiz figüran: şeridin ilk karesi (CSV kare numarası)
    a = ap.parse_args()
    if a.anahtar in (None, "-"):   # sessiz figüran: satır yok, harf yok
        r, harf = {"metin": "(sessiz: dinleyen / sohbet eden figüran)"}, []
    else:
        r = HZ.tek(a.anahtar, a.dil)
        harf = r["tani"]["harf"]
        if a.dil == "tr" and os.environ.get("DOLGU33E", "1") == "1":
            # G33e: oyundaki çizelge yutulmuş ünlü dolgusuyla (tools/agiz/dolgu33e.py): o aralıklar ünlü olarak yazılır
            import dolgu33e as DG
            F_, e_ = DG.M.ozellik(r["x"])
            _, ek = DG.dolgu(r["kareler"], e_, F_[:, 13] / 3.0)
            hf = {HZ.ACIK: "a", HZ.GEN_E: "e", HZ.GEN_I: "i", HZ.YUV_O: "o", HZ.YUV_U: "u"}
            for ta, tb, vz in ek:
                harf = [(x0, x1, h) for x0, x1, h in harf if x1 <= ta or x0 >= tb] + \
                    [(x0, min(x1, ta), h) for x0, x1, h in harf if x0 < ta < x1] + [(ta, tb, hf.get(vz, "a"))] + \
                    [(max(x0, tb), x1, h) for x0, x1, h in harf if x0 < tb < x1 and x0 >= ta]
                harf.sort(key=lambda q: q[0])
    kirp = [int(v) for v in a.kirp.split(",")] if a.kirp else None
    satirlar = [(a.etiket, satir(a.video, a.olcu, a.bas, a.t0, harf, kirp, kare0=a.kare0))]
    if a.video2:
        satirlar.append((a.etiket2, satir(a.video2, a.olcu2, a.bas2, a.t0, harf, kirp)))
    w = a.en
    im0 = satirlar[0][1][0][0]
    h = int(im0.height * w / im0.width)
    ust = 34
    alt = 40
    sol = 110 if any(e for e, _ in satirlar) else 0
    S = Image.new("RGB", (sol + 12 * w, ust + len(satirlar) * (h + alt)), (24, 24, 28))
    d = ImageDraw.Draw(S)
    d.text((8, 6), "%s  |  %s  |  %s" % (a.baslik, a.anahtar, r["metin"]), fill=(235, 235, 235), font=font(18))
    for si, (et, ks) in enumerate(satirlar):
        y0 = ust + si * (h + alt)
        if et:
            d.text((6, y0 + h // 2 - 10), et, fill=(255, 220, 120), font=font(18))
        for j, (im, t, hs) in enumerate(ks):
            S.paste(im.resize((w, h), Image.LANCZOS), (sol + j * w, y0))
            d.text((sol + j * w + 4, y0 + h + 2), "%.2f s" % t, fill=(170, 170, 170), font=font(13))
            d.text((sol + j * w + 4, y0 + h + 18), hs, fill=(255, 255, 255), font=font(16))
    os.makedirs(os.path.dirname(os.path.abspath(a.cikti)), exist_ok=True)
    S.save(a.cikti, quality=88)
    print("SERIT", a.cikti)


if __name__ == "__main__":
    main()
