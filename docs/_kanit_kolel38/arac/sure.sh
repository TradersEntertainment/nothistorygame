#!/bin/bash
# sure.sh <proj> <etiket> <bolum> [ENV=..]: başsız bölümde kare başına ortalama GDeri aktarım süresi (deneme kopyasında geçici satır)
S=/tmp/claude-0/s/752809200498/scratchpad; P=/root/is/p/$1; e=$2; b=$3; shift 3
cp /home/user/nothistorygame/scripts/npc/g_deri.gd $P/scripts/npc/g_deri.gd
python3 - $P/scripts/npc/g_deri.gd <<'Y'
import sys; f=sys.argv[1]; s=open(f).read()
s=s.replace("	_son_top += son_us\n	_son_say += 1\n","	_son_top += son_us\n	_son_say += 1\n	if _son_say % 600 == 0:\n		print(\"SURE kare=%d kisi=%d ort_us=%.1f\" % [_son_say, _hepsi.size(), float(_son_top) / _son_say])\n",1)
open(f,'w').write(s)
Y
cd $P; bash $S/arac/yer.sh 1500 || exit 1
env "$@" timeout 420 /root/is/godot/godot --headless --path . -- --chapter=${b%%:*} --autotest$([[ $b == *:* ]] && echo "=${b#*:}") > $S/sure_$e.log 2>&1
echo "$e $b $* $(grep '^SURE' $S/sure_$e.log | tail -1)"
