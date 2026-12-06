#!/usr/bin/env bash
# G31/G31b kanıt kareleri (pencereli, Xvfb): ifade sayfaları (önemli 20 + bütün kadro montajı) ve oyun içi konuşma dizileri.
# Kullanım: GODOT=... tests/_yuz31/kanit.sh [cikti=docs/_kanit_yuz31b/kare]   (DÜZELTME 16: kök parametre)
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
OUT="$(realpath -m "${1:-docs/_kanit_yuz31b/kare}")"
# önemli 20 (G31b: Giustiniani/Niko/Tolga nötr yüzlü yeni modelleriyle — eşleme YENISI)
ONEMLI="tolga2,hikmet,nihat,fatih,giustiniani2,imparator,hasan,halil,zaganos,notaras,niko2,biz_kadin,yakovos,theodoros,kadri,tellal,huseyin,grant,karaca_bey,cavus"
xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --resolution 256x256 res://tests/_yuz31/ifade_sayfa.tscn -- \
  --model="$ONEMLI" --cikti="$OUT/ifade/onemli20" --montaj=onemli20 2>&1 | grep -E "IFADESAYFA|SCRIPT ERROR" | tail -3
xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --resolution 256x256 res://tests/_yuz31/ifade_sayfa.tscn -- \
  --cikti="$OUT/ifade/hepsi" --montaj=hepsi 2>&1 | grep -E "IFADESAYFA|SCRIPT ERROR" | tail -3
xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --resolution 480x480 res://tests/_yuz31/konusma.tscn -- \
  --cikti="$OUT/konusma" 2>&1 | grep -E "YUZKONUS|SCRIPT ERROR"
