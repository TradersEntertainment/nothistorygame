#!/bin/bash
# olcb.sh kit "sen:kare ..." : çağrı dökümü özeti (BETIK payı ve en pahalı motor çağrıları)
S=/tmp/claude-0/s/759067349743/scratchpad; cd ${KOKU:-/home/user/hiz_c}
for x in $2; do sen=${x%:*}; GDERI_HIZ_KIT=$1 timeout 100 $S/godot/godot --headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- sen=$sen n=8 kare=${x#*:} isin=5 > $S/olcb_$sen.txt 2>&1 & done; wait
python3 - $2 <<'P'
import re,sys
S="/tmp/claude-0/s/759067349743/scratchpad/"
for x in sys.argv[1:]:
    sen,k=x.split(":"); k=int(k)*8
    t=open(S+"olcb_%s.txt"%sen,errors="replace").read()
    son=t[t.rindex("HIZOLC toplam"):]
    top=float(re.search(r"=([\d.]+)",son)[1])
    l=[(float(a),b,int(n)) for a,b,n in re.findall(r"HIZOLC ([\d.]+) BETIK (\S+) n=(\d+)",son)]
    m=[(float(a),b,int(n)) for a,b,n in re.findall(r"HIZOLC ([\d.]+) (?!BETIK)(\S+) n=(\d+)",son)]
    print(sen,"toplam %.0f Mdöngü, kişi-kare başına %.0f bin döngü"%(top,top*1e3/k),"BETIK payı %.0f%%"%(100*sum(x[0] for x in l)/top))
    print("  B "," ".join("%s:%.1f%%/%.2f"%(b,100*a/top,n/k) for a,b,n in l[:28]))
    print("  M "," ".join("%s:%.1f%%/%.1f"%(b,100*a/top,n/k) for a,b,n in m[:14]))
P
