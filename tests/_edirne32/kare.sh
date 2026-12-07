#!/usr/bin/env bash
# G32: 17e canlı çekimi (31 kare). Kullanım: GODOT=<godot> tests/_edirne32/kare.sh <çıktı dizini> [ek argüman]
# Ekranlı (xvfb 1600×900, opengl3); kareler c17L_edirne_legend_*.png, günlük <dizin>.log
set -u
G="${GODOT:-godot}"
out="$1"; shift
mkdir -p "$out"
timeout "${KT:-1800}" xvfb-run -a -s "-screen 0 1600x900x24" "$G" --path . --rendering-driver opengl3 --resolution 1600x900 -- \
  --chapter=17 --shots="$out" --flag=shots17:edirne_live --flag=shots_variant:edirne_legend --bag=phone,book,selfie,cube "$@" > "$out.log" 2>&1
echo "KARE bitti: $(ls "$out" | wc -l) dosya"
