#!/bin/bash
# kos.sh <günlük> args… : başsız önizleme
S=/tmp/claude-0/s/977169568003/scratchpad; L=$1; shift
SURE=${SURE:-300} $S/g.sh is_d $L is_d res://tests/_ist/isd_on.tscn -- "$@"; grep "ERROR\|^ON\|CIKIS\|   at: \|Error" $S/log/$L.txt | grep -v "RID\|leaked\|environment_set\|~Dependency\|clear (core\|Paged\|resources still\|ObjectDB" | cut -c1-260 | head -${N:-60}
