#!/bin/bash
# Ekransız Godot koşusu, iki yuvalı kilitle (16 GB'ta çekim sunucusunun yanında en çok iki dünya açılır).
#   S=<çalışma klasörü> arac/basiz.sh [SURE=saniye] <godot değiştirgeleri…>      ör. arac/basiz.sh res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1
cd "$(dirname "$0")/../../../.."; : "${S:?}"
SURE=900; case "$1" in SURE=*) SURE="${1#SURE=}"; shift;; esac
while true; do
	for y in 1 2; do
		exec 9>"$S/veri/basiz$y.kilit"
		if flock -n 9; then exec env XDG_DATA_HOME="$S/veri2" timeout "$SURE" "${GODOT:-$S/godot/godot}" --headless --path . "$@"; fi
	done
	sleep 1
done
