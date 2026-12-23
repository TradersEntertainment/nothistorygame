# tur.sh <no> [ek argümanlar]
S=/tmp/claude-0/s/977169568003/scratchpad; N=$1; shift
SAHNE=res://tests/_ist/is_b_tur.tscn $S/k.sh is_b b_t$N 960x540 kamera=${KAM:-$S/is_b_ara/kam1.json} out=$S/kare/is_b_$N --semt=hepsi --semt-arsa=1 "$@"
