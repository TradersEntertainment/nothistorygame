#!/bin/bash
# tk.sh AGAC XDG CIKTI BOLUM VARYANT KARE [ek...]
G=/tmp/claude-0/s/759067349743/scratchpad/godot/godot
a=$1; x=$2; c=$3; b=$4; v=$5; k=$6; shift 6
echo "yuk once: $(uptime | sed 's/.*average: //')" > $c.yuk
XDG_DATA_HOME=$x timeout ${SURE:-400} $G --headless --fixed-fps 60 --path $a res://tests/_hiz44/takilma.tscn -- --chapter=$b --autotest$v --tk=$c.csv --tkkare=$k "$@" > $c.log 2>&1
echo "yuk sonra: $(uptime | sed 's/.*average: //') cikis=$?" >> $c.yuk
