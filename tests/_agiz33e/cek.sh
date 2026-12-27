#!/usr/bin/env bash
# G33d (tests/_agiz33d/cek.gd: kurulum beklemesi hızlı) G33c (G33b cek.sh; yakın planda engelsiz açı, arayüz gizli) oyun içi konuşma videoları (Xvfb, opengl3, --write-movie 30 kare/sn, sesli). Her çekim: AVI → mp4 (yalnız
# replik bölümü: BAS..SON kareleri, yakın ve oyun kamerası ayrı dosya) + kare ölçüsü CSV.
# Kullanım: GODOT=... tests/_agiz33e/cek.sh <çıktı kökü> [ad...]
#   ad: nihat fatih hikmet imparator tolga theodoros fatih12 giustiniani figuran
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
KOK="$(realpath -m "${1:?çıktı kökü}")"
shift
LISTE=(
	"nihat 10a SPK_NIHAT D10A_N_FORM_3"
	"fatih 43o SPK_FATIH D43O_F_DARK_B"
	"hikmet 3 SPK_HIKMET D3_H_22"
	"imparator 12b SPK_EMPEROR D12B_K_COUNT2"
	"tolga 10a SPK_TOLGA D1P_T_10"
	"theodoros 23 SPK_THEODOROS D23_TH_01"
	"theodoros10a 10a SPK_THEODOROS D10A_TH_03"
	"fatih10a 10a SPK_FATIH D10A_F_2"
	"fatih12 12 SPK_FATIH D12_F_01"
	"giustiniani 26 SPK_GIUST D26_G_01"
	"figuran 12 - -"
)
mkdir -p "$KOK/ham" "$KOK/video"
for satir in "${LISTE[@]}"; do
	read -r ad bolum spk anahtar <<< "$satir"
	if [ "$#" -gt 0 ] && [[ ! " $* " == *" $ad "* ]]; then
		continue
	fi
	ek=(--spk="$spk" --anahtar="$anahtar")
	# KIP=yakin: yalnız yakın plan (12b oyun kamerası yazılım çiziciyle saatlerce sürüyor)
	[ -n "${KIP:-}" ] && ek+=(--kip="$KIP")
	if [ "$ad" = "figuran" ]; then
		ek=(--figuran=3)
	fi
	timeout 4000 xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1280x720 \
		--write-movie "$KOK/ham/$ad.avi" --fixed-fps 30 res://tests/_agiz33e/cek.tscn -- --bolum="$bolum" "${ek[@]}" \
		--cikti="$KOK/ham/$ad" --bekle=4 > "$KOK/ham/$ad.log" 2>&1
	grep -E "AGIZ33|SCRIPT ERROR" "$KOK/ham/$ad.log"
	# kesim: BAS..SON (kare numarası Engine.get_frames_drawn; film karesi = o sayı − 1)
	grep -E "AGIZ33 BAS" "$KOK/ham/$ad.log" | while read -r _ _ kip kare _; do
		k=${kip#kip=}; b=${kare#kare=}
		s=$(grep -E "AGIZ33 SON kip=$k " "$KOK/ham/$ad.log" | sed -E 's/.*kare=([0-9]+).*/\1/')
		[ -z "$s" ] && continue
		echo "$b" > "$KOK/ham/${ad}_${k}.bas"
		ffmpeg -v error -y -i "$KOK/ham/$ad.avi" -vf "trim=start_frame=$((b - 1)):end_frame=$((s - 1)),setpts=PTS-STARTPTS" \
			-af "atrim=start=$(echo "($b - 1) / 30" | bc -l):end=$(echo "($s - 1) / 30" | bc -l),asetpts=PTS-STARTPTS" \
			-c:v libx264 -pix_fmt yuv420p -crf 20 -c:a aac -b:a 128k "$KOK/video/${ad}_${k}.mp4" < /dev/null
		echo "VIDEO $KOK/video/${ad}_${k}.mp4"
	done
	# G33d: video çıkmadıysa ham AVI silinmez (elle kesim için)
	ls "$KOK/video/${ad}_"*.mp4 > /dev/null 2>&1 && rm -f "$KOK/ham/$ad.avi"
done
