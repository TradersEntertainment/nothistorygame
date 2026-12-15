#!/usr/bin/env bash
# G34c: karşılaştırma için hafif proje kopyası (disk sınırlı: tam klon/worktree yok). Kopya dizininde her şey çalışma
# ağacına bağlantı (assets, sahneler, testler; .godot/imported bağlantı, öbür .godot dosyaları kopya), yalnız scripts/
# altında <commit>'te çalışma ağacından farklı olan dosyalar o commit'ten yazılır.
# ANLIK=1: scripts/ ve tests/ commit'ten tam (çalışma ağacında düzenleme sürerken uzun koşular için).
# Kullanım: [ANLIK=1] tests/_ayak34c/kopya.sh <commit> <yeni kopya dizini>
# (Özyinelemeli rm/cp/mv kullanılmaz: kopyalar tar ile.)
set -eu
C="$1"; D="$2"
K="$(cd "$(dirname "$0")/../.." && pwd)"
mkdir -p "$D"
cd "$K"
for e in $(ls -A "$K"); do
  case "$e" in
    .git|scripts|.godot) ;;
    tests) [ "${ANLIK:-0}" = "1" ] || ln -sfn "$K/$e" "$D/$e" ;;
    *) ln -sfn "$K/$e" "$D/$e" ;;
  esac
done
# .godot: içe aktarma önbelleği bağlantı; küçük dosyalar kopya (Godot yazar)
mkdir -p "$D/.godot"
ln -sfn "$K/.godot/imported" "$D/.godot/imported"
tar -C "$K/.godot" --exclude=./imported -cf - . | tar -C "$D/.godot" -xf -
if [ "${ANLIK:-0}" = "1" ]; then
  git archive "$C" scripts tests | tar -x -C "$D"
  echo "kopya (anlık) $C -> $D"
  exit 0
fi
# scripts: dizin ağacı gerçek, dosyalar bağlantı; commit'te farklı olanlar o commit'ten
( cd "$K/scripts" && find . -type d ) | while read -r d; do mkdir -p "$D/scripts/$d"; done
( cd "$K/scripts" && find . -type f ) | while read -r f; do ln -sfn "$K/scripts/$f" "$D/scripts/$f"; done
git diff --name-only "$C" -- scripts | while read -r f; do
  rm -f "$D/$f"
  if git cat-file -e "$C:$f" 2>/dev/null; then git show "$C:$f" > "$D/$f"; fi
done
echo "kopya $C -> $D: $(git diff --name-only "$C" -- scripts | wc -l) dosya commit'ten"
