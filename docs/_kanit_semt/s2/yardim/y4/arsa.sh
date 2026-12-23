cd /home/user/nothistorygame; S=/tmp/claude-0/s/545219986531/scratchpad
S=$S bash docs/_kanit_semt/s2/arac/basiz.sh SURE=600 $S/y4/arsa.tscn -- --semt=hepsi --semt-arsa=1 --ayrinti=1 > $S/y4/arsa.txt 2>&1
grep "SCRIPT ERROR\|Parse Error" $S/y4/arsa.txt | sort | uniq -c | head
python3 docs/_kanit_semt/s2/arac/arsa_oz.py $S/y4/arsa.txt Vig Ven Per Ama Pis Bal Pha Aya Pla Zeu
