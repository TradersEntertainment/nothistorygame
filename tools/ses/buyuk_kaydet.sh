# buyuk_kaydet.sh "ileti" <yol listesi dosyasi> : cok sayida / buyuk varligi (f2r'deki yollar, satir satir) kaydeder. Once gecici dala yukler (baskalarinin 90 sn'lik
# gonderimi tikanmasin), nesneler GitHub'a varinca ana dala tek kayitta ekler. "KOD:" ile baslayan satirlar ot agacindan, "DIS:<tam yol>|<depo yolu>" satirlari verilen yerden alinir.
cd C:/oyun/ot || exit 1; export MSYS_NO_PATHCONV=1; ileti="$1"; L="$2"; IZ=C:/oyun/arac/kilit/buyuk_index; DAL=wip/yuk44
S="
Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
grep -v '^KOD:\|^DIS:' "$L" | sed 's/\r$//' > $L.v; grep '^KOD:' "$L" | sed 's/^KOD://;s/\r$//' > $L.k; grep '^DIS:' "$L" | sed 's/^DIS://;s/\r$//' > $L.d
hash(){ sed "s#^#$1/#" "$2" | git -c gc.auto=0 hash-object -w --no-filters --stdin-paths | paste -d' ' - "$2" | awk '{h=$1; $1=""; sub(/^ /,""); print "100644 " h "\t" $0}'; }
{ hash C:/oyun/f2r $L.v; [ -s $L.k ] && hash C:/oyun/ot $L.k; while IFS="|" read -r a b; do printf "100644 %s\t%s\n" "$(git -c gc.auto=0 hash-object -w --no-filters "$a")" "$b"; done < $L.d; } > $L.ix; echo "dosya: $(wc -l < $L.ix) / $(cat $L.v $L.k $L.d | wc -l)"; [ $(wc -l < $L.ix) = $(cat $L.v $L.k $L.d | wc -l) ] || exit 1
# 1) gecici dal: yalniz nesneleri tasir
rm -f $IZ; GIT_INDEX_FILE=$IZ git read-tree HEAD && GIT_INDEX_FILE=$IZ git update-index --add --index-info < $L.ix && T=$(GIT_INDEX_FILE=$IZ git write-tree) && K=$(git commit-tree $T -p HEAD -m "yuk: $ileti$S") || exit 1; rm -f $IZ
GIT_TERMINAL_PROMPT=0 timeout 3000 git -c gc.auto=0 -c http.postBuffer=524288000 push -q origin +$K:refs/heads/$DAL; p=$?; echo "yuk push=$p"; [ $p = 0 ] || exit 1
# 2) ana dal: nesneler artik uzakta, kayit kucuk
until mkdir C:/oyun/arac/kilit/git 2>/dev/null; do find C:/oyun/arac/kilit/git -maxdepth 0 -mmin +6 -exec rmdir {} \; 2>/dev/null; sleep 2; done; trap "rmdir C:/oyun/arac/kilit/git 2>/dev/null" EXIT
git update-index --add --index-info < $L.ix && git -c gc.auto=0 commit -q -m "$ileti
$S" || { echo "KAYIT OLMADI. push=1"; git reset -q; exit 1; }
git sparse-checkout reapply 2>/dev/null; GIT_TERMINAL_PROMPT=0 timeout 200 git -c gc.auto=0 push -q origin wip/asci44:wip/asci44; echo "push=$?"; git log --oneline -1
