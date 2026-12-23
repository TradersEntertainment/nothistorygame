# kor_tur.py <tur> <cikti> <takim_boyu> <etiket/dizin>...: karışık kod verir, anahtarı ayrı dosyaya yazar
import random, subprocess, sys, os, json
tur, cik, boy = sys.argv[1], sys.argv[2], int(sys.argv[3]); l = sys.argv[4:]
random.seed("tur" + tur); random.shuffle(l)
harf = "BCDFGHKLMNPRSTVZ"; kod = set()
while len(kod) < len(l): kod.add(random.choice(harf) + random.choice(harf) + str(random.randint(10, 99)))
kod = sorted(kod); random.shuffle(kod); anah = {}
for i, (k, d) in enumerate(zip(kod, l)):
    t = "t%d" % (i // boy + 1); e, a = d.split("/", 1); p = "/root/is/w43/dizi/%s/kare/%s" % (e, a)
    assert os.path.exists(p + "/meta.json"), p
    subprocess.check_call(["/root/is/venv/bin/python3", "-I", "/home/user/nothistorygame/tools/hareket37/kor43.py", "%s/%s" % (cik, t), "%s=%s" % (k, p)])
    anah[k] = [t, d]
json.dump(anah, open("/root/is/w43/anahtar_%s.json" % tur, "w"), indent=0)
for t in sorted(set(v[0] for v in anah.values())): print(t, " ".join(k for k in anah if anah[k][0] == t))
