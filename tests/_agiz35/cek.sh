#!/usr/bin/env bash
# G35 kayıpsız çekim. Kullanım: GODOT=... PROJ=<proje kökü> [COZ=1920x1080] [KIP=oyun|yakin] tests/_agiz35/cek.sh <çıktı kökü> <ad...>
# Çıktı: <kök>/<ad>_<kip>_<yükseklik>/ (kare_<kip>_<no>.png, olcu_<kip>.csv). Adlar aşağıdaki LISTE'den.
KOK="$(realpath -m "${1:?çıktı kökü}")"; shift
cd "${PROJ:-$(dirname "$0")/../..}" || exit 2
GODOT="${GODOT:-godot}"; COZ="${COZ:-1920x1080}"; KIP="${KIP:-oyun}"
LISTE=(
	"hikmet 3 SPK_HIKMET D3_H_22 0.35"
	"nihat 10a SPK_NIHAT D10A_N_FORM_3 0.35"
	"nihat3 3 SPK_NIHAT D3_N_20 0.35"
	"fatih 43o SPK_FATIH D43O_F_DARK_B 0.45"
	"fatih12 12 SPK_FATIH D12_F_01 0.36 2.36"
	"tolga 10a SPK_TOLGA D1P_T_10 0.35"
	"tolga14 14 SPK_TOLGA D14_T_W1 0.35"
	"theodoros 23 SPK_THEODOROS D23_TH_01 0.35"
	"imparator 12b SPK_EMPEROR D12B_K_COUNT2 0.31"
	"giustiniani 26 SPK_GIUST D26_G_01 0.3"
	"mufide 3 SPK_MUFIDE D3_M_07 0.35"
	"riza 3 SPK_RIZA D3_R_11 0.35"
	"kadri 4 SPK_KADRI D4A_K_DISHES 0.35"
	"zaganos 43o SPK_ZAGANOS D43O_Z_VIEW1 0.35"
	"halil 25 SPK_HALIL D25_H_1 0.35"
	"gurani 12 SPK_GURANI D17E_G_01 0.35"
	"sehzade 12 SPK_SEHZADE D17E_M_01 0.35"
	"niko 24 SPK_NIKO D24_NK_01 0.35"
	"hasan 2 SPK_HASAN D2_HA_11 0.35"
	"huseyin 4 SPK_HUSEYIN D4A_HU_STOP 0.35"
	"urban 10b SPK_URBAN D10B_U_CAST_OK 0.35"
)
for satir in "${LISTE[@]}"; do
	read -r ad bolum spk an t0 t0o <<< "$satir"
	# altıncı sütun: oyuncu çekiminin şerit başı (Fatih bölüm 12: replik 1,07 sn'ye dek kamera dönerken akıyor, yüz görünmüyor)
	[ "$KIP" = oyun ] && [ -n "$t0o" ] && t0=$t0o
	[[ " $* " == *" $ad "* ]] || continue
	d="$KOK/${ad}_${KIP}_${COZ#*x}"; mkdir -p "$d"; rm -f "$d"/kare_*.png
	b=$(date +%s)
	timeout "${SURE:-3000}" xvfb-run -a -s "-screen 0 ${COZ}x24" "$GODOT" --path . --rendering-driver opengl3 --resolution "$COZ" \
		--write-movie "$d/ham.avi" --fixed-fps 30 res://tests/_agiz35/cek.tscn -- --bolum="$bolum" --spk="$spk" --anahtar="$an" \
		--kip="$KIP" --cikti="$d" --bekle=4 --t0="$t0" --tam_kare=100000 --uc_kapali > "$d/cek.log" 2>&1
	echo "CEK35 $ad $KIP $COZ rc=$? sn=$(( $(date +%s) - b )) kare=$(ls "$d" | grep -c '^kare_') $(grep -cE 'SCRIPT ERROR' "$d/cek.log") hata"
	rm -f "$d/ham.avi"
done
