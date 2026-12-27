#!/usr/bin/env bash
# G34 görsel kapı: durum × kişi videoları (Godot --write-movie 30 fps → mp4) ve 12 karelik şeritler.
# Kullanım: GODOT=... tests/_ayak34/video.sh <çıktı kökü> <etiket: once|sonra> [durum:kisi ...]
# Çıktı: <kök>/video/<etiket>_<durum>_<kisi>.mp4, <kök>/kare/serit_<etiket>_<durum>_<kisi>.jpg
set -u
GODOT="${GODOT:-godot}"
KOK="$1"; ET="$2"; shift 2
cd "$(dirname "$0")/../.."
mkdir -p "$KOK/video" "$KOK/kare"
if [ $# -gt 0 ]; then L="$*"; else
  L=""; for d in kalkis donus yavas konus tasi egim merdiven engebe; do for k in nihat fatih asker; do L="$L $d:$k"; done; done
fi
TMP="${TMPDIR:-/tmp}/g34_$ET"
mkdir -p "$TMP"
export GODOT KOK ET TMP
printf '%s\n' $L | xargs -P "${PAR:-2}" -n 1 tests/_ayak34/video_bir.sh
