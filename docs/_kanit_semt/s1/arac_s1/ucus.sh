#!/bin/bash
S=/tmp/claude-0/s/977169568003/scratchpad; K="kamera=$S/kam_ucus.json durgun=1"
rm -f $S/kare/ucus_yeni/*.jpg; $S/k.sh dal_b ucus_yeni 960x540 $K out=$S/kare/ucus_yeni
[ -f $S/kare/ucus_once/ucus90_5_gunduz.jpg ] || $S/k.sh taban ucus_once 960x540 $K out=$S/kare/ucus_once
