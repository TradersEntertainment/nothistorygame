# hepsi.sh <a|b|c>: anlık + S2/S3 dosyaları + dört yardımcının kendi dosyaları
S=/tmp/claude-0/s/977169568003/scratchpad
bash $S/uclu.sh $1
for x in a b c d; do
  [ -f $S/is_$x/.kendi ] || continue
  while read -r f; do [ -n "$f" ] && [ -f "$S/is_$x/$f" ] && cp "$S/is_$x/$f" "$S/dal_$1/$f"; done < $S/is_$x/.kendi
done
cp $S/sonda/* $S/dal_$1/tests/_ist/
