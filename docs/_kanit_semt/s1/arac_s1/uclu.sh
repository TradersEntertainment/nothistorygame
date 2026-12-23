# uclu.sh <a|b|c>: ana ağacın anlığı + S2 ve S3'ün güncel semt dosyaları (yalnız okunur)
S=/tmp/claude-0/s/977169568003/scratchpad; cd /home/user/nothistorygame; git fetch -q origin wip/semt-halic wip/semt-marmara
python3 $S/anlik.py $1
for b in semt-halic:s2 semt-marmara:s3; do d=${b%%:*}; k=${b##*:}
  git diff --name-only --diff-filter=AM $(git merge-base HEAD origin/wip/$d) origin/wip/$d -- scripts | while read f; do rm -f "$S/dal_$1/$f"; mkdir -p "$S/dal_$1/$(dirname "$f")"; git show origin/wip/$d:$f > "$S/dal_$1/$f"; echo "$d $f"; done; done
