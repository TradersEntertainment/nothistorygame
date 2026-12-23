SP=/tmp/claude-0/s/980901168020/scratchpad
for m in "$@"; do
  until grep -q "^$m " $SP/uret.log; do sleep 1; done
  grep -q "^$m 0 AGIZ35" $SP/uret.log || { echo "$m URETIM HATA" >> $SP/ithal3.log; continue; }
  bash $SP/ithal.sh $m $SP/g/y_$m.glb > $SP/g/i_$m.log 2>&1; r=$?; /opt/bvenv/bin/python /home/user/nothistorygame/tools/agiz35/iz.py > /dev/null
  bash $SP/kopya.sh $m > /dev/null 2>&1; echo "$m ithal=$r" >> $SP/ithal3.log
done; echo BITTI >> $SP/ithal3.log
