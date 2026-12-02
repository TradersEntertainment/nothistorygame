#!/usr/bin/env bash
# G31 kanıt kareleri (pencereli, Xvfb): ifade sayfaları (önemli 20 + bütün kadro montajı) ve oyun içi konuşma dizileri.
# Kullanım: GODOT=... tests/_yuz31/kanit.sh [cikti=docs/_kanit_yuz31/kare]
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
OUT="$(realpath -m "${1:-docs/_kanit_yuz31/kare}")"
ONEMLI="tolga,hikmet,nihat,fatih,giustiniani,imparator,hasan,halil,zaganos,notaras,niko,biz_kadin,yakovos,theodoros,kadri,tellal,huseyin,grant,karaca_bey,cavus"
xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --resolution 256x256 res://tests/_yuz31/ifade_sayfa.tscn -- \
  --model="$ONEMLI" --cikti="$OUT/ifade/onemli20" --montaj=onemli20 2>&1 | grep -E "IFADESAYFA|SCRIPT ERROR" | tail -3
xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --resolution 256x256 res://tests/_yuz31/ifade_sayfa.tscn -- \
  --cikti="$OUT/ifade/hepsi" --montaj=hepsi 2>&1 | grep -E "IFADESAYFA|SCRIPT ERROR" | tail -3
xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --resolution 480x480 res://tests/_yuz31/konusma.tscn -- \
  --cikti="$OUT/konusma" 2>&1 | grep -E "YUZKONUS|SCRIPT ERROR"
