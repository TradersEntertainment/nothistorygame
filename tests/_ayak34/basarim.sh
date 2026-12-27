#!/usr/bin/env bash
# G34 başarım: bölüm başına betik süresi (Ayak.olc_tick: Performance.TIME_PROCESS ortalaması, 10 sn'de bir AYAKPERF) ve
# GAyak + bacak IK süresi (AYAK34PERF, 5 sn'de bir). Ekransız, hikâye kipinde 45 sn, --max-fps 30; makine boşken koşulmalı.
# Kullanım: GODOT=... tests/_ayak34/basarim.sh <çıktı dizini> <etiket> [bölüm ...]   (varsayılan 10a 13)
set -u
GODOT="${GODOT:-godot}"
OUT="$1"; ET="$2"; shift 2
cd "$(dirname "$0")/../.."
mkdir -p "$OUT"
CH="${*:-10a 13}"
for c in $CH; do
  # Hikâye kipinde 45 sn (1350 kare, 30 kare/sn): sahne oyuncuyu bekler, kişiler yerinde/yolunda; otomatik oyun bölümü
  # 10 sn'den kısa sürede bitirip ölçüm satırı basılmadan kapanıyordu
  AYAK34PERF=1 timeout 300 "$GODOT" --headless --max-fps 30 --quit-after 1350 --path . -- --chapter=$c --ayak-olc > "$OUT/${ET}_$c.log" 2>&1
  python3 - "$OUT/${ET}_$c.log" "$ET" "$c" <<'PY'
import sys, re
f, et, c = sys.argv[1:4]
pm = [float(m.group(1)) for m in re.finditer(r"AYAKPERF kare=\d+ proc_ms=([\d.]+)", open(f, errors="replace").read())]
au = [float(m.group(1)) for m in re.finditer(r"AYAK34PERF kare=\d+ proc_ms=[\d.]+ ayak_us=([\d.]+)", open(f, errors="replace").read())]
ki = [float(m.group(1)) for m in re.finditer(r"AYAK34PERF .* kisi=([\d.]+)", open(f, errors="replace").read())]
isn = [float(m.group(1)) for m in re.finditer(r"AYAK34PERF .* isin=([\d.]+)", open(f, errors="replace").read())]
avg = lambda a: sum(a) / len(a) if a else float("nan")
print("BASARIM %s bolum=%s proc_ms=%.3f (n=%d) gayak_us=%.1f kisi=%.2f isin=%.2f" % (et, c, avg(pm), len(pm), avg(au), avg(ki), avg(isn)))
PY
done
