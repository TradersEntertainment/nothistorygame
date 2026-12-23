#!/bin/bash
# kullanım: arsa.sh ad  → kutu ve S2DIZ sayısıyla birlikte özetler (boş dünya "PASS" sayılmasın)
cd /home/user/nothistorygame; export S=/tmp/claude-0/s/545219986531/scratchpad
docs/_kanit_semt/s2/arac/basiz.sh SURE=700 res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1 --ayrinti=1 > $S/y1/$1.txt 2>&1
echo "cikis $? · S2DIZ $(grep -c S2DIZ $S/y1/$1.txt) · yuklenemeyen $(grep -c 'Failed loading' $S/y1/$1.txt)"
python3 docs/_kanit_semt/s2/arac/arsa_oz.py $S/y1/$1.txt Petrion Blakhernai Ayvansaray
