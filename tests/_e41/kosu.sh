#!/usr/bin/env bash
# E41 kare koşusu (tek bölüm, tek çeşit). Oyun koduna dokunmaz; sarmalayıcı sahne tests/_e41/kosu.tscn.
# Kullanım: tests/_e41/kosu.sh <bölüm> [çeşit|-] [ek bağımsız değişkenler...]
#   PACE=1        gerçek hız (süre payı bu koşulardan ölçülür)
#   E41_SN=4      kare aralığı (sn)
#   E41_KOK       çıktı kökü (varsayılan /root/e41/kare)
#   SINIR=900     koşu sınırı (sn)
set -u
GODOT="${GODOT:-/root/e41/godot/Godot_v4.4.1-stable_linux.x86_64}"
cd "$(dirname "$0")/../.."
B="$1"; V="${2:--}"; shift; [ $# -gt 0 ] && shift
KOK="${E41_KOK:-/root/e41/kare}"
AD="$B"; A="--autotest"
[ "$V" != "-" ] && { AD="${B}_$V"; A="--autotest=$V"; }
[ -n "${PACE:-}" ] && AD="${AD}@p"
export E41_DIR="$KOK/$AD"
export E41_ISIN="${E41_ISIN:-0}"
mkdir -p "$E41_DIR"
t0=$(date +%s)
timeout "${SINIR:-900}" xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --path . --fixed-fps "${FPS:-12}" \
	--rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 res://tests/_e41/kosu.tscn -- \
	--chapter="$B" $A "$@" > "$E41_DIR/cikti.txt" 2>&1
rc=$?
t1=$(date +%s)
n=$(ls "$E41_DIR" | grep -c "^t.*jpg")
p=0; grep -q "AUTOTEST PASS" "$E41_DIR/cikti.txt" && p=1
echo "E41 $AD sure=$((t1 - t0)) kare=$n pass=$p rc=$rc script_error=$(grep -c "SCRIPT ERROR" "$E41_DIR/cikti.txt")"
