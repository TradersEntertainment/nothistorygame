#!/bin/bash
# Ekranli tek Godot: butun S3 yardimcilari ayni kilidi kullanir (yazilim cizicisi, 15 GB bellek).
#   GODOT=... kos.sh [-s res://sahne.tscn] arg=deger ...     varsayilan sahne: kare.tscn
D="$(cd "$(dirname "$0")/../../../.." && pwd)"
SAHNE=res://docs/_kanit_semt/s3/arac/kare.tscn
if [ "$1" = "-s" ]; then SAHNE="$2"; shift 2; fi
exec flock "${KILIT:-/tmp/s3_ekran.kilit}" timeout "${SURE:-5400}" xvfb-run -a -s "-screen 0 1920x1080x24" "${GODOT:-godot}" --path "$D" --rendering-driver opengl3 --audio-driver Dummy --resolution "${COZ:-1920x1080}" "$SAHNE" -- "$@"
