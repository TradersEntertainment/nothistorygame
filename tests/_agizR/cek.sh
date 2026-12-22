#!/usr/bin/env bash
# agizR: tests/_agizO/cek.sh kopyası; LISTE'ye nihat ve tolga için YÜZÜ GÖRÜNEN yeni replikler (nihat3: 3 D3_N_20, tolga14: 14
# D14_T_W1; konuşan bölümde o an sahnede değil → cek.gd oyuncunun önüne yüzü kameraya dönük kurar; 10a'da bölümün kendi
# Nihat'ı/Tolga'sı görevliye dönüyordu). (nihat12: 12 D12_N_01 m58b'de oyun kamerasında Nihat görünmedi → elendi.) agizO: tests/_agiz33e/cek.sh kopyası — OYUNCUNUN GÖRDÜĞÜ çözünürlükte (varsayılan 1920×1080; pencere ve Xvfb ekranı aynı boy)
# oyun içi konuşma videoları. Farklar: ÇÖZ (ör. 1920x1080, 2560x1440) pencere + Xvfb; PROJ (çekilecek proje kökü; ÖNCE için
# m58b, yalnız koşulur, yazılmaz); SAHNE (varsayılan res://tests/_agizO/cek.tscn: CSV'ye yüz kutusu sütunları; m58b'de bu sahne
# yok → res://tests/_agiz33e/cek.tscn); KIP (varsayılan oyun). Çıktı yapısı cek.sh ile aynı (ham/, video/).
# Kullanım: GODOT=... [PROJ=...] [ÇÖZ=...] [SAHNE=...] [KIP=oyun] tests/_agizO/cek.sh <çıktı kökü> [ad...]
cd "${PROJ:-$(dirname "$0")/../..}" || exit 2
GODOT="${GODOT:-godot}"
COZ="${COZ:-1920x1080}"
SAHNE="${SAHNE:-res://tests/_agizO/cek.tscn}"
KIP="${KIP-oyun}"
# agizR tur 3: TAM_KARE=<n> (SAHNE=res://tests/_agizR/cek_hizli.tscn ile): BAS öncesi kareler düşük 3B çözünürlükte
# UC_KAPALI=1 (yalnız TAM_KARE ile): BAS öncesi karelerde 3B hiç çizilmez (26 gibi büyük sahnede ¼ ölçek yetmedi);
# SURE: Godot zaman aşımı (sn, varsayılan 5400)
# AVI_DIZIN: ham AVI'nin dizini (disk dolu: ör. /dev/shm/...; varsayılan <kök>/ham)
KOK="$(realpath -m "${1:?çıktı kökü}")"
shift
LISTE=(
	"nihat 10a SPK_NIHAT D10A_N_FORM_3"
	"fatih 43o SPK_FATIH D43O_F_DARK_B"
	"hikmet 3 SPK_HIKMET D3_H_22"
	"imparator 12b SPK_EMPEROR D12B_K_COUNT2"
	"tolga 10a SPK_TOLGA D1P_T_10"
	"theodoros 23 SPK_THEODOROS D23_TH_01"
	"fatih12 12 SPK_FATIH D12_F_01"
	"giustiniani 26 SPK_GIUST D26_G_01"
	"nihat3 3 SPK_NIHAT D3_N_20"
	"tolga14 14 SPK_TOLGA D14_T_W1"
)
mkdir -p "$KOK/ham" "$KOK/video"
AVID="${AVI_DIZIN:-$KOK/ham}"
mkdir -p "$AVID"
echo "CEKO proj=$(pwd) coz=$COZ sahne=$SAHNE kip=$KIP"
for satir in "${LISTE[@]}"; do
	read -r ad bolum spk anahtar <<< "$satir"
	if [ "$#" -gt 0 ] && [[ ! " $* " == *" $ad "* ]]; then
		continue
	fi
	ek=(--spk="$spk" --anahtar="$anahtar")
	[ -n "$KIP" ] && ek+=(--kip="$KIP")
	echo "CEKO bas $ad $(date +%T)"
	timeout "${SURE:-5400}" xvfb-run -a -s "-screen 0 ${COZ}x24" "$GODOT" --path . --rendering-driver opengl3 --resolution "$COZ" \
		--write-movie "$AVID/$ad.avi" --fixed-fps 30 "$SAHNE" -- --bolum="$bolum" "${ek[@]}" \
		--cikti="$KOK/ham/$ad" --bekle=4 ${TAM_KARE:+--tam_kare=$TAM_KARE} ${UC_KAPALI:+--uc_kapali} > "$KOK/ham/$ad.log" 2>&1
	echo "CEKO rc $ad $? $(date +%T)"
	grep -E "AGIZ33|SCRIPT ERROR" "$KOK/ham/$ad.log"
	grep -E "AGIZ33 BAS" "$KOK/ham/$ad.log" | while read -r _ _ kip kare _; do
		k=${kip#kip=}; b=${kare#kare=}
		s=$(grep -E "AGIZ33 SON kip=$k " "$KOK/ham/$ad.log" | sed -E 's/.*kare=([0-9]+).*/\1/')
		[ -z "$s" ] && continue
		echo "$b" > "$KOK/ham/${ad}_${k}.bas"
		# kayıpsıza yakın (crf 12): şerit gerçek pikselleri büyütür
		ffmpeg -v error -y -i "$AVID/$ad.avi" -vf "trim=start_frame=$((b - 1)):end_frame=$((s - 1)),setpts=PTS-STARTPTS" \
			-af "atrim=start=$(echo "($b - 1) / 30" | bc -l):end=$(echo "($s - 1) / 30" | bc -l),asetpts=PTS-STARTPTS" \
			-c:v libx264 -pix_fmt yuv444p -crf 12 -c:a aac -b:a 128k "$KOK/video/${ad}_${k}.mp4" < /dev/null
		echo "VIDEO $KOK/video/${ad}_${k}.mp4"
	done
	ls "$KOK/video/${ad}_"*.mp4 > /dev/null 2>&1 && rm -f "$AVID/$ad.avi"
done
