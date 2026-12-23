# yardımcıların .kendi dosyalarını ana ağaca kopyalar, git'e ekler
S=/tmp/claude-0/s/977169568003/scratchpad; cd /home/user/nothistorygame
for x in a b c d; do while read -r f; do [ -n "$f" ] && [ -f "$S/is_$x/$f" ] || continue
  mkdir -p "$(dirname "$f")"; cmp -s "$S/is_$x/$f" "$f" || { cp "$S/is_$x/$f" "$f"; echo "$x $f"; }; git add -- "$f"
  [ -f "$S/is_$x/$f.uid" ] && [ ! -f "$f.uid" ] && cp "$S/is_$x/$f.uid" "$f.uid" && git add -- "$f.uid"; done < $S/is_$x/.kendi; done
