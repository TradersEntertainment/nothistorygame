#!/usr/bin/env bash
# G29 başarım ayarı: ev_kare (vekil kip) farklı ayarlarla; çıktı docs/_kanit_ev29/basarim/<etiket>.txt
# Kullanım: GODOT=... tests/_ev29/ayar_kosu.sh etiket "ORTAM=deger ..."
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
ET="$1"
mkdir -p docs/_kanit_ev29/basarim docs/_kanit_ev29/kare/ayar
env $2 timeout 1500 xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1600x900 \
  res://tests/_ev29/ev_kare.tscn -- --out=docs/_kanit_ev29/kare/ayar --onek="${ET}_" > "docs/_kanit_ev29/basarim/$ET.log" 2>&1
grep -E "^EV29|SCRIPT ERROR" "docs/_kanit_ev29/basarim/$ET.log" > "docs/_kanit_ev29/basarim/$ET.txt"
grep EV29KARE "docs/_kanit_ev29/basarim/$ET.txt"
