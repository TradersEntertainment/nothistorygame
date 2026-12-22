#!/usr/bin/env bash
# G33h: oyun içi statik poz kareleri (tests/_agiz33g/poz.tscn) — yakın kamera, 14° (aci 0,25) ya da verilen açı.
# Kullanım: GODOT=... tests/_agiz33h/poz.sh <çıktı dizini> <bölüm> <SPK> [aci=0.25] [pozlar]
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
C="$(realpath -m "${1:?çıktı}")"; B="${2:?bölüm}"; S="${3:?spk}"; A="${4:-0.25}"
P="${5:-ACIK;GENIS_E;GENIS_I;YUVARLAK_O;YUVARLAK_U;ORTA;DIS;KAPALI}"
mkdir -p "$C"
timeout 900 xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1280x720 \
	res://tests/_agiz33h/poz.tscn -- --bolum="$B" --spk="$S" --cikti="$C" --aci="$A" --pozlar="$P" ${HATA:+--hata=$HATA} > "$C.log" 2>&1
grep -E "AGIZ33G|SCRIPT ERROR|SHADER ERROR" "$C.log"
