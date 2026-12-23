cd /home/user/nothistorygame; : "${S:?S ver}"; export S; mkdir -p $S/y2/kosu $S/y2/kapali
for b in 19 19o 29 29o 17 4 10g 13 27; do e=""; [ $b = 4 ] && e="=chain"
docs/_kanit_semt/s2/arac/basiz.sh SURE=1200 --max-fps 20 -- --chapter=$b --autotest$e > $S/y2/kosu/$b.log 2>&1; done
for b in 19 29 10g; do
docs/_kanit_semt/s2/arac/basiz.sh SURE=1200 --max-fps 20 -- --chapter=$b --autotest --semt=hepsi --semt-arsa=1 > $S/y2/kosu/s$b.log 2>&1; done
echo KOSUBITTI > $S/y2/kosu/bitti
