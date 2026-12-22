#!/usr/bin/env python3
"""agizO şerit: OYUNCUNUN GÖRDÜĞÜ görüntünün GERÇEK pikselleri. Çekim videosundan (tests/_agizO/cek.sh) ardışık 12 kare
(15 kare/sn: 30 kare/sn videoda her ikinci kare; ilk kare akış konumu t0'ı yukarı geçen kare, tests/_agiz33/serit.py ile
aynı seçim), her karede baş bölgesinin kare kırpımı (yüz kutusu + çevresi: kenar ≈ 3 × yüz yüksekliği), ARA DEĞERLEMESİZ
(en yakın komşu) tam sayı katıyla büyütülmüş (k = ⌈240 / kenar⌉: yükseklik ≥ 240 px). Her karenin altında satır içi
zaman ve o anki ses (tests/_agiz33/serit.py harf_an: hizala harfleri + dolgu33e; G33g/G33h ile aynı etiket biçimi).
Başlıkta yalnız "Şerit <kod>", replik anahtarı ve çözünürlük; önce/sonra bilgisi yok.

Yüz kutusu: CSV'deki ağız ortası (ax, ay) ve kaş ortası (kx, ky; tests/_agizO/cek.gd) ekran yerinden (görünüm uzayı
1280×720 → video boyu): d = |kaş − ağız|, yüz yüksekliği ≈ 2,3·d (saç çizgisi kaşın 0,75·d üstü, çene ağzın 0,55·d altı),
yüz ortası = kaş + 0,4·(ağız − kaş). Kaş sütunu olmayan CSV'de (önce çekimi: m58b'nin tests/_agiz33e/cek.gd'si) yüz
boyu ve ağıza göre yüz ortası --yuz (sonra çekiminin CSV'si, aynı t0 seçimi) ile alınır, ağız yeri kendi CSV'sinden.
--kirp x,y,w,h verilirse doğrudan o kırpım (yakın plan).

  python3 -I tests/_agizO/serit.py --video V.mp4 --olcu olcu.csv --bas N --anahtar K --t0 SN --kod O123 --cikti s.jpg
        [--yuz SONRA.csv,BAS] [--kirp x,y,w,h] [--etiket "oyuncu görüntüsü"]"""
import argparse, csv, importlib.util, json, math, os, sys
from PIL import Image, ImageDraw

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(KOK, "tools", "agiz"))
_sp = importlib.util.spec_from_file_location("serit33", os.path.join(KOK, "tests", "_agiz33", "serit.py"))
S = importlib.util.module_from_spec(_sp)
_sp.loader.exec_module(S)
import hizala as HZ  # noqa: E402

VP = (1280.0, 720.0)     # cek.gd unproject_position görünüm uzayı (project.godot viewport, stretch canvas_items)


def harf_of(anahtar):
    r = HZ.tek(anahtar, "tr")
    harf = r["tani"]["harf"]
    import dolgu33e as DG      # tests/_agiz33/serit.py main() ile aynı dolgu eklemesi
    F_, e_ = DG.M.ozellik(r["x"])
    _, ek = DG.dolgu(r["kareler"], e_, F_[:, 13] / 3.0)
    hf = {HZ.ACIK: "a", HZ.GEN_E: "e", HZ.GEN_I: "i", HZ.YUV_O: "o", HZ.YUV_U: "u"}
    for ta, tb, vz in ek:
        harf = [(x0, x1, h) for x0, x1, h in harf if x1 <= ta or x0 >= tb] + \
            [(x0, min(x1, ta), h) for x0, x1, h in harf if x0 < ta < x1] + [(ta, tb, hf.get(vz, "a"))] + \
            [(max(x0, tb), x1, h) for x0, x1, h in harf if x0 < tb < x1 and x0 >= ta]
        harf.sort(key=lambda q: q[0])
    return harf


def secim(olcu, bas, t0):
    """tests/_agiz33/serit.py satir() ile aynı: t0'ı yukarı geçen ilk kare, sonra her ikinci kare (12)"""
    def tam(r):        # elle durdurulan çekimin son (yarım yazılmış) satırı atılır
        try:
            return all(r.get(c) not in (None, "") for c in ("kare", "konum", "ax", "ay")) and float(r["ay"]) == float(r["ay"])
        except ValueError:
            return False
    rows = [r for r in csv.DictReader(open(olcu)) if tam(r) and int(r["kare"]) >= bas]
    k0 = None
    onceki = float("inf")
    for r in rows:
        # konum < 0 (yüz satırın sesini henüz almıyor): zaman BAS'tan beri geçen süre; yoksa −1 → ilk geçerli konum
        # t0'ı "yukarı geçmiş" sayılıp şerit yanlış ana kayıyordu (fatih12 oyun: konum ilk 30 karede −1, sonra 1,04)
        zt = float(r["konum"]) if float(r["konum"]) >= 0 else (int(r["kare"]) - bas) / 30.0
        if onceki < t0 <= zt:
            k0 = int(r["kare"]) - bas
            break
        onceki = zt
    if k0 is None:
        k0 = int(round(t0 * 30))
    idx = [k0 + 2 * i for i in range(12)]
    by = {int(r["kare"]) - bas: r for r in rows}
    return idx, [by.get(i) for i in idx]


