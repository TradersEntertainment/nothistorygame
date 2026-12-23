#!/bin/bash
# veri değişen modellerin sonra şeritleri yeniden + Giustiniani koşu (önce/sonra)
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S; export T=600; rm -f BITTI_serit2
./serit.sh _yu1 fatih,halil2,kanuni,hacli_sovalye yuru 1.4 12
./serit.sh _ko1 fatih,giustiniani2,imparator,kanuni kos 3.2 12
./serit.sh _ot1 fatih otur 1.4 12
GDERI_KUMAS0=1 ./serit.sh _yu0 hacli_sovalye yuru 1.4 12
GDERI_KUMAS0=1 ./serit.sh _ko0 giustiniani2,imparator,kanuni kos 3.2 12
date > BITTI_serit2
