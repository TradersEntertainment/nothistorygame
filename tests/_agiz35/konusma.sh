#!/usr/bin/env bash
# G35 2. tur: tam cümlenin sesli videosu (önce/sonra yan yana, yakın plan). İki adım:
#   konusma.sh cek <proje kökü> <çıktı kökü> <ad>            tam cümle karesi (GODOT, COZ=1280x720), cek.tscn ile aynı çekim
#   konusma.sh bir <önce kökü> <sonra kökü> <ad> <çıktı.mp4> birleştir: H.264 CRF 14 yuv444p + oyunun kendi Türkçe sesi
set -e
R="$(cd "$(dirname "$0")/../.." && pwd)"; is="$1"; shift
case "$is" in cek) ad="$3";; bir) ad="$3";; *) sed -n 2,5p "$0"; exit 2;; esac
case "$ad" in
	hikmet) bolum=3; spk=SPK_HIKMET; an=D3_H_22;;
	nihat) bolum=10a; spk=SPK_NIHAT; an=D10A_N_FORM_3;;
	fatih) bolum=43o; spk=SPK_FATIH; an=D43O_F_DARK_B;;
	giustiniani) bolum=26; spk=SPK_GIUST; an=D26_G_01;;
esac
ses="$R/assets/audio/voice/tr/$an.mp3"
sn=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$ses")
if [ "$is" = cek ]; then
	d="$(realpath -m "$2")/${ad}_tam"; mkdir -p "$d"; rm -f "$d"/kare_*.png; COZ="${COZ:-1280x720}"
	cd "$1"
	timeout 3000 xvfb-run -a -s "-screen 0 ${COZ}x24" "$GODOT" --path . --rendering-driver opengl3 --resolution "$COZ" \
		--write-movie "$d/ham.avi" --fixed-fps 30 res://tests/_agiz35/cek.tscn -- --bolum="$bolum" --spk="$spk" --anahtar="$an" \
		--kip=yakin --cikti="$d" --bekle=4 --t0=0.1 --pencere="$(awk "BEGIN{p=$sn+0.15; print (p>4.2)?4.2:p}")" --tam_kare=100000 --uc_kapali > "$d/cek.log" 2>&1 || true
	rm -f "$d/ham.avi"; echo "KONUSMA cek $ad kare=$(ls "$d" | grep -c '^kare_') hata=$(grep -c 'SCRIPT ERROR' "$d/cek.log")"
else
	"${PY:-python3}" "$R/tests/_agiz35/konusma.py" "$1/${ad}_tam" "$2/${ad}_tam" "$ses" "$4"
fi
