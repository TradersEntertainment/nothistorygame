#!/usr/bin/env python3
"""Semt planı: dok.gd'nin JSON'undan kuş bakışı PNG. Koordinatlar v2 metresi (x sağa, z aşağı); renk = kutunun arazi üstü yüksekliği.
   plan.py veri.json kamera.json klasör [ad …]"""
import json, math, sys
from PIL import Image, ImageDraw
V = json.load(open(sys.argv[1])); K = json.load(open(sys.argv[2])); P = 7.0
for ad in (sys.argv[4:] or V):
    v = V[ad]; R = v["yari"]; cx, cz = v["ort"]; n = int(R // 5) * 2 + 1; W = int(R * 2 * P)
    f = lambda x, z: ((x - cx + R) * P, (z - cz + R) * P)
    im = Image.new("RGB", (W, W), (236, 228, 208)); d = ImageDraw.Draw(im, "RGBA")
    def h(x, z):
        i = min(max(round((x - cx) / 5) + n // 2, 0), n - 1); j = min(max(round((z - cz) / 5) + n // 2, 0), n - 1); return v["h"][j * n + i]
    for j in range(n):
        for i in range(n):
            if v["h"][j * n + i] < 0.05:
                a, b = f(cx + (i - n // 2) * 5 - 2.5, cz + (j - n // 2) * 5 - 2.5); d.rectangle([a, b, a + 5 * P, b + 5 * P], fill=(120, 170, 215, 255))
    kt = []
    for x, y, z, tur, sek, bx, bz in v["kutu"]:
        if not sek.startswith("b:") and not sek.startswith("k:"):
            pass
        s = sek.split(":", 1)[1].split(",") if ":" in sek else sek.split(",")
        try: s = [float(q) / 1000 for q in s]
        except ValueError: continue
        if len(s) == 3: w, hh, dd = s
        elif len(s) == 2: w = dd = 2 * s[0]; hh = s[1]
        else: continue
        ax = [float(q) / 1000 for q in bx.split(",")]; az = [float(q) / 1000 for q in bz.split(",")]
        kt.append((y + hh / 2 - h(x, z), x, z, w, dd, ax, az, y - hh / 2 - h(x, z)))
    for ust, x, z, w, dd, ax, az, alt in sorted(kt, key=lambda q: q[0]):
        if ust < 0.35 or alt > 2.2: continue
        r = (70, 60, 50) if ust > 6 else (150, 95, 65) if ust > 3 else (205, 160, 90) if ust > 1.2 else (175, 200, 130)
        c = [f(x + ax[0] * a * w / 2 + az[0] * b * dd / 2, z + ax[2] * a * w / 2 + az[2] * b * dd / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        d.polygon(c, fill=r + (225,), outline=(40, 30, 20))
    for t in range(int((cx - R) // 10 * 10), int(cx + R) + 1, 10):
        a = f(t, cz)[0]; d.line([a, 0, a, W], fill=(0, 0, 0, 45)); d.text((a + 2, 2), str(t), fill=(0, 0, 160))
    for t in range(int((cz - R) // 10 * 10), int(cz + R) + 1, 10):
        b = f(cx, t)[1]; d.line([0, b, W, b], fill=(0, 0, 0, 45)); d.text((2, b + 1), str(t), fill=(0, 0, 160))
    for j in range(0, n, 2):
        for i in range(0, n, 2):
            a, b = f(cx + (i - n // 2) * 5, cz + (j - n // 2) * 5); d.text((a + 3, b + 9), "%.1f" % v["h"][j * n + i], fill=(110, 110, 110))
    for g, r in (("g1", (220, 0, 0)), ("g2", (0, 90, 220))):
        if g not in K[ad]: continue
        q = K[ad][g]; e = (q["goz"][0] * .35, -q["goz"][1] * .35); b = (q["bak"][0] * .35, -q["bak"][1] * .35); y = math.atan2(b[1] - e[1], b[0] - e[0]); a0 = f(*e)
        yy = math.atan(math.tan(math.radians(q.get("fov", 70)) / 2) * 16 / 9)
        for s in (-1, 1): d.line([a0, f(e[0] + 40 * math.cos(y + s * yy), e[1] + 40 * math.sin(y + s * yy))], fill=r + (200,), width=2)
        d.ellipse([a0[0] - 5, a0[1] - 5, a0[0] + 5, a0[1] + 5], fill=r); d.text((a0[0] + 7, a0[1] - 5), g, fill=r)
    d.text((40, 16), "%s  %s" % (ad, sorted(v["ad"].items(), key=lambda q: -q[1])[:4]), fill=(160, 0, 0)); im.save("%s/%s.png" % (sys.argv[3], ad))
