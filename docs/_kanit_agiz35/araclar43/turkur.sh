# turkur.sh <tur> <tohum> <ad:kip…>
SP=/tmp/claude-0/s/980901168020/scratchpad; cd /home/user/nothistorygame; t=$1; n=$2; shift 2
/opt/bvenv/bin/python tests/_agiz35/tur.py --once $SP/k/once --sonra ${S:-$SP/k/s20} --iyi ${I:-$SP/k/iyi} --cikti $SP/t/$t --tohum $n "$@" 2>&1 | tail -1
for i in 1 2; do bash $SP/istem.sh $t $i > $SP/t/$t/gorev$i.txt; done; wc -l $SP/t/$t/gorev?.txt | tail -1
