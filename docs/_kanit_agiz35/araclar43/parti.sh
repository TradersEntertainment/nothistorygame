#!/usr/bin/env bash
# parti.sh <istek kökü> <çıktı kökü> <proje> "ad:kip[:1440]" ... : ad başına bir sunucu, sırayla
K=$1; C=$2; export PROJ=$3; shift 3; R=/home/user/nothistorygame/tests/_agiz35/sunucu.sh; SP=/tmp/claude-0/s/980901168020/scratchpad
son=""
for x in "$@"; do IFS=: read ad kip h <<< "$x"
  if [ "$ad" != "$son" ]; then [ -n "$son" ] && { bash $R kapa $K $son; sleep 2; $SP/dur.sh $K/$son 2>/dev/null; }
    if ! { [ -f $K/$ad/pid ] && kill -0 $(cat $K/$ad/pid) 2>/dev/null; }; then COZ=1920x1080 bash $R ac $K $ad; fi; son=$ad; fi
  y=1080; [ $kip = yakin ] && y=720; unset BOY; [ -n "$h" ] && { y=$h; export BOY="[2560,1440]"; }
  bash $R cek $K $ad $kip $C/${ad}_${kip}_$y "$EK"
done
[ -n "$KAPA" ] && { bash $R kapa $K $son; sleep 2; $SP/dur.sh $K/$son 2>/dev/null; }
echo PARTI BITTI
