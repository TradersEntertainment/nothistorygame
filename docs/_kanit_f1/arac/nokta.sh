#!/bin/bash
# nokta.sh <bölüm> "x,z,r;…" : ekransız
cd /home/user/nothistorygame; BOLUM=$1 NOKTA="$2" ISIN=3 timeout 110 godot --headless --path . res://tests/_cevre/ordugah_kare.tscn 2>&1 | grep -a "^NOKTA\|^  \[\|SCRIPT ERROR\|Parse Error" | cut -c1-210
