#!/usr/bin/env python3
"""konusma.py <önce dizini> <sonra dizini> <ses.mp3> <çıktı.mp4>: tam cümle, yan yana, 30 kare/sn, kayıpsız karelerden.
Her sürümün karesi kendi ses konumuna (olcu35 'konum') göre dizilir; ses videonun ilk karesinin konumundan başlar."""
import csv, glob, os, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFont

on, so, ses, cik = sys.argv[1:5]; EN, BOY = 560, 600


def oku(d):
    R = [r for r in csv.DictReader(open(glob.glob(d + "/olcu35_*.csv")[0]))]
    return [(float(r["konum"]), "%s/kare_yakin_%06d.png" % (d, int(r["kare"])), float(r["ax"]), float(r["ay"])) for r in R if float(r["konum"]) >= 0.0]      # cümle bitince konum -1 yazılır


A, B = oku(on), oku(so)
t0 = max(A[0][0], B[0][0]); t1 = min(A[-1][0], B[-1][0]); n = int((t1 - t0) * 30) + 1
f = ImageFont.load_default(size=18)
with tempfile.TemporaryDirectory() as g:
    for i in range(n):
        W = Image.new("RGB", (EN * 2 + 4, BOY), (20, 20, 24))
        for k, (ad, S) in enumerate((("eski", A), ("yeni", B))):
            q = min(S, key=lambda x: abs(x[0] - (t0 + i / 30)))
            mx = sorted(x[2] for x in S)[len(S) // 2]; my = sorted(x[3] for x in S)[len(S) // 2]      # sabit kırpım: ortanca ağız yeri
            im = Image.open(q[1]).convert("RGB"); s = im.width / 1280
            x0 = min(max(int(mx * s - EN / 2), 0), im.width - EN); y0 = min(max(int(my * s - BOY * 0.62), 0), im.height - BOY)
            W.paste(im.crop((x0, y0, x0 + EN, y0 + BOY)), (k * (EN + 4), 0))
            ImageDraw.Draw(W).text((k * (EN + 4) + 10, 8), ad, font=f, fill=(240, 240, 240), stroke_width=2, stroke_fill=(0, 0, 0))
        W.save("%s/%05d.png" % (g, i))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", "30", "-i", g + "/%05d.png", "-ss", "%.3f" % t0, "-i", ses, "-c:v", "libx264", "-crf", "14",
                    "-preset", "slow", "-pix_fmt", "yuv444p", "-c:a", "aac", "-b:a", "128k", "-t", "%.3f" % (n / 30), "-movflags", "+faststart", cik], check=True)
print("KONUSMA %s kare=%d sn=%.2f boy=%d KB" % (cik, n, n / 30, os.path.getsize(cik) // 1024))
