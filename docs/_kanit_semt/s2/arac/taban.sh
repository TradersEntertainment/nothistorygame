#!/bin/bash
# Bağlayıcı sınama satırları. GODOT=… VERI=… arac/taban.sh KLASÖR [küme: ist|sehir|bolum]   (küme içi üç koşu yan yana; her küme ayrı koşulabilir)
set -u; cd "$(dirname "$0")/../../../.."; O="$1"; K="${2:-ist}"; mkdir -p "$O"; export XDG_DATA_HOME="${VERI:?}"
t() { local ad="$1"; shift; local t0=$SECONDS; timeout 1200 "${GODOT:?}" --headless --path . "$@" > "$O/$ad.txt" 2>&1; echo "$ad rc=$? sure=$((SECONDS-t0))" >> "$O/_sure_$K.txt"; }
I=res://tests/_ist
case "$K" in
ist) L=("ist3dcarp $I/ist3d_carp.tscn" "ist3dyuz $I/ist3d_yuz.tscn" "ist3dkapsam $I/ist3d_kapsam.tscn" "sursozlesme $I/sur_sozlesme.tscn" "suroyun $I/sur_oyun_denetim.tscn" "walkthru $I/sur_oyun_yuru.tscn"
	"halicsonda $I/tasima11_halic_sonda.tscn" "marmarasonda $I/tur14_marmara_sonda.tscn" "esyatest $I/esya_fizik.tscn" "havada $I/havada_denetim.tscn" "birlik $I/birlik_denetim.tscn" "cati_hareket $I/cati_hareket.tscn");;
sehir) L=("parse res://tests/parse_check.tscn" "cati_sehir $I/cati_sehir.tscn -- --is=bot" "sur23_karma $I/sur23_karma.tscn" "tur15_karma $I/tur15_karma.tscn" "sur23_rng $I/sur23_rng.tscn" "city_check res://tests/city_check.tscn"
	"walk_check res://tests/walk_check.tscn" "flight_check res://tests/flight_check.tscn");;
bolum) L=(); for b in 39o 38o 4=chain 17 19 19o 29 29o 30 30o 18 2 17o 10g 13 27 31o 7 11; do v=""; [[ $b == *=* ]] && v="=${b#*=}"; L+=("b${b%%=*} --max-fps 20 -- --chapter=${b%%=*} --autotest$v"); done;;
esac
for s in "${L[@]}"; do set -- $s; t "$@" & while [ "$(jobs -r | wc -l)" -ge "${PAR:-3}" ]; do wait -n; done; done; wait; echo BITTI >> "$O/_sure_$K.txt"
