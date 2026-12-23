cat on/hep | grep yürüme | sed -E 's/^([^ ]+) boya ([0-9]+) renk ([0-9]+) yürüme ([0-9]+) (#[0-9]+) ([0-9]+) durma ([0-9]+) ort ([0-9]+).*/\4 \1 \5 \6 d\7 o\8/' | sort -rn > on/sira.txt
