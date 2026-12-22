# sira.py <sıra dosyası> <en çok dakika> : ışık pişirme sırası. Her satır: yer grup boy ornek yon sahne. Biten satır <dosya>.bitti'ye yazılır ve
#   bir daha koşmaz; süre dolmaya yaklaşınca yeni iş başlatılmaz (arka plan sınırında yarıda kesilmesin). Yeniden çalıştırınca kaldığı yerden sürer.
import sys, os, subprocess, time
F, DK = sys.argv[1], float(sys.argv[2]); B = F + ".bitti"; t0 = time.time(); os.chdir("/root/is/blender")
bit = open(B).read().split("\n") if os.path.exists(B) else []; IS = [l.strip() for l in open(F) if l.strip() and l[0] != "#"]; enuzun = 0
for l in IS:
    if l in bit: continue
    yer, g, boy, spp, yon, sah, tah = l.split(); gec = (time.time()-t0)/60
    if gec + float(tah) > DK: print("SIRA_DURDU", round(gec), "dk; kalan:", l, flush=True); sys.exit(0)
    t = time.time(); r = subprocess.run(["nice", "-n", "6", "v/bin/python", "isikla.py", yer, g, boy, spp, sah], env={**os.environ, "YON": yon}, capture_output=True, text=True)
    c = [x for x in (r.stdout + r.stderr).split("\n") if x.startswith("ISIKLA") or "Error" in x]; print("\n".join(c), flush=True)
    if r.returncode or not any(x.startswith("ISIKLA_BITTI") for x in c): print("SIRA_HATA", l, r.returncode, (r.stderr or r.stdout)[-600:], flush=True); sys.exit(1)
    open(B, "a").write(l + "\n"); print("SIRA_OK", l.rsplit(" ", 2)[0], round((time.time()-t)/60, 1), "dk", flush=True)
print("SIRA_BITTI", flush=True)
