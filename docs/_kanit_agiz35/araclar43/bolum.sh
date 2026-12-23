# bolum.sh <no…>: bölüm --autotest (GDERI=1), çıktı bolum_<no>.log
SP=/tmp/claude-0/s/980901168020/scratchpad; cd /home/user/nothistorygame
for n in "$@"; do GDERI=1 timeout 900 /opt/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --path . -- --chapter=$n --autotest > $SP/bolum_$n.log 2>&1; echo "BOLUM $n cikis=$? $(grep -c 'AUTOTEST PASS' $SP/bolum_$n.log) scripterr=$(grep -c 'SCRIPT ERROR' $SP/bolum_$n.log) uyari=$(grep -cE '^(VISAUDIT|WALKTHRU|ARMAUDIT|HELDAUDIT|KAVRAMAAUDIT|WARN_FLY_ITEM|WARN_FX_STUCK) ' $SP/bolum_$n.log)"; done
