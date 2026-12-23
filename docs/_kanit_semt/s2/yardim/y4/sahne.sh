cd /home/user/nothistorygame; S=/tmp/claude-0/s/545219986531/scratchpad
S=$S S2_DOK=$S/y4/dokum bash docs/_kanit_semt/s2/arac/basiz.sh SURE=600 $S/y4/sahne.tscn -- --semt=hepsi --semt-arsa=1 "$@" > $S/y4/sahne.log 2>&1; echo cikis $?
grep -v "GameState" $S/y4/sahne.log | grep -A2 "S2\|SCRIPT ERROR\|kiyi\|ozel_\|EKSIK" | grep -v "^--\|depended" | cut -c1-230 | head -40
export IZGARA=$S/izgara PYTHONPATH=$S/pyek PYTHONDONTWRITEBYTECODE=1 PARCA=/home/user/tradersentertainment/parca DOK=$S/y4/dokum
for s in "$@"; do ad=$(grep '^const SEMT' scripts/world/ist/semt/ozel_$s.gd | sed 's/.*"\(.*\)".*/\1/'); echo "== $ad"; python3 docs/_kanit_semt/s2/arac/denet.py "$ad" | grep -v "ot_\|IC  .*\(pisa_kilisesi\|venedik_evi\|fondaco\|akindynos\)" | tail -${SON:-45}; done
