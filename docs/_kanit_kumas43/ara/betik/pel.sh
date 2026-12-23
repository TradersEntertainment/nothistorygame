#!/bin/bash
# pel.sh: 9 pelerinli yeniden: çöz > pay kuralı > içeri
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S; export OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
echo "imparator giustiniani2 biz_erkek2 biz_erkek3 macar_elci latin_kaptan_v kolomb yakovos novo_madenci" | tr ' ' '\n' | xargs -P2 -I{} sh -c "python3 /home/user/nothistorygame/tools/model/kumas43.py poz2 h3 --ad {} >> h3/coz.txt 2>> h3/hata.txt; python3 /home/user/nothistorygame/tools/model/kumas43.py poz2 h3 isaret --ad {} >> h3/isaret.txt 2>> h3/hata.txt; python3 /home/user/nothistorygame/tools/model/kumas43.py poz2 h3 iceri --ad {} >> h3/iceri.txt 2>> h3/hata.txt"
date > h3/BITTI
