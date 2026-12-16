#!/usr/bin/env bash
# G34d oyun içi şeritler (tests/_ayak34/sokak_video.sh): 8y sokak, 13 şehir figüranları, 26 kalabalık, 26 rampa/moloz kenarı
# (GAyak.merdiven), 43o Fatih yürüyüşü. Kullanım: GODOT=... oyun_ici.sh <proje> <kök> <etiket>
set -u
P="$1"; KOK="$2"; ET="$3"
isle() { # <ad> <bölüm> [ek argüman]
  ad="$1"; b="$2"; shift 2
  mkdir -p "$KOK/$ad"
  TMPDIR="${TMPDIR:-/tmp}/oi_${ET}_$ad" N=1 T=4 bash "$P/tests/_ayak34/sokak_video.sh" "$KOK/$ad" "$ET" "$b" "$@" > "$KOK/$ad/${ET}_log.txt" 2>&1
}
isle sokak8y 8y &
isle sehir13 13 &
wait
isle kalabalik26 26 &
isle basamak26 26 --sokak-merdiven &
wait
isle fatih43o 43o --sokak-ad=fatih
