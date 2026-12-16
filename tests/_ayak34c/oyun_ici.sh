#!/usr/bin/env bash
# G34c oyun içi şeritler (tests/_ayak34/sokak_video.sh): 13 şehir figüranı, 10a ordugâhta yürüyen Nihat ve asker, 8y,
# 26 kalabalık, 26'da basamak/moloz kenarı çıkan kişi (GAyak.merdiven). Kullanım: GODOT=... oyun_ici.sh <proje> <kök> <etiket>
set -u
P="$1"; KOK="$2"; ET="$3"
isle() { # <ad> <bölüm> [ek argüman]
  ad="$1"; b="$2"; shift 2
  mkdir -p "$KOK/$ad"
  TMPDIR="${TMPDIR:-/tmp}/oi_${ET}_$ad" N=1 T=4 bash "$P/tests/_ayak34/sokak_video.sh" "$KOK/$ad" "$ET" "$b" "$@" > "$KOK/$ad/${ET}_log.txt" 2>&1
}
isle sehir13 13 &
isle ordugah10a_nihat 10a --sokak-ad=nihat &
wait
isle ordugah10a_asker 10a --sokak-ad=asker &
isle sokak8y 8y &
wait
isle kalabalik26 26 &
isle basamak26 26 --sokak-merdiven &
wait
