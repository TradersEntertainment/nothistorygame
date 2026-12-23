#!/bin/bash
# önce şeritleri (GDERI_KUMAS0=1); ES=0 önce, ES=1 sonra
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S; E=$1; [ $E = 0 ] && export GDERI_KUMAS0=1
export T=600
./serit.sh _yu$E asker_yeniceri,theodoros,tolga2,fatih,vezir,vezir2 yuru 1.4 12
./serit.sh _yu$E imparator,giustiniani2,halil2,notaras,kanuni,asker_yeniceri_mavi yuru 1.4 12
./serit.sh _ko$E fatih,vezir2,theodoros,asker_yeniceri kos 3.2 12
./serit.sh _ka$E fatih,theodoros,vezir2 kalkis 1.4 60 fps=60
./serit.sh _ot$E fatih,vezir2,theodoros,s1977_kadin otur 1.4 12
date > BITTI_once$E
