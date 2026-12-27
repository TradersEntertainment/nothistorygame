#!/usr/bin/env bash
# G34c görsel kapı: deney sahnesi şeritleri ve videoları (G34b'nin 8 durum × 3 kişi + iniş ve yürürken dönüş), bir proje
# kopyasında (taban) ya da çalışma ağacında (sonra). Araç (tests/_ayak34/sahne.gd, video.sh) iki çekimde aynı.
# Kullanım: GODOT=... tests/_ayak34c/gorsel.sh <proje kökü> <çıktı kökü> <etiket> [durum:kisi ...]
set -u
P="$1"; KOK="$2"; ET="$3"; shift 3
if [ $# -gt 0 ]; then L="$*"; else
  L=""; for d in kalkis donus yavas konus tasi egim merdiven engebe inis yurudon; do for k in nihat fatih asker; do L="$L $d:$k"; done; done
fi
mkdir -p "$KOK"
TMPDIR="${TMPDIR:-/tmp}" PAR="${PAR:-2}" bash "$P/tests/_ayak34/video.sh" "$KOK" "$ET" $L
