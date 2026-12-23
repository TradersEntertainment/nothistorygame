S=/tmp/claude-0/s/977169568003/scratchpad
$S/g.sh is_b b_arsa b res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1 --ayrinti=1
$S/g.sh is_b b_carpa b res://tests/_ist/semt_carp.tscn -- --once=docs/_kanit_semt/s1/semt_carp_once.zst --semt=hepsi --semt-arsa=1
$S/g.sh is_b b_carp b res://tests/_ist/semt_carp.tscn -- --once=docs/_kanit_semt/s1/semt_carp_once.zst --semt=hepsi
echo BITTI > $S/log/b_carp_son.txt