def med(v):
    v = sorted(v)
    return v[len(v) // 2] if v else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--video"); ap.add_argument("--olcu"); ap.add_argument("--bas", type=int)
    ap.add_argument("--anahtar"); ap.add_argument("--t0", type=float); ap.add_argument("--kod"); ap.add_argument("--cikti")
    ap.add_argument("--yuz", default=""); ap.add_argument("--kirp", default="")
    ap.add_argument("--etiket", default="oyuncu görüntüsü"); ap.add_argument("--olcu_json", default="")
    a = ap.parse_args()
    harf = harf_of(a.anahtar)
    idx, rows = secim(a.olcu, a.bas, a.t0)
    ims = S.kareler(a.video, idx)
    if len(ims) != 12:
        sys.exit("HATA kare sayisi %d" % len(ims))
    W, H = ims[0].size
    s = W / VP[0]
    bilgi = {"kod": a.kod, "video": a.video, "W": W, "H": H, "kareler": idx}
    if a.kirp:
        x, y, w, h = [int(v) for v in a.kirp.split(",")]
        kenar_w, kenar_h = w, h
    else:
        az = [(float(r["ax"]), float(r["ay"])) for r in rows if r and float(r["ax"]) > 0]
        mx, my = med([p[0] for p in az]), med([p[1] for p in az])
        if a.yuz:
            yo, yb = a.yuz.split(",")
            _, yr = secim(yo, int(yb), a.t0)
        else:
            yr = rows
        kz = [(float(r["ax"]), float(r["ay"]), float(r["kx"]), float(r["ky"])) for r in yr
              if r and "kx" in r and float(r["kx"]) > 0 and float(r["ax"]) > 0]
        d = med([math.hypot(q[0] - q[2], q[1] - q[3]) for q in kz])
        ox = med([q[2] + 0.4 * (q[0] - q[2]) - q[0] for q in kz])     # yüz ortası − ağız (görünüm uzayı)
        oy = med([q[3] + 0.4 * (q[1] - q[3]) - q[1] for q in kz])
        yuz_h = 2.3 * d * s
        kenar = int(round(3.0 * yuz_h))
        cx, cy = (mx + ox) * s, (my + oy) * s
        x = int(round(cx - kenar / 2)); y = int(round(cy - kenar / 2))
        kenar_w = kenar_h = kenar
        hareket = max(math.hypot((p[0] - mx) * s, (p[1] - my) * s) for p in az) if az else -1
        bilgi.update({"agiz_px": [round(mx * s, 1), round(my * s, 1)], "kas_agiz_px": round(d * s, 2),
                      "yuz_yuksekligi_px": round(yuz_h, 1), "agiz_genislik_px": med([float(r["mw"]) * s for r in yr if r and "mw" in r and float(r["mw"]) > 0]),
                      "agiz_en_cok_kayma_px": round(hareket, 1)})
    # kırpım kare içinde kalır (kenara dayanırsa kaydırılır; bilgiye yazılır)
    x0, y0 = x, y
    x = max(0, min(x, W - kenar_w)); y = max(0, min(y, H - kenar_h))
    k = max(1, math.ceil(240 / kenar_h))
    bilgi.update({"kirp": [x, y, kenar_w, kenar_h], "kirp_kaydi": [x - x0, y - y0], "kat": k})
    fw, fh = kenar_w * k, kenar_h * k
    ust, alt, ara = 34, 40, 4
    Sh = Image.new("RGB", (12 * fw + 11 * ara, ust + fh + alt), (24, 24, 28))
    dr = ImageDraw.Draw(Sh)
    dr.text((8, 6), "Şerit %s  |  %s  |  %d×%d %s, ×%d büyütülmüş" % (a.kod, a.anahtar, W, H, a.etiket, k),
            fill=(235, 235, 235), font=S.font(18))
    zam = []
    for j, im in enumerate(ims):
        c = im.crop((x, y, x + kenar_w, y + kenar_h)).resize((fw, fh), Image.NEAREST)
        px = j * (fw + ara)
        Sh.paste(c, (px, ust))
        # konum yoksa (−1: yüz kapısı kapalı, konuşan > 15 m) satır başından (BAS) geçen süre
        t = float(rows[j]["konum"]) if rows[j] and float(rows[j]["konum"]) >= 0.0 else idx[j] / 30.0
        hs = S.harf_an(harf, t)
        zam.append([round(t, 4), hs])
        dr.text((px + 4, ust + fh + 2), "%.2f s" % t, fill=(170, 170, 170), font=S.font(13))
        dr.text((px + 4, ust + fh + 18), hs, fill=(255, 255, 255), font=S.font(16))
    os.makedirs(os.path.dirname(os.path.abspath(a.cikti)), exist_ok=True)
    Sh.save(a.cikti, quality=95, subsampling=0)
    bilgi["etiketler"] = zam
    if a.olcu_json:
        json.dump(bilgi, open(a.olcu_json, "w"), ensure_ascii=False, indent=1)
    print("SERITO", a.cikti, json.dumps({q: bilgi[q] for q in bilgi if q not in ("etiketler", "kareler")}, ensure_ascii=False))


if __name__ == "__main__":
    main()
