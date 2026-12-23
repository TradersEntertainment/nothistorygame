#!/usr/bin/env python3
"""G35 3. tur kör ölçüm hazırlığı: önce/sonra kare dizinlerinden rastgele kodlu 24 karelik şeritler (serit30.py).
  python3 tests/_agiz35/tur.py --once <kök> --sonra <kök> --cikti <dizin> [--tohum N] ad:kip[:yükseklik] …
--iyi <kök>: o güne kadarki en iyi turun aynı şeritleri de, işaretsiz, aynı sete girer (GOZ_A43_2: ilerleme aynı eleştirmenin iki şeride
verdiği farktan okunur). Kırpım boyu "önce"ninki, merkez iki sürümde aynı kuralla ağza oturur (serit.py). Çıktı: <kod>_1.png, <kod>_2.png, anahtar.json (kod → ad, kip, sürüm),
liste1.txt ve liste2.txt (iki eleştirmenin okuma sırası; ikincisi ters)."""
import argparse, json, os, random, subprocess, sys

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); B = os.path.dirname(os.path.abspath(__file__))
ap = argparse.ArgumentParser(); ap.add_argument("--once", default=""); ap.add_argument("--sonra"); ap.add_argument("--iyi", default=""); ap.add_argument("--cikti"); ap.add_argument("--tohum", type=int, default=0)
ap.add_argument("isler", nargs="+"); a = ap.parse_args()
L = {}
for s in open(os.path.join(B, "cek.sh")):
    q = s.strip().strip('"').split()
    if s.startswith('\t"') and len(q) >= 5:
        L[q[0]] = q
R = random.Random(a.tohum or None); os.makedirs(a.cikti, exist_ok=True); an = {}; ciftler = []
ALF = "ABCDEFGHJKLMNPRSTUVYZ"


def kos(*k):
    r = subprocess.run([sys.executable] + [str(x) for x in k], capture_output=True, text=True)
    if r.returncode:
        sys.exit("HATA %s\n%s%s" % (k, r.stdout, r.stderr))


for i in a.isler:
    p = i.split(":"); ad, kip = p[0], p[1]; h = p[2] if len(p) > 2 else ("720" if kip == "yakin" else "1080")
    q = L[ad]; t0 = q[5] if kip == "oyun" and len(q) > 5 else q[4]; d = "%s_%s_%s" % (ad, kip, h)
    boy = None; cift = []
    for sur, kok in (("once", a.once), ("sonra", a.sonra), ("iyi", a.iyi)):
        dz = os.path.join(kok, d) if kok else ""
        if not dz or not os.path.isdir(dz):
            continue
        kod = R.choice(ALF) + "%03d" % R.randrange(1000)
        while kod in an:
            kod = R.choice(ALF) + "%03d" % R.randrange(1000)
        gec = os.path.join(a.cikti, "." + kod + ".png")
        kos(B + "/serit.py", "--dizin", dz, "--anahtar", q[3], "--t0", t0, "--kod", kod, "--cikti", gec)
        k = json.load(open(gec + ".json"))["kirp"]
        if boy and boy != k[2]:                      # önce'nin boyu, kendi merkezi
            k = [max(0, int(round(k[0] + (k[2] - boy) / 2))), max(0, int(round(k[1] + (k[3] - boy) / 2))), boy, boy]
        boy = boy or k[2]
        kos(B + "/serit30.py", "--dizin", dz, "--anahtar", q[3], "--t0", t0, "--kod", kod, "--kirp", ",".join(map(str, k)), "--cikti", os.path.join(a.cikti, kod + ".png"))
        for f in (gec, gec + ".json"):
            os.remove(f)
        an[kod] = dict(ad=ad, kip=kip, h=h, surum=sur, kirp=k); cift.append(kod)
    R.shuffle(cift); ciftler.append(cift)
json.dump(an, open(os.path.join(a.cikti, "anahtar.json"), "w"), indent=1)
R.shuffle(ciftler); s1 = [k for c in ciftler for k in c]
for n, s in (("liste1.txt", s1), ("liste2.txt", s1[::-1])):
    open(os.path.join(a.cikti, n), "w").write("\n".join("%s/%s_%d.png" % (os.path.abspath(a.cikti), k, j) for k in s for j in (1, 2)) + "\n")
print("TUR35", a.cikti, len(an), "şerit")
