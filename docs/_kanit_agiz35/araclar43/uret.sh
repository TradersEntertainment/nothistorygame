SP=/tmp/claude-0/s/980901168020/scratchpad; cd /home/user/nothistorygame/tools/agiz35
for m in "$@"; do timeout 600 /opt/bvenv/bin/python yama.py $m --cikti=$SP/g/y_$m.glb > $SP/g/y_$m.log 2>&1; echo "$m $? $(tail -1 $SP/g/y_$m.log | cut -c1-90)" >> $SP/uret.log; done; echo BITTI $* >> $SP/uret.log
