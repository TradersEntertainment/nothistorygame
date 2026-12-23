# Hareket şeridi montajı (yakin_dizi.gd kareleri). Kullanım: serit.py <dizin> [bolum]
# <dizin>/kare/<bolum>_<kisi>_<an>/{<aci>_<kk>.jpg, meta.json} -> <dizin>/serit_<bolum>_<kisi>_<an>_<aci>.jpg (4 sütun)
# Her karenin sol üst köşesinde kare no ve oyun zamanı, alt köşede ölçüler (hız, katman 2 ağırlığı, animasyon, jest).
import json, os, sys, glob
from PIL import Image, ImageDraw, ImageFont

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FONTB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def font(p, n):
    try:
        return ImageFont.truetype(p, n)
    except OSError:
        return ImageFont.load_default()


def yazi(d, xy, s, f, renk=(255, 255, 255)):
    x, y = xy
    b = d.textbbox((x, y), s, font=f)
    d.rectangle((b[0] - 3, b[1] - 2, b[2] + 3, b[3] + 2), fill=(0, 0, 0))
    d.text((x, y), s, font=f, fill=renk)


def main():
    kok = sys.argv[1]
    bolum = sys.argv[2] if len(sys.argv) > 2 else ""
    fb, fs, fh = font(FONTB, 22), font(FONT, 14), font(FONTB, 18)
    for md in sorted(glob.glob(os.path.join(kok, "kare", "*", "meta.json"))):
        try:
            m = json.load(open(md))
        except (OSError, ValueError):
            continue
        if bolum and m.get("bolum") != bolum:
            continue
        kd = os.path.dirname(md)
        kareler = {k["k"]: k for k in m.get("kareler", [])}
        for aci in m.get("acilar", []):
            yollar = sorted(glob.glob(os.path.join(kd, "%s_[0-9][0-9].jpg" % aci)))
            if not yollar:
                continue
            ilk = Image.open(yollar[0])
            w, h = ilk.size
            sut = 2 if w > 2.2 * h else 4
            sat = (len(yollar) + sut - 1) // sut
            ust = 34
            out = Image.new("RGB", (w * sut, h * sat + ust), (20, 20, 20))
            d = ImageDraw.Draw(out)
            baslik = "%s | %s (%s) | %s | %s | %s | %d kare, hedef %.0f fps, zaman %s" % (
                m.get("bolum"), m.get("kisi"), m.get("model") or m.get("spk"), m.get("an"), aci, m.get("not", ""),
                len(yollar), m.get("fps", 0), m.get("zaman", ""))
            d.text((8, 7), baslik, font=fh, fill=(255, 230, 120))
            for i, y in enumerate(yollar):
                k = int(os.path.basename(y)[len(aci) + 1:len(aci) + 3])
                im = Image.open(y).convert("RGB")
                if im.size != (w, h):
                    im = im.resize((w, h))
                x0, y0 = (i % sut) * w, ust + (i // sut) * h
                out.paste(im, (x0, y0))
                km = kareler.get(k, {})
                yazi(d, (x0 + 6, y0 + 5), "#%d  t=%.3f" % (k, km.get("t", 0.0)), fb, (255, 255, 0))
                alt = "v=%.2f w2=%s %s/%s jr=%s jl=%s sy=%s ts=%s%s%s" % (
                    km.get("v", 0.0), km.get("w2", "-"), km.get("anim", "-"), km.get("cal", "-"), km.get("jr", "-"),
                    km.get("jl", "-"), km.get("seyrek", "-"), km.get("ts", "-"), " KONUS" if km.get("konus") else "",
                    " TUT" if km.get("tut") else "")
                yazi(d, (x0 + 6, y0 + h - 22), alt, fs)
                ek = []
                if "ft" in km:
                    ek.append("fizik t=%.3f" % km["ft"])
                if km.get("kam"):
                    ek.append("kamera: %s" % km["kam"])
                if km.get("ortu"):
                    ek.append("ortu gizli: %s" % km["ortu"])
                if ek:
                    yazi(d, (x0 + 6, y0 + h - 42), "  ".join(ek), fs, (180, 220, 255))
                d.rectangle((x0, y0, x0 + w - 1, y0 + h - 1), outline=(60, 60, 60))
            hedef = os.path.join(kok, "serit_%s_%s_%s_%s.jpg" % (m.get("bolum"), m.get("kisi"), m.get("an"), aci))
            out.save(hedef, quality=90)
            print("DIZI %s" % hedef)


if __name__ == "__main__":
    main()
