# wfcoz.py <ad> <workflow çıktı dosyası> : iki eleştirmenin yapılandırılmış yanıtı -> kpuan + kusur dökümü (yalnız yeni kareler tam, eskiler puan)
import sys, json, subprocess, re
ad, f = sys.argv[1:3]; t = open(f).read(); j = json.loads(t); j = j.get("result", j); j = json.loads(j) if isinstance(j, str) else j
A = json.load(open(f"/root/is/w/{ad}.json"))
for s in "ab":
    r = j[s]; K = {k["ad"].replace(".jpg","").split("/")[-1].zfill(2): k for k in r["kareler"]}; P = [str(K[f"{i:02d}"]["puan"]) for i in range(1,16)]
    print("=====", s.upper()); print(subprocess.run(["/root/is/venv/bin/python","/root/is/dn/kpuan.py",ad,s,*P],capture_output=True,text=True).stdout)
    for n, k in sorted(A[ad+s].items(), key=lambda q: q[1]):
        if k.startswith("yeni"):
            print(f"-- {k} {K[n]['puan']}"); [print(f"   {q['bedel']}  {q['yer']}: {q['kusur']} -> {q['duzeltme']}") for q in K[n]["kusurlar"]]
    print("ORTAK", *r["ortak_sorunlar"], sep="\n  * "); print("GÜÇLÜ", *r["guclu_yanlar"], sep="\n  + ")
