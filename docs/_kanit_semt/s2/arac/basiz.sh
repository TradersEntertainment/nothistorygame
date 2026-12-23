#!/bin/bash
# Ekransız Godot koşusu, iki yuvalı kilitle (16 GB'ta çekim sunucusunun yanında en çok iki dünya açılır).
#   S=<çalışma klasörü> arac/basiz.sh [SURE=saniye] <godot değiştirgeleri…>      ör. arac/basiz.sh res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1
cd "$(dirname "$0")/../../../.."; : "${S:?}"
SURE=900; case "$1" in SURE=*) SURE="${1#SURE=}"; shift;; esac
while true; do
	for y in 1 2; do
		exec 9>"$S/veri/basiz$y.kilit"
		if flock -n 9; then
			XDG_DATA_HOME="$S/veri2" timeout "$SURE" "${GODOT:-$S/godot/godot}" --headless --path . "$@" & P=$!
			# betik hatasıyla yarıda kalan sınama kapanmaz, boş döner: 45 sn boyunca işlemcinin %6'inden azını kullanan koşu biter (çıkış 9)
			eski=0; bos=0
			while kill -0 $P 2>/dev/null; do
				sleep 3; C=$(pgrep -P $P | head -1); [ -n "$C" ] || continue
				T=$(awk '{print $14+$15}' /proc/$C/stat 2>/dev/null) || continue
				if [ $((T - eski)) -lt 18 ]; then bos=$((bos + 1)); else bos=0; fi; eski=$T
				if [ $bos -ge 15 ]; then echo "BASIZ: koşu boşta kaldı, kapatıldı (betik hatası?)" >&2; kill $P; exit 9; fi
			done
			wait $P; exit $?
		fi
	done
	sleep 1
done
