#!/usr/bin/env python3
# cek.py <çıkış> <kameralar> [json ek] : canlı sahneye komut verir, bitmesini bekler
import sys,json,time,os
out,kam=sys.argv[1],sys.argv[2].split(","); ek=json.loads(sys.argv[3]) if len(sys.argv)>3 else {}
L="/root/is/canli/log"; b=os.path.getsize(L); j={"out":out,"kam":kam,"kod":True,**ek}; open("/root/is/canli/k.tmp","w").write(json.dumps(j)); os.rename("/root/is/canli/k.tmp","/root/is/canli/komut.json"); t=time.time()
while time.time()-t<float(os.environ.get("SURE","110")):
    s=open(L,errors="ignore").read()[b:]
    if "KOMUT BITTI "+out in s or "SCRIPT ERROR" in s: break
    time.sleep(0.4)
print(*[q for q in s.splitlines() if any(w in q for w in ("KARE","rror","SHADER"))][:14],sep="\n"); print("sn",round(time.time()-t,1))
