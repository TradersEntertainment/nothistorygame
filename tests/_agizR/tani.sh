#!/usr/bin/env bash
# agizR TANI: oyun kamerası uzaklığında statik poz kareleri, denemeler arası malzeme tekdüzesi / ortam değişikliği
# (tests/_agizR/tani.gd). Kullanım: GODOT=... [COZ=1920x1080] [UZAK=2.4] [DONDUR=1] tests/_agizR/tani.sh <çıktı> <bölüm> <SPK> "<pozlar>" "<denemeler>"
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
COZ="${COZ:-1920x1080}"
C="$(realpath -m "${1:?çıktı}")"; B="${2:?bölüm}"; S="${3:?spk}"; P="${4:-ACIK;ORTA;KAPALI}"; D="${5:-t0:}"
mkdir -p "$C"
timeout 1500 xvfb-run -a -s "-screen 0 ${COZ}x24" "$GODOT" --path . --rendering-driver opengl3 --resolution "$COZ" \
	res://tests/_agizR/tani.tscn -- --bolum="$B" --spk="$S" --cikti="$C" --uzak="${UZAK:-2.4}" --dondur="${DONDUR:-0}" --pozlar="$P" --denemeler="$D" > "$C.log" 2>&1
grep -E "TANI|SCRIPT ERROR|SHADER ERROR" "$C.log"
