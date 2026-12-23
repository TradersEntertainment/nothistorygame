#!/bin/bash
# dok.sh <bölüm> <n> [kareler] : ekransız üçgen dökümü
cd /home/user/nothistorygame; BOLUM=$1 DOKUM=$2 YALNIZ=$3 ISIN=5 timeout 110 godot --headless --path . res://tests/_cevre/ordugah_kare.tscn -- out=${S:-/tmp/f1}/dok 2>&1 | grep -a "^DOKUM\|^TUR\|^  \[\|SCRIPT ERROR\|Parse Error"
