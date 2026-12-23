#!/bin/bash
# Çekim isteği: VERI=… arac/iste.sh out=/yol sec=petrion[,…] [kare=g1,t60] [isik=gunduz,gece] [kamera=json] [grup=v2|39o|…] [boy=960x540|1920x1080] [aday=1] [taze=1] [bayrak="--semt=hepsi --semt-arsa=1"]
# Biter bitmez kare ve hata satırlarını yazar. taze=1: dünya baştan açılır (yer_*, profil_* ya da oyun kodu değiştiyse). bayrak="--semt=0": bugünkü hâl.
KOK="$(cd "$(dirname "$0")/../../../.." && pwd)"; Q="${VERI:?}/kuyruk"; mkdir -p "$Q"
ID="$(date +%s%N)"
python3 - "$Q" "$ID" "$KOK" "$@" <<'PY'
import json, os, sys
Q, ID, KOK = sys.argv[1:4]
q = {"id": ID, "grup": "v2", "bayrak": "--semt=hepsi --semt-arsa=1", "kamera": KOK + "/docs/_kanit_semt/s2/kamera.json", "sec": "", "kare": "", "isik": "gunduz", "boy": "960x540", "out": Q}
for s in sys.argv[4:]:
    a, b = s.split("=", 1); q[a] = b == "1" if a in ("aday", "taze") else b
q["out"] = os.path.abspath(q["out"]); q["kamera"] = os.path.abspath(q["kamera"]); q["anahtar"] = (q["grup"] + q["bayrak"]).replace(" ", "")
json.load(open(q["kamera"]))
open(f"{Q}/{ID}.yaz", "w").write(json.dumps(q)); os.rename(f"{Q}/{ID}.yaz", f"{Q}/{ID}.json")
PY
[ -e "$Q/$ID.json" ] || exit 1
for i in $(seq 1 "${SURE:-1500}"); do
	[ -e "$Q/$ID.json.bitti" ] && break
	[ -e "$Q/$ID.json.hata" ] && { echo "HATA: Godot kapandı"; break; }
	sleep 1
done
[ -e "$Q/$ID.json" ] && echo "HÂLÂ SIRADA ($ID)"
awk -v b="CEK ISTEK $ID" -v s="CEK ISTEK BITTI $ID" '$0==b{y=1} y{print} $0==s{exit}' "$Q/gunluk.txt" | grep "^CEK\|^S2\|SEMT\|SCRIPT ERROR\|SHADER ERROR\|Parse Error\|^   at: .*semt" | cut -c1-230 | head -60
