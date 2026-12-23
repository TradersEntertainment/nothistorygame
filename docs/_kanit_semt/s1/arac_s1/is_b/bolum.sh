S=/tmp/claude-0/s/977169568003/scratchpad; : > $S/log/b_bolum.txt
for v in "42b --autotest" "42b --autotest=lose" "12b --autotest" "10h --autotest" "8y --autotest" "26 --autotest" "6b --autotest" "7b --autotest"; do
  SURE=400 $S/g.sh is_b b_bol b -- --chapter=$v --semt=hepsi --semt-arsa=1
  echo "== $v" >> $S/log/b_bolum.txt
  grep -E "AUTOTEST|SCRIPT ERROR|Parse Error|WARN_|^VISAUDIT |^WALKTHRU|^HELDAUDIT|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^GORUNMEZZEMIN |SEMT EKSIK|SEMTKUR|CIKIS" $S/log/b_bol.txt | cut -c1-260 | sort | uniq -c >> $S/log/b_bolum.txt
done
echo BITTI >> $S/log/b_bolum.txt
