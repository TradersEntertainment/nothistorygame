# hiz.sh <model…>: az örnekli hızlı üretim → g/q_<m>.glb
SP=/tmp/claude-0/s/980901168020/scratchpad; cd /home/user/nothistorygame/tools/agiz35
for m in "$@"; do timeout 250 /opt/bvenv/bin/python yama.py $m --ornek=1 --cikti=$SP/g/q_$m.glb 2>&1 | grep -E "AGIZ35|Error|error|HATA|line" | cut -c1-170; done
